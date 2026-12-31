// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:common/global.dart';
import 'package:common/system_accounts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/im_kit_config_center.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_chatkit/repo/chat_service_observer_repo.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/manager/ai_user_manager.dart';
import 'package:nim_chatkit/repo/conversation_repo.dart';
import 'package:nim_chatkit_ui/helper/team_profile_cloud_refresh.dart';
import 'package:nim_conversationkit_ui/conversation_kit_client.dart';
import 'package:nim_conversationkit_ui/service/ait/ait_server.dart';
import 'package:nim_conversationkit_ui/service/pin_manager.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:common/utils/log_utils.dart';
import 'package:nim_chatkit/repo/contact_repo.dart';
import 'package:nim_chatkit/manager/subscription_manager.dart';
import '../model/conversation_info.dart';

class ConversationViewModel extends ChangeNotifier {
  final String modelName = 'ConversationViewModel';

  List<ConversationInfo> _conversationList = [];
  List<NIMAIUser> _topAIUserList = [];

  List<ConversationInfo> get conversationList =>
      _pinReorderEditing ? _buildPinReorderDisplayList() : _conversationList;
  List<NIMAIUser> get topAIUserList => _topAIUserList;

  ValueChanged<int>? onUnreadCountChanged;

  Timer? _unreadCallbackDebounce;
  bool _isUnreadCountQuerying = false;
  bool _pendingUnreadCountQuery = false;
  int? _lastUnreadCount;

  final int pageLimit = 50;
  int _offset = 0; //分页加载
  // 是否还有下一页
  bool _finished = false;

  // 是否正在请求数据
  bool _isLoading = false;

  String? _boundAccountId;
  String? _pendingTargetAccountId;
  int _queryGeneration = 0;
  int _accountSwitchRetryToken = 0;
  int _displayNameSyncToken = 0;
  bool _isAccountTransitioning = false;
  bool _disposed = false;
  Timer? _contactDisplayRefreshDebounce;

  String? get boundAccountId => _boundAccountId;

  /// 账号切换开始前立即清空列表，避免登出过程中仍显示旧会话。
  void clearBeforeAccountSwitch([String? targetAccountId]) {
    _accountSwitchRetryToken++;
    _displayNameSyncToken++;
    _contactDisplayRefreshDebounce?.cancel();
    _isAccountTransitioning = true;
    _pendingTargetAccountId = _normalizeAccountId(targetAccountId);
    if (getIt.isRegistered<ContactProvider>()) {
      getIt<ContactProvider>().cleanCache();
    }
    _clearConversationListForLogout();
  }

  /// 账号切换失败或中断时结束过渡期，按当前登录态恢复列表。
  void cancelAccountSwitchTransition() {
    _isAccountTransitioning = false;
    _pendingTargetAccountId = null;
    final accountId = _resolveActiveAccountId();
    if (accountId != null &&
        (_boundAccountId != accountId || _conversationList.isEmpty)) {
      _resetForAccountSwitch(accountId);
    }
  }

  /// 账号切换后由外部显式触发刷新，避免仅依赖 loginStatus 时序。
  void refreshForAccountSwitch([String? accountId]) {
    final explicitAccountId = _normalizeAccountId(accountId);
    if (_isAccountTransitioning && explicitAccountId == null) {
      return;
    }
    final nextAccountId = explicitAccountId ?? _resolveActiveAccountId();
    if (nextAccountId == null) {
      if (!_isAccountTransitioning) {
        unawaited(_scheduleAccountSwitchRetry());
      }
      return;
    }
    if (explicitAccountId == null &&
        _boundAccountId == nextAccountId &&
        _conversationList.isNotEmpty) {
      return;
    }
    _resetForAccountSwitch(nextAccountId);
  }

  final Map<String, int> _priorityIndexMap;
  late final Comparator<ConversationInfo> _baseComparator;
  final Map<String, NIMMessage> _pendingModifiedLastMessageByConversation = {};
  bool _pinReorderEditing = false;
  bool _pinReorderSaving = false;
  int _pinReorderEpoch = 0;
  List<String> _pinReorderDraft = [];
  List<String> _pinReorderInitial = [];
  final Map<String, ConversationInfo> _pinReorderInfos = {};
  String? _lastMovedPin;
  bool pinOrderPending = false;

  bool get isPinReorderEditing => _pinReorderEditing;
  bool get isPinReorderSaving => _pinReorderSaving;
  int get pinnedConversationCount =>
      _conversationList.where((info) => info.isStickTop()).length;

  set conversationList(List<ConversationInfo> value) {
    Global.conversationList = value;
    _conversationList = value;
    _hydratePinWeights(value);
    _sortConversationList();
    notifyListeners();
  }

  final subscriptions = <StreamSubscription?>[];

  ConversationViewModel(
      ValueChanged<int>? onUnreadChanged,
      Comparator<ConversationInfo>? comparator,
      List<String>? prioritySessionIds)
      : _priorityIndexMap = _buildPriorityIndexMap(prioritySessionIds) {
    _logI('ConversationViewModel created');
    Global.conversationViewModel = this;
    onUnreadCountChanged = onUnreadChanged;
    _baseComparator = comparator ?? _createDefaultComparator();
    _init();
  }

  static Map<String, int> _buildPriorityIndexMap(List<String>? sessionIds) {
    if (sessionIds == null || sessionIds.isEmpty) {
      return <String, int>{};
    }
    final map = <String, int>{};
    for (var i = 0; i < sessionIds.length; i++) {
      final key = sessionIds[i].trim();
      if (key.isEmpty) {
        continue;
      }
      map.putIfAbsent(key, () => i);
    }
    return map;
  }

  Comparator<ConversationInfo> _createDefaultComparator() {
    return (a, b) {
      final stickTopA = a.isStickTop();
      final stickTopB = b.isStickTop();
      if (stickTopA != stickTopB) {
        return stickTopA ? -1 : 1;
      }

      if (stickTopA && stickTopB) {
        final weightA = PinManager.instance.getWeight(a.getConversationId());
        final weightB = PinManager.instance.getWeight(b.getConversationId());
        if (weightA != weightB) {
          return weightB.compareTo(weightA);
        }
        final targetCompare = a.targetId.compareTo(b.targetId);
        if (targetCompare != 0) {
          return targetCompare;
        }
        return a.getConversationId().compareTo(b.getConversationId());
      }

      final orderA = a.conversation.sortOrder ?? 0;
      final orderB = b.conversation.sortOrder ?? 0;
      if (orderA != orderB) {
        return orderB.compareTo(orderA);
      }

      final timeA = _resolveLastMessageTime(a);
      final timeB = _resolveLastMessageTime(b);
      if (timeA != timeB) {
        return timeB.compareTo(timeA);
      }

      return a.getConversationId().compareTo(b.getConversationId());
    };
  }

