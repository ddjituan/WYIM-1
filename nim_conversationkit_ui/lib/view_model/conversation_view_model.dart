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
import 'package:nim_conversationkit_ui/conversation_kit_client.dart';
import 'package:nim_conversationkit_ui/service/ait/ait_server.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:common/utils/log_utils.dart';
import 'package:nim_chatkit/repo/contact_repo.dart';
import 'package:nim_chatkit/manager/subscription_manager.dart';
import '../model/conversation_info.dart';

class ConversationViewModel extends ChangeNotifier {
  final String modelName = 'ConversationViewModel';

  List<ConversationInfo> _conversationList = [];
  List<NIMAIUser> _topAIUserList = [];

  List<ConversationInfo> get conversationList => _conversationList;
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

  final Map<String, int> _priorityIndexMap;
  final Map<String, int> _stickTopOrderMap = <String, int>{};
  /// 置顶区展示顺序；仅在用户置顶/取消置顶或首次加载后更新，消息收发不重排。
  List<String> _frozenPinnedOrder = <String>[];
  late final Comparator<ConversationInfo> _baseComparator;
  final Map<String, NIMMessage> _pendingModifiedLastMessageByConversation = {};

  set conversationList(List<ConversationInfo> value) {
    Global.conversationList = value;
    _conversationList = value;
    _sortConversationList(preservePinnedOrder: true);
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
        // SDK getStickTopConversationList 返回倒序列表，index 越小表示越后置顶。
        final orderCompare =
            _resolveStickTopOrder(a).compareTo(_resolveStickTopOrder(b));
        if (orderCompare != 0) {
          return orderCompare;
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

  int _resolveStickTopOrder(ConversationInfo info) {
    return _stickTopOrderMap[info.getConversationId()] ?? (1 << 30);
  }

  bool _isPinnedConversation(ConversationInfo info) {
    final id = info.getConversationId();
    return info.isStickTop() ||
        _stickTopOrderMap.containsKey(id) ||
        _frozenPinnedOrder.contains(id);
  }

  void _syncFrozenPinnedOrder() {
    _frozenPinnedOrder = _conversationList
        .where(_isPinnedConversation)
        .map((info) => info.getConversationId())
        .toList();
  }

  List<ConversationInfo> _orderPinnedByFrozenList(
    Iterable<ConversationInfo> pinned,
  ) {
    final pinnedList = pinned.toList();
    if (_frozenPinnedOrder.isEmpty && pinnedList.isNotEmpty) {
      _frozenPinnedOrder =
          pinnedList.map((info) => info.getConversationId()).toList();
    }
    final pinnedById = <String, ConversationInfo>{
      for (final info in pinnedList) info.getConversationId(): info,
    };
    final orderedPinned = <ConversationInfo>[];
    for (final id in _frozenPinnedOrder) {
      final info = pinnedById.remove(id);
      if (info != null) {
        orderedPinned.add(info);
      }
    }
    orderedPinned.addAll(pinnedById.values);
    return orderedPinned;
  }

  void _restorePinnedStateIfNeeded(
    ConversationInfo incoming,
    ConversationInfo? previous,
  ) {
    final id = incoming.getConversationId();
    final wasPinned = (previous?.isStickTop() ?? false) ||
        _stickTopOrderMap.containsKey(id) ||
        _frozenPinnedOrder.contains(id);
    if (wasPinned && !incoming.isStickTop()) {
      incoming.conversation.stickTop = true;
    }
  }

  Future<void> _refreshStickTopOrder() async {
    final enableCloud = await IMKitClient.enableCloudConversation;
    final NIMResult<List<NIMConversation>> result;
    if (enableCloud) {
      result = await NimCore.instance.conversationService
          .getStickTopConversationList();
    } else {
      result = await NimCore.instance.localConversationService
          .getStickTopConversationList();
    }
    if (!result.isSuccess || result.data == null) {
      return;
    }
    _stickTopOrderMap
      ..clear()
      ..addEntries(
        result.data!.asMap().entries.map(
          (entry) => MapEntry(entry.value.conversationId, entry.key),
        ),
      );
  }

  bool _shouldRefreshStickTopOrder(
    ConversationInfo incoming,
    ConversationInfo? previous,
  ) {
    if (previous == null) {
      return _isPinnedConversation(incoming);
    }
    return _isPinnedConversation(previous) != _isPinnedConversation(incoming);
  }

  int _compareNonPinned(ConversationInfo a, ConversationInfo b) {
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
  }

  bool _isSameConversationOrder(
    List<ConversationInfo> a,
    List<ConversationInfo> b,
  ) {
    if (identical(a, b)) {
      return true;
    }
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i].getConversationId() != b[i].getConversationId()) {
        return false;
      }
    }
    return true;
  }

  void _assignConversationListIfOrderChanged(List<ConversationInfo> ordered) {
    if (_isSameConversationOrder(_conversationList, ordered)) {
      return;
    }
    _conversationList = ordered;
  }

  /// [preservePinnedOrder] 为 true 时：置顶区顺序冻结，仅对非置顶会话按最新消息重排。
  /// 用于收消息等场景——置顶会话原位更新，非置顶会话照常上浮。
  void _sortConversationList({bool preservePinnedOrder = false}) {
    if (_conversationList.length < 2) {
      return;
    }

    if (!preservePinnedOrder) {
      _conversationList.sort(_priorityAwareCompare);
      _syncFrozenPinnedOrder();
      return;
    }

    final priority = <ConversationInfo>[];
    final pinnedBucket = <ConversationInfo>[];
    final normal = <ConversationInfo>[];

    for (final info in _conversationList) {
      if (_resolvePriorityIndex(info) != null) {
        priority.add(info);
      } else if (_isPinnedConversation(info)) {
        pinnedBucket.add(info);
      } else {
        normal.add(info);
      }
    }

    normal.sort(_compareNonPinned);
    final pinned = _orderPinnedByFrozenList(pinnedBucket);
    // priority / pinned 保持冻结顺序，仅非置顶区按最新消息重排。
    _assignConversationListIfOrderChanged(
      <ConversationInfo>[...priority, ...pinned, ...normal],
    );
  }

  ConversationInfo _prepareConversationUpdate(
    ConversationInfo incoming,
    ConversationInfo? previous,
  ) {
    if (previous == null) {
      return incoming;
    }
    _restorePinnedStateIfNeeded(incoming, previous);
    if (incoming.getConversationType() == NIMConversationType.team) {
      bool haveBeenAit = previous.haveBeenAit;
      if ((incoming.conversation.unreadCount ?? 0) <= 0) {
        AitServer.instance.clearAitMessage(incoming.getConversationId());
        haveBeenAit = false;
      }
      if (haveBeenAit) {
        incoming.haveBeenAit = true;
      }
    }
    if (incoming.getConversationType() == NIMConversationType.p2p) {
      incoming.isOnline = previous.isOnline;
    }
    return incoming;
  }

  bool _shouldKeepPinnedPosition(
    ConversationInfo incoming,
    ConversationInfo? previous,
  ) {
    if (previous == null) {
      return false;
    }
    final id = incoming.getConversationId();
    final wasPinned = previous.isStickTop() ||
        _stickTopOrderMap.containsKey(id) ||
        _frozenPinnedOrder.contains(id);
    if (!wasPinned) {
      return false;
    }
    if (!incoming.isStickTop()) {
      incoming.conversation.stickTop = true;
    }
    return true;
  }

  bool _tryUpdatePinnedInPlace(
    int index,
    ConversationInfo prepared,
    ConversationInfo previous, {
    required bool notify,
  }) {
    if (!_shouldKeepPinnedPosition(prepared, previous)) {
      return false;
    }
    _conversationList[index] = prepared;
    if (notify) {
      notifyListeners();
    }
    return true;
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

  _init() {
    _logI('init -->> ');

    //先拉去一遍，解决会话列表在二级页面，不能监听同步数据的case
    queryConversationList();

    // 会话列表同步完成（仅保证列表完整性，会话具体信息如 name 需等待其他同步回调）
    subscriptions.add(ConversationRepo.onSyncFinished().listen((event) {
      _logI('conversationService onSyncFinished');
      queryConversationList();
    }));

    // 主数据同步完成（包含 P2P 数据，iOS 不包含群信息）
    subscriptions.add(NimCore.instance.loginService.onDataSync.listen((event) {
      _logI('loginService onDataSync');
      if (event.type == NIMDataSyncType.nimDataSyncMain &&
          event.state == NIMDataSyncState.nimDataSyncStateCompleted) {
        queryConversationList();
      }
    }));

    // 群信息同步完成
    subscriptions
        .add(NimCore.instance.teamService.onSyncFinished.listen((event) {
      _logI('teamService onSyncFinished');
      if (Platform.isIOS) {
        queryConversationList();
      }
    }));

    // ios 端处理会话信息不更新的问题
    // if (Platform.isIOS) {
    final contactInfoChange = getIt<ContactProvider>().onContactInfoUpdated;
    if (contactInfoChange != null) {
      subscriptions.add(contactInfoChange.listen((userInfo) {
        for (var conversationInfo in conversationList) {
          var sessionId = ChatKitUtils.getConversationTargetId(
              conversationInfo.conversation.conversationId);
          if (sessionId == userInfo.user.accountId) {
            conversationInfo.conversation.name = userInfo.getName();
            conversationInfo.conversation.avatar = userInfo.user.avatar;
            notifyListeners();
            return;
          }
        }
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
      _logI('onConversationChanged ${event.length}');
      List<ConversationInfo>? result = convertConversationInfo(event);
      if (result != null) {
        var stickTopOrderDirty = false;
        var needsResort = false;
        for (var conversationInfo in result) {
          final index = _conversationList
              .indexWhere((element) => element.isSame(conversationInfo));
          final previous = index > -1 ? _conversationList[index] : null;
          final prepared =
              _prepareConversationUpdate(conversationInfo, previous);
          if (_shouldRefreshStickTopOrder(prepared, previous)) {
            stickTopOrderDirty = true;
          }
          final changed = await _updateItem(
            prepared,
            notify: false,
            autoSort: false,
          );
          needsResort = needsResort || changed;
          _logI(
              'changeObserver:onSuccess:update ${conversationInfo.getConversationId()}');
        }
        if (stickTopOrderDirty) {
          await _refreshStickTopOrder();
          needsResort = true;
        }
        if (needsResort) {
          // 仅消息触发的重排：冻结置顶顺序，非置顶按最新消息排序。
          // 置顶状态变更时走完整排序，以 SDK 置顶列表为准。
          _sortConversationList(preservePinnedOrder: !stickTopOrderDirty);
        }
        _notifyListenersPostFrame();
        doUnreadCallback();
      }
    }));

    // delete observer
    subscriptions.add(ConversationRepo.onConversationDeleted().listen((event) {
      _logI('onConversationDeleted ${event.length}');
      final hadPinnedConversation = event.any(_stickTopOrderMap.containsKey);
      _deleteItem(event, notify: false);
      if (hadPinnedConversation) {
        unawaited(_refreshStickTopOrder().then((_) {
          _sortConversationList(preservePinnedOrder: true);
          _syncFrozenPinnedOrder();
          _notifyListenersPostFrame();
        }));
      } else {
        _notifyListenersPostFrame();
      }
      doUnreadCallback();
    }));

    // create observer
    subscriptions
        .add(ConversationRepo.onConversationCreated().listen((event) async {
      _logI('onConversationCreated ${event.conversationId}');
      if (!(await _isValidConversation(event))) {
        deleteConversationById(event.conversationId);
        return;
      }
      ConversationInfo conversationInfo = ConversationInfo(event);
      if (event.type == NIMConversationType.team &&
          IMKitClient.account() != null) {
        conversationInfo.haveBeenAit = await AitServer.instance
            .isAitConversation(event.conversationId, IMKitClient.account()!);
      }
      if (event.stickTop) {
        await _refreshStickTopOrder();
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
      if (msgList.isEmpty) {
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

      for (final cid in conversationIds) {
        final updated = await refreshConversationById(cid, notify: false);
        changed = changed || updated;
      }
      if (changed) {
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

  int _searchComparatorIndex(ConversationInfo data) {
    for (int i = 0; i < _conversationList.length; ++i) {
      if (_priorityAwareCompare(data, _conversationList[i]) < 0) {
        return i;
      }
    }
    return _conversationList.length;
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
      {bool notify = true, bool autoSort = true}) async {
    int index = _conversationList
        .indexWhere((element) => element.isSame(conversationInfo));
    if (index > -1) {
      final previous = _conversationList[index];
      final prepared =
          _prepareConversationUpdate(conversationInfo, previous);
      if (_isPinnedConversation(previous)) {
        _restorePinnedStateIfNeeded(prepared, previous);
        _conversationList[index] = prepared;
        if (notify) {
          notifyListeners();
        }
        return false;
      }
      if (_tryUpdatePinnedInPlace(index, prepared, previous, notify: notify)) {
        return false;
      }
      _conversationList.removeAt(index);
      int insertIndex = _searchComparatorIndex(prepared);
      _logI(
          'additem insertIndex:$insertIndex unread:${prepared.conversation.unreadCount} haveBeenAit:${prepared.haveBeenAit}');
      _conversationList.insert(insertIndex, prepared);
    } else {
      int insertIndex = _searchComparatorIndex(conversationInfo);
      _conversationList.insert(insertIndex, conversationInfo);
    }
    if (autoSort) {
      _sortConversationList();
    }
    if (notify) {
      notifyListeners();
    }
    return true;
  }

  Future<bool> _updateItem(ConversationInfo conversationInfo,
      {bool notify = true, bool autoSort = true}) async {
    int index = _conversationList
        .indexWhere((element) => element.isSame(conversationInfo));
    if (index > -1) {
      final previous = _conversationList[index];
      final prepared =
          _prepareConversationUpdate(conversationInfo, previous);
      if (_isPinnedConversation(previous)) {
        _restorePinnedStateIfNeeded(prepared, previous);
        _conversationList[index] = prepared;
        if (notify) {
          notifyListeners();
        }
        return false;
      }
      if (_tryUpdatePinnedInPlace(index, prepared, previous, notify: notify)) {
        return false;
      }
      _conversationList.removeAt(index);
      int insertIndex = _searchComparatorIndex(prepared);
      _logI(
          'insertIndex:$insertIndex unread:${prepared.conversation.unreadCount} haveBeenAit:${prepared.haveBeenAit}');
      _conversationList.insert(insertIndex, prepared);
    } else {
      bool isValid = true;
      if (Platform.isIOS) {
        final conversationUpdated = await ConversationRepo.getConversation(
            conversationInfo.conversation.conversationId);
        isValid = conversationUpdated.data != null;
      }
      if (isValid) {
        int insertIndex = _searchComparatorIndex(conversationInfo);
        _conversationList.insert(insertIndex, conversationInfo);
        if (conversationInfo.getConversationType() == NIMConversationType.p2p) {
          subscribeP2PUserStatus([conversationInfo]);
        }
      }
    }
    if (autoSort) {
      _sortConversationList();
    }
    if (notify) {
      notifyListeners();
    }
    return true;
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

  void queryConversationList() async {
    _logI('queryConversationList start');

    if (_isLoading) {
      _logI('queryConversationList ignored, isLoading=true');
      return;
    }
    _isLoading = true;
    _logI(
        'queryConversationList calling ConversationRepo.getConversationList(0, $pageLimit)');
    final _resultData =
        await ConversationRepo.getConversationList(0, pageLimit);
    _logI(
        'queryConversationList result: ${_resultData != null ? "success" : "null"}');
    if (_resultData != null) {
      _offset = _resultData.offset;
      _finished = _resultData.finished;
      final myId = IMKitClient.account();
      _logI(
          'queryConversationList myId: $myId, offset: $_offset, finished: $_finished');
      if (myId != null) {
        _logI(
            'queryConversationList calling AitServer.instance.getAllAitSession');
        final aitSessionList = await AitServer.instance.getAllAitSession(myId);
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
        final preservedFrozen = List<String>.from(_frozenPinnedOrder);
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
        await _refreshStickTopOrder();
        if (preservedFrozen.isNotEmpty) {
          _frozenPinnedOrder = preservedFrozen;
          _sortConversationList(preservePinnedOrder: true);
        } else {
          _sortConversationList();
        }
        subscribeP2PUserStatus(resultList);
        notifyListeners();
      }
    }
    _isLoading = false;
    _logI('queryConversationList end');
  }

  void queryConversationNextList() async {
    int offset = _conversationList.length;
    _logI(
        'queryConversationNextList start, offset: $offset, isLoading: $_isLoading, finished: $_finished');
    if (_isLoading || _finished) {
      return;
    }
    _isLoading = true;
    _logI(
        'queryConversationNextList calling ConversationRepo.getConversationList($_offset, $pageLimit)');
    final _resultData =
        await ConversationRepo.getConversationList(_offset, pageLimit);
    _logI(
        'queryConversationNextList result: ${_resultData != null ? "success" : "null"}');
    if (_resultData != null) {
      _offset = _resultData.offset;
      _finished = _resultData.finished;
      final myId = IMKitClient.account();
      _logI(
          'queryConversationNextList newOffset: $_offset, finished: $_finished, listSize: ${_resultData.conversationList?.length}');

      if (myId != null) {
        final aitSessionList = await AitServer.instance.getAllAitSession(myId);
        var resultList = convertConversationInfo(_resultData.conversationList)!;
        List<String> userIdList = [];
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
            if (element.conversation.type == NIMConversationType.p2p &&
                getIt<ContactProvider>().getContactInCache(element.targetId) ==
                    null) {
              userIdList.add(element.targetId);
            }
          }
        }
        _conversationList.addAll(resultList);
        Global.conversationList = _conversationList;
        await _refreshStickTopOrder();
        _sortConversationList();
        subscribeP2PUserStatus(resultList);
        notifyListeners();
        fetchUserInfo(userIdList);
      }
      _isLoading = false;
    }
    _logI('queryConversationNextList end');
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
    if (userIds != null && userIds.length > 0) {
      ContactRepo.getUserListFromCloud(userIds);
    }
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

  void addStickTop(ConversationInfo info) async {
    if (await haveConnectivity()) {
      final result = await ConversationRepo.addStickTop(info.getConversationId());
      if (result.isSuccess) {
        info.conversation.stickTop = true;
        await _refreshStickTopOrder();
        _sortConversationList();
        notifyListeners();
      }
    }
  }

  void removeStick(ConversationInfo info) async {
    if (await haveConnectivity()) {
      final result =
          await ConversationRepo.removeStickTop(info.getConversationId());
      if (result.isSuccess) {
        info.conversation.stickTop = false;
        _frozenPinnedOrder.remove(info.getConversationId());
        await _refreshStickTopOrder();
        _sortConversationList();
        notifyListeners();
      }
    }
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
    if (patched) {
      if (notify) {
        _notifyListenersPostFrame();
      }
      return;
    }
    await refreshConversationByMessage(message, notify: notify);
  }

  Future<bool> refreshConversationById(
    String conversationId, {
    bool notify = true,
  }) async {
    if (conversationId.isEmpty) {
      return false;
    }
    final result = await ConversationRepo.getConversation(conversationId);
    final data = result.data;
    if (data == null) {
      return false;
    }
    _applyPendingModifiedLastMessage(data);
    final info = ConversationInfo(data);
    final repositioned =
        await _updateItem(info, notify: false, autoSort: false);
    if (repositioned) {
      _sortConversationList(preservePinnedOrder: true);
    }
    if (notify) {
      _notifyListenersPostFrame();
    }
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
    _logI('dispose');
    _unreadCallbackDebounce?.cancel();
    for (var element in subscriptions) {
      element?.cancel();
    }
    super.dispose();
  }
}