  int _priorityAwareCompare(ConversationInfo a, ConversationInfo b) {
    final priorityA = _resolvePriorityIndex(a);
    final priorityB = _resolvePriorityIndex(b);

    if (priorityA != null || priorityB != null) {
      if (priorityA != null && priorityB != null) {
        if (priorityA != priorityB) {
          return priorityA.compareTo(priorityB);
        }
      } else {
        return priorityA != null ? -1 : 1;
      }
    }

    return _baseComparator(a, b);
  }

  int? _resolvePriorityIndex(ConversationInfo info) {
    final conversationId = info.getConversationId();
    final indexByConversation = _priorityIndexMap[conversationId];
    if (indexByConversation != null) {
      return indexByConversation;
    }
    return _priorityIndexMap[info.targetId];
  }

  int _resolveLastMessageTime(ConversationInfo info) {
    final lastMessage = info.getLastMessage();
    final int? createTime = lastMessage?.messageRefer?.createTime;
    if (createTime != null) {
      return createTime;
    }
    return info.conversation.sortOrder ?? 0;
  }

  void _sortConversationList() {
    if (_conversationList.length < 2) {
      return;
    }
    _conversationList.sort(_priorityAwareCompare);
  }

  void notifyConversationPreviewChanged() {
    _notifyListenersPostFrame();
  }

  _logI(String content) {
    LogUtils.instance.i('ConversationKit', '$modelName: $content');
  }

  doUnreadCallback() {
    // Coalesce high-frequency unread updates to avoid callback storms on UI.
    _unreadCallbackDebounce?.cancel();
    _unreadCallbackDebounce = Timer(const Duration(milliseconds: 120), () {
      _queryUnreadCountWithMerge();
    });
  }

  void _queryUnreadCountWithMerge() {
    if (_isUnreadCountQuerying) {
      _pendingUnreadCountQuery = true;
      return;
    }
    _isUnreadCountQuerying = true;
    _pendingUnreadCountQuery = false;
    ConversationRepo.getMsgUnreadCount().then((value) {
      if (value.isSuccess &&
          value.data != null &&
          onUnreadCountChanged != null) {
        final count = value.data!;
        if (_lastUnreadCount != count) {
          _lastUnreadCount = count;
          _logI('doUnreadCallback unread=$count');
          onUnreadCountChanged!(count);
        }
      }
    }).whenComplete(() {
      _isUnreadCountQuerying = false;
      if (_pendingUnreadCountQuery) {
        _queryUnreadCountWithMerge();
      }
    });
  }

  /// 补充会话信息，会话列表中的个人信息和群组信息都在这里填充
  List<ConversationInfo>? convertConversationInfo(
      List<NIMConversation>? infoList,
      {bool fillUserInfo = true}) {
    if (infoList == null) {
      return null;
    }
    List<ConversationInfo> conversationList = [];
    for (int i = 0; i < infoList.length; ++i) {
      var e = infoList[i];
      var conversationInfo = ConversationInfo(e);
      conversationList.add(conversationInfo);
    }
    return conversationList;
  }

  bool _isQueryGenerationStale(int generation) {
    return _disposed || generation != _queryGeneration;
  }

  String? _normalizeAccountId(String? accountId) {
    final normalized = accountId?.trim();
    if (normalized == null || normalized.isEmpty) {
      return null;
    }
    return normalized;
  }

  String? _resolveActiveAccountId() {
    final kitAccount = _normalizeAccountId(IMKitClient.account());
    if (kitAccount != null) {
      return kitAccount;
    }
    if (getIt.isRegistered<IMLoginService>()) {
      return _normalizeAccountId(getIt<IMLoginService>().userInfo?.accountId);
    }
    return null;
  }

  Future<void> _scheduleAccountSwitchRetry() async {
    if (_isAccountTransitioning) {
      return;
    }
    final retryToken = ++_accountSwitchRetryToken;
    for (var attempt = 0; attempt < 8; attempt++) {
      await Future<void>.delayed(Duration(milliseconds: 80 * (attempt + 1)));
      if (_disposed || retryToken != _accountSwitchRetryToken) {
        return;
      }
      if (_isAccountTransitioning) {
        return;
      }
      final accountId = _resolveActiveAccountId();
      if (accountId == null) {
        continue;
      }
      if (_boundAccountId != accountId || _conversationList.isEmpty) {
        _resetForAccountSwitch(accountId);
      }
      return;
    }
  }

  bool _shouldApplyQueryResult(int generation, [String? accountId]) {
    if (_isAccountTransitioning) {
      return false;
    }
    if (_isQueryGenerationStale(generation)) {
      return false;
    }
    if (_boundAccountId == null || _boundAccountId!.isEmpty) {
      return false;
    }
    final resolvedAccountId =
        accountId ?? IMKitClient.account() ?? _boundAccountId;
    if (resolvedAccountId == null || resolvedAccountId.isEmpty) {
      return false;
    }
    return resolvedAccountId == _boundAccountId;
  }

  bool _shouldHandleAccountScopedEvent() {
    if (_disposed ||
        _isAccountTransitioning ||
        _boundAccountId == null ||
        _boundAccountId!.isEmpty) {
      return false;
    }
    final current = IMKitClient.account();
    if (current != null && current.isNotEmpty && current != _boundAccountId) {
      return false;
    }
    return true;
  }

  void _resetPaginationState() {
    _offset = 0;
    _finished = false;
    _isLoading = false;
  }

  void _handleLoginStatus(NIMLoginStatus status) {
    switch (status) {
      case NIMLoginStatus.loginStatusLogined:
        refreshForAccountSwitch();
        break;
      case NIMLoginStatus.loginStatusLogout:
      case NIMLoginStatus.loginStatusUnlogin:
        _handleLoggedOutStatus();
        break;
      default:
        break;
    }
  }

  void _handleLoggedOutStatus() {
    if (_isAccountTransitioning) {
      return;
    }
    final activeAccountId = _resolveActiveAccountId();
    if (activeAccountId != null) {
      _logI(
          'handleLoggedOutStatus ignored, still logged in as $activeAccountId');
      refreshForAccountSwitch(activeAccountId);
      return;
    }
    if (_boundAccountId == null && _conversationList.isEmpty) {
      return;
    }
    _clearConversationListForLogout();
  }

  void _resetForAccountSwitch(String accountId) {
    _logI('resetForAccountSwitch account=$accountId');
    _isAccountTransitioning = false;
    _pendingTargetAccountId = null;
    _displayNameSyncToken++;
    _contactDisplayRefreshDebounce?.cancel();
    _boundAccountId = accountId;
    _queryGeneration++;
    _resetPaginationState();
    _conversationList.clear();
    _topAIUserList.clear();
    _pendingModifiedLastMessageByConversation.clear();
    Global.conversationList = _conversationList;
    _lastUnreadCount = null;
    PinManager.instance.clear();
    _resetPinReorderState();
    notifyListeners();
    queryConversationList(force: true);
    if (IMKitClient.enableAi) {
      queryTopAIUser();
    }
  }

  void _scheduleContactDisplayRefresh() {
    _contactDisplayRefreshDebounce?.cancel();
    _contactDisplayRefreshDebounce =
        Timer(const Duration(milliseconds: 120), () {
      if (_shouldHandleAccountScopedEvent()) {
        notifyListeners();
      }
    });
  }

  List<String> _collectP2PUserIds(List<ConversationInfo> conversations) {
    return conversations
        .where(
            (element) => element.conversation.type == NIMConversationType.p2p)
        .map((element) => element.targetId)
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<void> _enrichFriendContacts(List<String> userIds) async {
    if (!getIt.isRegistered<ContactProvider>()) {
      return;
    }
    final provider = getIt<ContactProvider>();
    final pending = userIds
        .where((userId) => provider.getContactInCache(userId)?.friend == null)
        .toList();
    if (pending.isEmpty) {
      return;
    }
    try {
      final friendMap =
          (await NimCore.instance.friendService.checkFriend(pending)).data ??
              {};
      for (final userId in pending) {
        if (!_shouldHandleAccountScopedEvent()) {
          return;
        }
        if (friendMap[userId] != true) {
          continue;
        }
        try {
          await provider.getContact(
            userId,
            needFriend: true,
            needRefresh: true,
          );
        } catch (_) {
          // 单个用户资料拉取失败不影响其余会话展示。
        }
      }
    } catch (_) {
      // 好友关系批量校验失败时，保留昵称展示。
    }
  }

  Future<void> _syncDisplayNamesByUserIds(List<String> userIds) async {
    if (!_shouldHandleAccountScopedEvent() || userIds.isEmpty) {
      return;
    }
    if (!getIt.isRegistered<ContactProvider>()) {
      return;
    }
    final syncToken = _displayNameSyncToken;
    try {
      await getIt<ContactProvider>().fetchUserList(userIds);
      await _enrichFriendContacts(userIds);
    } catch (_) {
      return;
    }
    if (syncToken != _displayNameSyncToken ||
        !_shouldHandleAccountScopedEvent()) {
      return;
    }
    _applyDisplayNamesForUserIds(userIds, markResolved: true);
    _scheduleContactDisplayRefresh();
  }

  void _applyDisplayNamesForUserIds(
    List<String> userIds, {
    bool markResolved = false,
  }) {
    if (userIds.isEmpty) {
      return;
    }
    final idSet = userIds.toSet();
    for (final info in _conversationList) {
      if (info.conversation.type != NIMConversationType.p2p) {
        continue;
      }
      if (!idSet.contains(info.targetId)) {
        continue;
      }
      info.refreshCachedDisplayName(markResolved: markResolved);
    }
  }

  void _primeConversationDisplayNames(List<ConversationInfo> conversations) {
    for (final info in conversations) {
      info.refreshCachedDisplayName();
    }
  }

  Future<void> _syncConversationDisplayNames(
    List<ConversationInfo> conversations,
  ) async {
    if (conversations.isEmpty) {
      return;
    }
    await _syncDisplayNamesByUserIds(_collectP2PUserIds(conversations));
  }

  void _clearConversationListForLogout() {
    _logI('clearConversationListForLogout');
    _boundAccountId = null;
    _queryGeneration++;
    _resetPaginationState();
    _conversationList.clear();
    _topAIUserList.clear();
    _pendingModifiedLastMessageByConversation.clear();
    Global.conversationList = _conversationList;
    _lastUnreadCount = null;
    PinManager.instance.clear();
    _resetPinReorderState();
    notifyListeners();
  }

  _init() {
    _logI('init -->> ');
    _boundAccountId = _resolveActiveAccountId();
    PinManager.instance.start();
    unawaited(PinManager.instance.ensureReady());
    unawaited(PinManager.instance.flushPendingWeights());
    unawaited(TeamProfileCloudRefresh.instance.onAppOpen());
    subscriptions.add(PinManager.instance.onApplied.listen((event) {
      if (!_shouldHandleAccountScopedEvent() ||
          event.generation != PinManager.instance.generation) {
        return;
      }
      _applyLocalStickTop(event.id, event.pinned);
    }));
    subscriptions.add(PinManager.instance.onChanged.listen((_) {
      if (!_shouldHandleAccountScopedEvent()) {
        return;
      }
      _sortConversationList();
      _notifyListenersPostFrame();
    }));
    subscriptions.add(
      NimCore.instance.loginService.onLoginStatus.listen(_handleLoginStatus),
    );

    //先拉去一遍，解决会话列表在二级页面，不能监听同步数据的case
    queryConversationList();

    // 会话列表同步完成（仅保证列表完整性，会话具体信息如 name 需等待其他同步回调）
    subscriptions.add(ConversationRepo.onSyncFinished().listen((event) {
      _logI('conversationService onSyncFinished');
      if (_isAccountTransitioning || _boundAccountId == null) {
        return;
      }
      queryConversationList();
      unawaited(PinManager.instance.flushPendingWeights());
      unawaited(_calibratePinWeights());
    }));

    // 主数据同步完成（包含 P2P 数据，iOS 不包含群信息）
    subscriptions.add(NimCore.instance.loginService.onDataSync.listen((event) {
      _logI('loginService onDataSync');
      if (_isAccountTransitioning) {
        return;
      }
      if (event.type == NIMDataSyncType.nimDataSyncMain &&
          event.state == NIMDataSyncState.nimDataSyncStateCompleted) {
        final accountId = _resolveActiveAccountId();
        if (accountId != null &&
            (_boundAccountId != accountId || _conversationList.isEmpty)) {
          _resetForAccountSwitch(accountId);
        } else if (_boundAccountId != null) {
          queryConversationList();
        }
      }
    }));

    // 群信息同步完成
    subscriptions
        .add(NimCore.instance.teamService.onSyncFinished.listen((event) {
      _logI('teamService onSyncFinished');
      if (_isAccountTransitioning || _boundAccountId == null) {
        return;
      }
      if (Platform.isIOS) {
        queryConversationList();
      }
      unawaited(_calibrateTeamPinWeights());
    }));

    // ios 端处理会话信息不更新的问题
    // if (Platform.isIOS) {
    final contactInfoChange = getIt<ContactProvider>().onContactInfoUpdated;
    if (contactInfoChange != null) {
      subscriptions.add(contactInfoChange.listen((userInfo) {
        if (!_shouldHandleAccountScopedEvent()) {
          return;
        }
        var changed = false;
        for (var conversationInfo in conversationList) {
          var sessionId = ChatKitUtils.getConversationTargetId(
              conversationInfo.conversation.conversationId);
          if (sessionId == userInfo.user.accountId) {
            conversationInfo.conversation.name = userInfo.getName();
            conversationInfo.conversation.avatar = userInfo.user.avatar;
            conversationInfo.refreshCachedDisplayName();
            changed = true;
          }
        }
        if (changed) {
          _scheduleContactDisplayRefresh();
        }
      }));
    }
    final contactListComplete = getIt<ContactProvider>().onContactListComplete;
    if (contactListComplete != null) {
      subscriptions.add(contactListComplete.listen((_) {
        if (!_shouldHandleAccountScopedEvent()) {
          return;
        }
        final userIds = _collectP2PUserIds(_conversationList);
        // 好友列表同步完成后立即用备注刷新展示名，再补拉非好友资料。
        _applyDisplayNamesForUserIds(userIds, markResolved: true);
        _scheduleContactDisplayRefresh();
        unawaited(_syncDisplayNamesByUserIds(userIds));
        unawaited(_calibrateFriendPinWeights());
      }));
    }
    // }

    subscriptions.add(
        NimCore.instance.userService.onUserProfileChanged.listen((event) async {
      _logI('onUserProfileChanged -->> ${event.length}');
      for (var e in event) {
        if (IMKitClient.enableAi && e.accountId == IMKitClient.account()) {
          // 个人信息更新，重新拉取置顶AI数字人。因为修改置顶信息在个人信息的扩展字段中保存
          queryTopAIUser();
        }
      }
    }));

    // getIt<MessageProvider>().initListener();
    // change observer
    subscriptions
        .add(ConversationRepo.onConversationChanged().listen((event) async {
      if (!_shouldHandleAccountScopedEvent()) {
        return;
      }
      _logI('onConversationChanged ${event.length}');
      List<ConversationInfo>? result = convertConversationInfo(event);
      if (result != null) {
        var needsSort = false;
        for (var conversationInfo in result) {
          needsSort = await _updateItem(
                conversationInfo,
                notify: false,
                sort: false,
              ) ||
              needsSort;
          _logI(
              'changeObserver:onSuccess:update ${conversationInfo.getConversationId()}');
        }
        if (!_shouldHandleAccountScopedEvent()) {
          return;
        }
        if (needsSort) {
          _sortConversationList();
        }
        _notifyListenersPostFrame();
        doUnreadCallback();
      }
    }));

    // delete observer
    subscriptions.add(ConversationRepo.onConversationDeleted().listen((event) {
      if (!_shouldHandleAccountScopedEvent()) {
        return;
      }
      _logI('onConversationDeleted ${event.length}');
      _deleteItem(event, notify: false);
      _notifyListenersPostFrame();
      doUnreadCallback();
    }));

    // create observer
    subscriptions
        .add(ConversationRepo.onConversationCreated().listen((event) async {
      if (!_shouldHandleAccountScopedEvent()) {
        return;
      }
      _logI('onConversationCreated ${event.conversationId}');
      if (!(await _isValidConversation(event))) {
        if (!_shouldHandleAccountScopedEvent()) {
          return;
        }
        deleteConversationById(event.conversationId);
        return;
      }
      if (!_shouldHandleAccountScopedEvent()) {
        return;
      }
      ConversationInfo conversationInfo = ConversationInfo(event);
      if (event.type == NIMConversationType.team &&
          IMKitClient.account() != null) {
        conversationInfo.haveBeenAit = await AitServer.instance
            .isAitConversation(event.conversationId, IMKitClient.account()!);
      }
      if (!_shouldHandleAccountScopedEvent()) {
        return;
      }
      _addItem(conversationInfo);
      if (event.type == NIMConversationType.p2p) {
        subscribeP2PUserStatus([conversationInfo]);
      }
      doUnreadCallback();
    }));

    // 消息被编辑后，主动刷新对应会话快照，确保会话列表最后一条消息及时更新。
    subscriptions.add(ChatServiceObserverRepo.observeModifyMessage()
        .listen((List<NIMMessage> msgList) async {
      if (!_shouldHandleAccountScopedEvent() || msgList.isEmpty) {
        return;
      }
      final conversationIds = <String>{};
      var changed = false;
      for (final msg in msgList) {
        final cid = msg.conversationId;
        if (cid != null && cid.isNotEmpty) {
          _pendingModifiedLastMessageByConversation[cid] = msg;
        }
        if (_patchConversationLastMessageFromModifiedMessage(msg)) {
          changed = true;
          continue;
        }
        if (cid != null && cid.isNotEmpty) {
          conversationIds.add(cid);
        }
      }
      if (conversationIds.isEmpty) {
        if (changed) {
          _notifyListenersPostFrame();
        }
        return;
      }

      var needsSort = false;
      for (final cid in conversationIds) {
        final updated = await refreshConversationById(
          cid,
          notify: false,
          sort: false,
        );
        if (updated) {
          changed = true;
          needsSort = true;
        }
      }
      if (needsSort) {
        _sortConversationList();
      }
      if (changed && _shouldHandleAccountScopedEvent()) {
        _notifyListenersPostFrame();
      }
    }));

    // ait observer
    subscriptions.add(
        AitServer.instance.onSessionAitUpdated.listen((AitSession? aitSession) {
      final index = _conversationList.indexWhere(
          (element) => element.getConversationId() == aitSession?.sessionId);
      if (index > -1) {
        _conversationList[index].haveBeenAit = aitSession!.isAit;
        notifyListeners();
      }
    }));
    // 群解散通知，删除相关群会话
    subscriptions
        .add(NimCore.instance.teamService.onTeamDismissed.listen((team) async {
      var conversationId =
          (await ConversationIdUtil().teamConversationId(team.teamId)).data;
      _logI('onTeamDismissed ${team.teamId}');
      if (IMKitConfigCenter.deleteTeamSessionWhenLeave &&
          conversationId != null) {
        deleteConversationById(conversationId);
      }
    }));

    // 退群通知，删除相关群会话
    subscriptions.add(
        NimCore.instance.teamService.onTeamLeft.listen((teamLeftResult) async {
      var conversationId = (await ConversationIdUtil()
              .teamConversationId(teamLeftResult.team.teamId))
          .data;
      _logI('onTeamLeft ${teamLeftResult.team.teamId}');
      if (IMKitConfigCenter.deleteTeamSessionWhenLeave &&
          conversationId != null) {
        deleteConversationById(conversationId);
      }
    }));

    subscriptions.add(NimCore.instance.subscriptionService.onUserStatusChanged
        .listen((List<NIMUserStatus> userList) {
      final Map<String, NIMUserStatus> userMap = {};
      for (final user in userList) {
        userMap[user.accountId] = user; // 直接以 id 为键，user 对象为值
      }
      conversationList.forEach((e) {
        if (e.conversation.type == NIMConversationType.p2p) {
          if (userMap.containsKey(e.targetId)) {
            final user = userMap[e.targetId];
            final Map<String, dynamic> serverExtension =
                jsonDecode(user?.serverExtension ?? '{}');
            final List? otherOnlineDevices = serverExtension['online'];

            e.isOnline =
                user?.statusType == 1 || otherOnlineDevices?.isNotEmpty == true;
          }
        }
      });
      notifyListeners();
    }));

    // 查询置顶AI数字人列表，数字人配置为置顶，并且当前账号没有取消置顶
    if (IMKitClient.enableAi) {
      _logI('init queryTopAIUser ');
      queryTopAIUser();
      subscriptions.add(
          AIUserManager.instance.aiUserChanged?.listen((userListData) async {
        _logI('aiUserChanged size: ${userListData.length}');
        queryTopAIUser();
      }));
    }
  }

  ///是否合法的群
  ///如果最后一条消息是群退出，解散，被踢的消息，则非法
  Future<bool> _isValidConversation(NIMConversation conversation) async {
    if (conversation.type == NIMConversationType.p2p) {
      final targetId =
          ChatKitUtils.getConversationTargetId(conversation.conversationId);
      if (SystemAccounts.isRegisterAccount(targetId)) {
        return false;
      }
    }
    if (conversation.lastMessage?.messageType == NIMMessageType.notification &&
        conversation.lastMessage?.attachment
            is NIMMessageNotificationAttachment) {
      final notificationType = (conversation.lastMessage?.attachment
              as NIMMessageNotificationAttachment)
          .type;
      if (IMKitConfigCenter.deleteTeamSessionWhenLeave &&
          (notificationType == NIMMessageNotificationType.teamDismiss ||
              notificationType == NIMMessageNotificationType.teamKick ||
              notificationType == NIMMessageNotificationType.teamLeave)) {
        return false;
      }
    }
    if (conversation.type == NIMConversationType.team) {
      final team = await TeamRepo.getTeamInfo(
          ChatKitUtils.getConversationTargetId(conversation.conversationId),
          NIMTeamType.typeNormal);
      if (team?.isValidTeam != true) {
        return false;
      }
    }
    return true;
  }

  Future<bool> _addItem(ConversationInfo conversationInfo,
      {bool notify = true}) async {
    return _updateItem(conversationInfo, notify: notify);
  }

  /// 更新会话数据。返回是否需要重新排序。
  /// 置顶会话在置顶状态和权重都没变时原地替换，避免新消息把列表整表重排。
  Future<bool> _updateItem(
    ConversationInfo conversationInfo, {
    bool notify = true,
    bool sort = true,
  }) async {
    if (!_shouldHandleAccountScopedEvent()) {
      return false;
    }
    final conversationId = conversationInfo.getConversationId();
    PinManager.instance.applyConfirmedStickTop(conversationInfo.conversation);
    final oldWeight = PinManager.instance.getWeight(conversationId);
    PinManager.instance.hydrateConversation(conversationInfo.conversation);
    final newWeight = PinManager.instance.getWeight(conversationId);
    int index = _conversationList
        .indexWhere((element) => element.isSame(conversationInfo));
    var needsSort = false;
    if (index > -1) {
      final previous = _conversationList[index];
      _preserveConversationUiState(conversationInfo, previous);
      _conversationList[index] = conversationInfo;
      needsSort = !_canKeepConversationPosition(
        previous,
        conversationInfo,
        oldWeight,
        newWeight,
      );
      _logI(
          'updateIndex:$index keepPosition:${!needsSort} unread:${conversationInfo.conversation.unreadCount} haveBeenAit:${conversationInfo.haveBeenAit}');
    } else {
      bool isValid = true;
      if (Platform.isIOS) {
        final conversationUpdated = await ConversationRepo.getConversation(
            conversationInfo.conversation.conversationId);
        if (!_shouldHandleAccountScopedEvent()) {
          return false;
        }
        isValid = conversationUpdated.data != null;
      }
      if (isValid) {
        _conversationList.add(conversationInfo);
        needsSort = true;
        if (conversationInfo.getConversationType() == NIMConversationType.p2p) {
          subscribeP2PUserStatus([conversationInfo]);
        }
      }
    }
    if (sort && needsSort) {
      _sortConversationList();
    }
    _syncPinReorderDraftAfterUpdate(conversationInfo);
    if (notify) {
      notifyListeners();
    }
    return needsSort;
  }

  void _syncPinReorderDraftAfterUpdate(ConversationInfo conversationInfo) {
    if (!_pinReorderEditing || _pinReorderSaving) {
      return;
    }
    final conversationId = conversationInfo.getConversationId();
    if (!conversationInfo.isStickTop()) {
      _pinReorderDraft.remove(conversationId);
      _pinReorderInfos.remove(conversationId);
      return;
    }
    _pinReorderInfos[conversationId] = conversationInfo;
  }

  void _preserveConversationUiState(
    ConversationInfo conversationInfo,
    ConversationInfo previous,
  ) {
    if (conversationInfo.getConversationType() == NIMConversationType.team) {
      bool haveBeenAit = previous.haveBeenAit;
      if ((conversationInfo.conversation.unreadCount ?? 0) <= 0) {
        AitServer.instance
            .clearAitMessage(conversationInfo.getConversationId());
        haveBeenAit = false;
      }
      if (haveBeenAit) {
        conversationInfo.haveBeenAit = true;
      }
    }
    if (conversationInfo.getConversationType() == NIMConversationType.p2p) {
      conversationInfo.isOnline = previous.isOnline;
    }
    conversationInfo.cacheDisplayName(previous.getName());
  }

  bool _canKeepConversationPosition(
    ConversationInfo previous,
    ConversationInfo next,
    int oldWeight,
    int newWeight,
  ) {
    if (!previous.isStickTop() || !next.isStickTop()) {
      return false;
    }
    return oldWeight == newWeight;
  }

  Future<void> _calibratePinWeights() async {
    if (!_shouldHandleAccountScopedEvent()) {
      return;
    }
    await PinManager.instance.calibrateFromCloud();
  }

  Future<void> _calibrateFriendPinWeights() async {
    if (!_shouldHandleAccountScopedEvent()) {
      return;
    }
    await PinManager.instance.calibrateFriends();
  }

  Future<void> _calibrateTeamPinWeights() async {
    if (!_shouldHandleAccountScopedEvent()) {
      return;
    }
    await PinManager.instance.calibrateTeams();
  }

  void _hydratePinWeights(Iterable<ConversationInfo> conversations) {
    PinManager.instance.hydrateConversations(
      conversations.map((info) => info.conversation),
    );
  }

  _deleteItem(List<String> idList, {bool notify = true}) {
    var removed = false;
    for (String conversationId in idList) {
      // 清除@消息
      AitServer.instance.clearAitMessage(conversationId);
      int index = _conversationList.indexWhere(
          (element) => element.getConversationId() == conversationId);
      if (index > -1) {
        _conversationList.removeAt(index);
        removed = true;
      }
    }
    if (notify && removed) {
      notifyListeners();
    }
  }

  void queryConversationList({bool force = false}) async {
    _logI('queryConversationList start force=$force');

    if (_isAccountTransitioning) {
      return;
    }
    if (_isLoading && !force) {
      _logI('queryConversationList ignored, isLoading=true');
      return;
    }
    if (_boundAccountId == null) {
      return;
    }
    final generation = _queryGeneration;
    final queryAccountId = _boundAccountId;
    _isLoading = true;
    try {
      _logI(
          'queryConversationList calling ConversationRepo.getConversationList(0, $pageLimit)');
      final _resultData =
          await ConversationRepo.getConversationList(0, pageLimit);
      if (!_shouldApplyQueryResult(generation, queryAccountId)) {
        return;
      }
      _logI(
          'queryConversationList result: ${_resultData != null ? "success" : "null"}');
      if (_resultData != null) {
        _offset = _resultData.offset;
        _finished = _resultData.finished;
        final myId = queryAccountId;
        _logI(
            'queryConversationList myId: $myId, offset: $_offset, finished: $_finished');
        if (myId == null || myId.isEmpty) {
          return;
        }
        _logI(
            'queryConversationList calling AitServer.instance.getAllAitSession');
        final aitSessionList = await AitServer.instance.getAllAitSession(myId);
        if (!_shouldApplyQueryResult(generation, myId)) {
          return;
        }
        _logI(
            'queryConversationList aitSessionList size: ${aitSessionList.length}');
        var resultList = convertConversationInfo(_resultData.conversationList)!;
        _logI('queryConversationList size ${resultList.length}');

        for (int index = resultList.length - 1; index >= 0; index--) {
          var element = resultList[index];
          if (IMKitConfigCenter.deleteTeamSessionWhenLeave &&
              _haveLeftTeam(element)) {
            deleteConversation(element);
            _logI(
                'queryConversationList delete left team ${element.getConversationId()}');
            resultList.remove(index);
          } else {
            if (IMKitClient.enableAit) {
              if (aitSessionList.contains(element.getConversationId()) &&
                  element.getUnreadCount() > 0) {
                element.haveBeenAit = true;
              }
            }
          }
        }
        List<String> onlineUserList = _conversationList
            .where((conversation) => conversation.isOnline)
            .map((e) => e.targetId)
            .toList();
        _conversationList.clear();
        _conversationList.addAll(resultList);
        Global.conversationList = _conversationList;
        for (var conversation in _conversationList) {
          if (conversation.conversation.type == NIMConversationType.p2p) {
            if (onlineUserList.contains(conversation.targetId)) {
              conversation.isOnline = true;
            }
          }
        }
        for (final info in resultList) {
          PinManager.instance.applyConfirmedStickTop(info.conversation);
        }
        _hydratePinWeights(resultList);
        unawaited(PinManager.instance.ensureReady());
        unawaited(PinManager.instance.flushPendingWeights());
        _sortConversationList();
        _primeConversationDisplayNames(resultList);
        subscribeP2PUserStatus(resultList);
        notifyListeners();
        unawaited(_syncConversationDisplayNames(resultList));
      }
    } finally {
      if (!_isQueryGenerationStale(generation)) {
        _isLoading = false;
      }
      _logI('queryConversationList end');
    }
  }

  void queryConversationNextList() async {
    if (_isAccountTransitioning ||
        _boundAccountId == null ||
        _boundAccountId!.isEmpty) {
      return;
    }
    int offset = _conversationList.length;
    _logI(
        'queryConversationNextList start, offset: $offset, isLoading: $_isLoading, finished: $_finished');
    if (_isLoading || _finished) {
      return;
    }
    final generation = _queryGeneration;
    _isLoading = true;
    try {
      _logI(
          'queryConversationNextList calling ConversationRepo.getConversationList($_offset, $pageLimit)');
      final _resultData =
          await ConversationRepo.getConversationList(_offset, pageLimit);
      if (!_shouldApplyQueryResult(generation)) {
        return;
      }
      _logI(
          'queryConversationNextList result: ${_resultData != null ? "success" : "null"}');
      if (_resultData != null) {
        _offset = _resultData.offset;
        _finished = _resultData.finished;
        final myId = IMKitClient.account() ?? _boundAccountId;
        _logI(
            'queryConversationNextList newOffset: $_offset, finished: $_finished, listSize: ${_resultData.conversationList?.length}');

        if (myId != null && myId.isNotEmpty) {
          final aitSessionList =
              await AitServer.instance.getAllAitSession(myId);
          if (!_shouldApplyQueryResult(generation, myId)) {
            return;
          }
          var resultList =
              convertConversationInfo(_resultData.conversationList)!;
          for (int index = resultList.length - 1; index >= 0; index--) {
            var element = resultList[index];
            if (IMKitConfigCenter.deleteTeamSessionWhenLeave &&
                _haveLeftTeam(element)) {
              deleteConversation(element);
              resultList.remove(index);
            } else {
              if (IMKitClient.enableAit) {
                if (aitSessionList.contains(element.getConversationId()) &&
                    element.getUnreadCount() > 0) {
                  element.haveBeenAit = true;
                }
              }
            }
          }
          _conversationList.addAll(resultList);
          Global.conversationList = _conversationList;
          for (final info in resultList) {
            PinManager.instance.applyConfirmedStickTop(info.conversation);
          }
          _hydratePinWeights(resultList);
          _sortConversationList();
          _primeConversationDisplayNames(resultList);
          subscribeP2PUserStatus(resultList);
          notifyListeners();
          unawaited(_syncConversationDisplayNames(resultList));
        }
      }
    } finally {
      if (!_isQueryGenerationStale(generation)) {
        _isLoading = false;
      }
      _logI('queryConversationNextList end');
    }
  }

  void subscribeP2PUserStatus(List<ConversationInfo>? conversationList) {
    if (conversationList != null) {
      final userAccountIds = conversationList
          .where((e) => e.conversation.type == NIMConversationType.p2p)
          .map((e) => e.targetId)
          .toList();
      SubscriptionManager.instance.subscribeUserStatus(userAccountIds);
    }
  }

  bool _isQuerying = false; // 标志位
  void queryTopAIUser() {
    if (_isQuerying) return; // 如果正在查询，直接返回
    _isQuerying = true; // 设置为正在查询

    var userList = AIUserManager.instance.getPinDefaultUserList();
    _logI('queryTopAIUser -->> ${userList.length}');

    _topAIUserList.clear(); // 清空列表

    if (userList.isNotEmpty) {
      ContactRepo.getUserList([IMKitClient.account()!]).then((value) {
        _isQuerying = false; // 查询结束，重置标志位
        if (value.isSuccess && value.data != null && value.data!.isNotEmpty) {
          var userUnpinArray =
              AIUserManager.instance.getUnpinAIUserList(value.data![0]);
          for (var user in userList) {
            if (!userUnpinArray.contains(user.accountId) &&
                !_topAIUserList.contains(user.accountId)) {
              _logI('queryTopAIUser addAIUser-->> ${user.accountId}');
              _topAIUserList.add(user);
            }
          }
        }
        notifyListeners(); // 仅在查询完成后调用
      });
    } else {
      _isQuerying = false; // 如果没有用户，重置标志位
      notifyListeners(); // 直接通知更新
    }
  }

  void fetchUserInfo(List<String>? userIds) {
    if (userIds == null || userIds.isEmpty) {
      return;
    }
    unawaited(_syncDisplayNamesByUserIds(userIds));
  }

  ///删除会话
  void deleteConversation(ConversationInfo conversationInfo,
      {bool? clearMessageHistory}) async {
    if (!await haveConnectivity()) {
      return;
    }
    this.deleteConversationById(conversationInfo.getConversationId());
  }

  ///通过ID 删除会话
  void deleteConversationById(String conversationId,
      {bool? clearMessageHistory}) {
    if (clearMessageHistory == null) {
      clearMessageHistory = ConversationKitClient.instance.conversationUIConfig
          .itemConfig.clearMessageWhenDeleteSession;
    }
    ConversationRepo.deleteConversation(conversationId, clearMessageHistory);
  }

  ///本人是否已经退出了群
  bool _haveLeftTeam(ConversationInfo conversationInfo) {
    if (conversationInfo.getLastAttachment()
        is NIMMessageNotificationAttachment) {
      NIMMessageNotificationAttachment notify = conversationInfo
          .getLastAttachment() as NIMMessageNotificationAttachment;
      if (notify.type == NIMMessageNotificationType.teamDismiss) {
        return true;
      } else if (notify.type == NIMMessageNotificationType.teamKick) {
        var accId = getIt<IMLoginService>().userInfo?.accountId;
        var targetIds = notify.targetIds;
        if (targetIds != null && targetIds.contains(accId)) {
          return true;
        }
      } else if (notify.type == NIMMessageNotificationType.teamLeave) {
        var accId = getIt<IMLoginService>().userInfo?.accountId;
        var senderId =
            conversationInfo.conversation.lastMessage?.messageRefer?.senderId;
        if (accId == senderId) {
          return true;
        }
      }
    }
    return false;
  }

  Future<bool> addStickTop(ConversationInfo info) async {
    return setConversationPinned(info.getConversationId(), true);
  }

  Future<bool> removeStick(ConversationInfo info) async {
    return setConversationPinned(info.getConversationId(), false);
  }

  Future<bool> setConversationPinned(String conversationId, bool pinned) async {
    if (!await haveConnectivity()) {
      return false;
    }
    final result = await PinManager.instance.setPinned(conversationId, pinned);
    if (!result.isSuccess) {
      _logI(
          'setConversationPinned failed cid=$conversationId pinned=$pinned code=${result.code}');
      await refreshConversationById(
        conversationId,
        notify: true,
        sort: true,
      );
      return false;
    }
    _applyLocalStickTop(conversationId, pinned);
    await refreshConversationById(
      conversationId,
      notify: true,
      sort: true,
    );
    return true;
  }

  void _applyLocalStickTop(String conversationId, bool pinned) {
    final index = _conversationList
        .indexWhere((element) => element.getConversationId() == conversationId);
    if (index < 0) {
      return;
    }
    _conversationList[index].conversation.stickTop = pinned;
    _sortConversationList();
    notifyListeners();
  }

  Future<void> reorderPinnedConversations(
    List<String> conversationIdsInDisplayOrder,
  ) async {
    await PinManager.instance.reorderPinned(conversationIdsInDisplayOrder);
  }

  Future<bool> beginPinReorder() async {
    if (_pinReorderEditing) {
      return true;
    }
    if (!_shouldHandleAccountScopedEvent()) {
      return false;
    }
    final stickTopResult =
        await PinManager.instance.getStickTopConversationList();
    if (!_shouldHandleAccountScopedEvent()) {
      return false;
    }
    if (!stickTopResult.isSuccess) {
      return false;
    }
    final stickTopList = stickTopResult.data ?? const <NIMConversation>[];
    if (stickTopList.length < 2) {
      return false;
    }
    PinManager.instance.hydrateConversations(stickTopList);
    final infos = stickTopList.map(ConversationInfo.new).toList()
      ..sort(_priorityAwareCompare);
    _pinReorderInfos
      ..clear()
      ..addEntries(
          infos.map((info) => MapEntry(info.getConversationId(), info)));
    _pinReorderInitial =
        infos.map((info) => info.getConversationId()).toList(growable: false);
    _pinReorderDraft = List<String>.from(_pinReorderInitial);
    _pinReorderEpoch++;
    _pinReorderEditing = true;
    pinOrderPending = false;
    notifyListeners();
    return true;
  }

  void movePinnedConversation(
    int oldIndex,
    int newIndex, {
    List<String>? displayed,
  }) {
    if (!_pinReorderEditing || _pinReorderSaving) {
      return;
    }
    final live = List<String>.from(_visiblePinnedDraftIds());
    if (displayed != null &&
        (displayed.length != live.length ||
            live
                .asMap()
                .entries
                .any((entry) => displayed[entry.key] != entry.value))) {
      return;
    }
    if (oldIndex < 0 ||
        oldIndex >= live.length ||
        newIndex < 0 ||
        newIndex > live.length) {
      return;
    }
    var targetIndex = newIndex;
    if (oldIndex < targetIndex) {
      targetIndex -= 1;
    }
    if (targetIndex == oldIndex ||
        targetIndex < 0 ||
        targetIndex >= live.length) {
      return;
    }
    final movedId = live[oldIndex];
    live.removeAt(oldIndex);
    live.insert(targetIndex, movedId);
    final visible = live.toSet();
    var cursor = 0;
    _pinReorderDraft = [
      for (final id in _pinReorderDraft)
        if (visible.contains(id)) live[cursor++] else id,
    ];
    _lastMovedPin = movedId;
    notifyListeners();
  }

  void cancelPinReorder() {
    if (!_pinReorderEditing || _pinReorderSaving) {
      return;
    }
    _resetPinReorderState();
    notifyListeners();
  }

  Future<bool> commitPinReorder() async {
    if (!_pinReorderEditing || _pinReorderSaving) {
      return false;
    }
    if (!_shouldHandleAccountScopedEvent()) {
      return false;
    }
    _pinReorderSaving = true;
    pinOrderPending = false;
    final epoch = _pinReorderEpoch;
    notifyListeners();
    try {
      final latestResult =
          await PinManager.instance.getStickTopConversationList();
      if (!_shouldHandleAccountScopedEvent() || epoch != _pinReorderEpoch) {
        return false;
      }
      if (!latestResult.isSuccess) {
        return false;
      }
      final latest = latestResult.data ?? const <NIMConversation>[];
      PinManager.instance.hydrateConversations(latest);
      final latestIds = latest.map((item) => item.conversationId).toSet();
      final draft = _pinReorderDraft.where(latestIds.contains).toList();
      final newcomers = latest
          .where((item) => !draft.contains(item.conversationId))
          .map(ConversationInfo.new)
          .toList()
        ..sort(_priorityAwareCompare);
      draft.insertAll(
        0,
        newcomers.map((info) => info.getConversationId()),
      );
      if (draft.length < 2) {
        _resetPinReorderState();
        notifyListeners();
        return true;
      }
      final unchanged = draft.length == _pinReorderInitial.length &&
          List.generate(draft.length, (i) => draft[i] == _pinReorderInitial[i])
              .every((same) => same);
      if (unchanged) {
        _resetPinReorderState();
        notifyListeners();
        return true;
      }
      final status = await PinManager.instance.saveOrder(
        draft,
        movedId: _lastMovedPin,
      );
      if (epoch != _pinReorderEpoch || status == PinSave.failed) {
        return false;
      }
      pinOrderPending = status == PinSave.pending;
      _resetPinReorderState();
      _sortConversationList();
      notifyListeners();
      return true;
    } catch (error) {
      _logI('commitPinReorder failed: $error');
      return false;
    } finally {
      if (epoch == _pinReorderEpoch && _pinReorderSaving) {
        _pinReorderSaving = false;
        if (!_disposed) {
          notifyListeners();
        }
      }
    }
  }

  List<String> _visiblePinnedDraftIds() {
    return _buildPinReorderDisplayList()
        .where((info) => info.isStickTop())
        .map((info) => info.getConversationId())
        .toList(growable: false);
  }

  List<ConversationInfo> _buildPinReorderDisplayList() {
    final byId = <String, ConversationInfo>{
      ..._pinReorderInfos,
      for (final info in _conversationList) info.getConversationId(): info,
    };
    final pinned = <ConversationInfo>[];
    for (final id in _pinReorderDraft) {
      final info = byId[id];
      if (info != null && info.isStickTop()) {
        pinned.add(info);
      }
    }
    final others = _conversationList
        .where((info) => !info.isStickTop())
        .toList(growable: false);
    return [...pinned, ...others];
  }

  void _resetPinReorderState() {
    _pinReorderEpoch++;
    _pinReorderEditing = false;
    _pinReorderSaving = false;
    _pinReorderDraft = [];
    _pinReorderInitial = [];
    _pinReorderInfos.clear();
    _lastMovedPin = null;
  }

  void clearUnreadForConversation(String conversationId) {
    final index = _conversationList
        .indexWhere((element) => element.getConversationId() == conversationId);
    if (index < 0) {
      return;
    }
    final info = _conversationList[index];
    final unread = info.conversation.unreadCount ?? 0;
    final hadAit = info.haveBeenAit;
    if (unread <= 0 && !hadAit) {
      return;
    }
    info.conversation.unreadCount = 0;
    if (hadAit) {
      info.haveBeenAit = false;
      AitServer.instance.clearAitMessage(conversationId);
    }
    _notifyListenersPostFrame();
  }

  void _notifyListenersPostFrame() {
    final phase = SchedulerBinding.instance.schedulerPhase;
    // In idle/post-frame we can notify immediately; otherwise defer to avoid
    // triggering setState-like updates while widgets are building.
    if (phase == SchedulerPhase.idle ||
        phase == SchedulerPhase.postFrameCallbacks) {
      notifyListeners();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  bool _patchConversationLastMessageFromModifiedMessage(NIMMessage message) {
    final cid = message.conversationId;
    final clientId = message.messageClientId;
    if (cid == null || cid.isEmpty || clientId == null || clientId.isEmpty) {
      return false;
    }
    final index = _conversationList
        .indexWhere((element) => element.getConversationId() == cid);
    if (index < 0) {
      return false;
    }
    final lastMessage = _conversationList[index].conversation.lastMessage;
    if (lastMessage == null) {
      return false;
    }
    if (lastMessage.messageRefer?.messageClientId != clientId) {
      return false;
    }

    // 会话快照可能滞后，命中同一条消息时先本地回写预览所需字段。
    try {
      final dynamic mutableLastMessage = lastMessage;
      mutableLastMessage.text = message.text;
      mutableLastMessage.serverExtension = message.serverExtension;
      mutableLastMessage.attachment = message.attachment;
      return true;
    } catch (_) {
      return false;
    }
  }

  bool _applyPendingModifiedLastMessage(NIMConversation conversation) {
    final cid = conversation.conversationId;
    if (cid.isEmpty) {
      return false;
    }
    final pending = _pendingModifiedLastMessageByConversation[cid];
    if (pending == null) {
      return false;
    }
    final lastMessage = conversation.lastMessage;
    if (lastMessage == null) {
      return false;
    }
    final pendingClientId = pending.messageClientId;
    final lastClientId = lastMessage.messageRefer?.messageClientId;
    if (pendingClientId == null ||
        pendingClientId.isEmpty ||
        pendingClientId != lastClientId) {
      return false;
    }
    try {
      final dynamic mutableLastMessage = lastMessage;
      mutableLastMessage.text = pending.text;
      mutableLastMessage.serverExtension = pending.serverExtension;
      mutableLastMessage.attachment = pending.attachment;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> syncModifiedMessageToConversation(
    NIMMessage message, {
    bool notify = true,
  }) async {
    final cid = message.conversationId;
    if (cid == null || cid.isEmpty) {
      return;
    }
    _pendingModifiedLastMessageByConversation[cid] = message;
    final patched = _patchConversationLastMessageFromModifiedMessage(message);
    final refreshed =
        await refreshConversationByMessage(message, notify: false);
    if (notify && (patched || refreshed)) {
      _notifyListenersPostFrame();
    }
  }

  Future<bool> refreshConversationById(
    String conversationId, {
    bool notify = true,
    bool sort = true,
  }) async {
    if (conversationId.isEmpty || !_shouldHandleAccountScopedEvent()) {
      return false;
    }
    final result = await ConversationRepo.getConversation(conversationId);
    if (!_shouldHandleAccountScopedEvent()) {
      return false;
    }
    final data = result.data;
    if (data == null) {
      return false;
    }
    _applyPendingModifiedLastMessage(data);
    await _updateItem(
      ConversationInfo(data),
      notify: notify,
      sort: sort,
    );
    return true;
  }

  Future<bool> refreshConversationByMessage(
    NIMMessage message, {
    bool notify = true,
  }) async {
    final cid = message.conversationId;
    if (cid == null || cid.isEmpty) {
      return false;
    }
    return refreshConversationById(cid, notify: notify);
  }

  @override
  void dispose() {
    _disposed = true;
    _queryGeneration++;
    _logI('dispose');
    _unreadCallbackDebounce?.cancel();
    _contactDisplayRefreshDebounce?.cancel();
    for (var element in subscriptions) {
      element?.cancel();
    }
    if (Global.conversationViewModel == this) {
      Global.conversationViewModel = null;
    }
    super.dispose();
  }
}
