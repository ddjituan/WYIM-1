// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/widgets.dart';
import 'package:netease_common/netease_common.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/manager/subscription_manager.dart';
import 'package:nim_chatkit/model/ait/ait_contacts_model.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit/repo/config_repo.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/chatkit_client_repo.dart';
import 'package:nim_chatkit/location.dart';
import 'package:nim_chatkit/manager/ai_user_manager.dart';
import 'package:nim_chatkit/message/message_revoke_info.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/repo/chat_service_observer_repo.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/helper/image_send_failure_logger.dart';
import 'package:nim_chatkit_ui/helper/image_send_failure_dialog.dart';
import 'package:nim_chatkit_ui/helper/image_send_failure_toast.dart';
import 'package:nim_chatkit_ui/helper/image_send_prepare.dart';
import 'package:nim_chatkit_ui/helper/image_message_caption.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/merge_message_helper.dart';
import 'package:nim_chatkit_ui/helper/thumb_helper.dart';
import 'package:nim_chatkit_ui/model/red_packet_claim_tip.dart';
import 'package:nim_chatkit_ui/model/sticker_attachment.dart';
import 'package:nim_chatkit_ui/services/media_auto_download_policy.dart';
import 'package:nim_chatkit_ui/services/media_settings_service.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit/utils/preference_utils.dart';
import 'package:nim_teamkit_ui/utils/team_extension_utils.dart';
import 'package:uuid/uuid.dart';
import 'package:netease_common_ui/base/default_language.dart';

import '../chat_kit_client.dart';
import '../l10n/S.dart';
import '../media/audio_player.dart';

class QuickReactionAvatarInfo {
  final String accountId;
  final String displayName;
  final String? avatar;

  QuickReactionAvatarInfo(
      {required this.accountId, required this.displayName, this.avatar});
}

enum _LocalOperationType { revoke, delete }

class ChatViewModel extends ChangeNotifier {
  static const String logTag = 'ChatViewModel';
  static const String _localOutgoingImagePrefix = 'local-img-';
  static const String _originalImagePathKey = 'origImagePath';

  static final Set<String> _prefetchingAttachmentIds = <String>{};

  final Set<String> _loggedImageSendFailureClientIds = <String>{};

  /// 真正发出去的图片消息 clientId → 上屏占位气泡 clientId。
  /// 发送过程中不替换气泡，避免重建解码把转圈卡住。
  final Map<String, String> _outgoingImagePlaceholderByRealId =
      <String, String>{};

  final StreamController<Map<String, dynamic>> _inputActionController =
      StreamController.broadcast();

  Stream<Map<String, dynamic>> get inputActionStream =>
      _inputActionController.stream;

  void sendInputAction(String action, dynamic data) {
    _inputActionController.add({'action': action, 'data': data});
  }

  static const String typeState = "typing";

  //默认上下文的取值范围
  static const int aiMessageSize = 30;

  // 用于控制随机性和多样性的程度
  static const double translateTemperature = 0.2;

  // 获取翻译 prompt key
  static const String translatePromptKey = "Language";

  static const String _translateLanguagePrefPrefix = 'chat_translate_language_';
  static const String _translateCachePrefPrefix = 'chat_translate_cache_';

  String? _conversationTranslateLanguage;

  final Map<String, String> _messageTranslateResults = {};
  final Map<String, int> _messageTranslateErrors = {};
  final Set<String> _translatingMessageIds = <String>{};
  final Map<String, String> _requestIdToMessageId = {};
  final Map<String, String> _requestIdToLanguage = {};

  String? _sessionId;
  Map<String, dynamic>? _deviceServerExtension;
  Future<Map<String, dynamic>?>? _deviceServerExtensionFuture;
  DateTime? _deviceServerExtensionFutureStartedAt;

  // 翻译 request id
  String? translationLanguageRequestId;

  // 数字人请求成功code
  int aiUserRequestSuccess = 200;

  // p2p 消息标记已读回执的时间戳
  int markP2PMessageReadReceiptTime = 0;

  Future<String> get sessionId async {
    if (_sessionId?.isNotEmpty == true) {
      return _sessionId!;
    }
    _sessionId = (await NimCore.instance.conversationIdUtil
            .conversationTargetId(conversationId))
        .data;
    return _sessionId!;
  }

  String? get p2pUserAccId {
    if (conversationType == NIMConversationType.p2p) {
      return _sessionId;
    }
    return null;
  }

  //会话ID
  final String conversationId;

  final NIMConversationType conversationType;

  int _receiptTime = 0;

  int get receiptTime => _receiptTime;

  ///only for p2p
  bool isTyping = false;

  ///当消息列表中的数据少于这个值的时候自动拉取更多消息
  ///用于批量删除和删除回调
  final int _autoFetchMessageSize = 15;

  set receiptTime(int value) {
    _receiptTime = value;
    notifyListeners();
  }

  bool showReadAck;

  String chatTitle = '';

  //联系人信息，P2P
  ContactInfo? contactInfo;

  // 会话对象在线状态（来自订阅/会话数据），避免因 ContactInfo 缺失导致状态为空
  bool? _targetOnline;

  bool get isTargetOnline => _targetOnline ?? contactInfo?.isOnline == true;

  //群信息，群组
  NIMTeam? teamInfo;

  bool mute = false;

  // 本端撤回消息 id
  String? revokeMessageId;

  /// 本端已经按单条撤回插入过 tip 的消息，避免撤回通知再插一条。
  final Set<String> _selfRevokeTipClientIds = <String>{};

  /// 收到撤回通知后已经插过 tip 的消息。
  final Set<String> _incomingRevokeTipClientIds = <String>{};

  bool _forbidMemberAddFriend = false;

  //重新编辑的消息
  RevokedMessageInfo? _reeditMessage;

  RevokedMessageInfo? get reeditMessage => _reeditMessage;

  // 正在编辑的消息（桌面端文本消息编辑）
  ChatMessage? _editingMessage;

  ChatMessage? get editingMessage => _editingMessage;

  RevokedMessageInfo? _editInputPayload;

  List<String> _sensitiveWords = [];
  String? _myTeamNick;
  NIMTeamMemberRole? _myTeamRole;
  bool _isChatBanned = false;

  void _updateSensitiveWords(String? extension) {
    _sensitiveWords = parseSensitiveWordsFromExtension(extension);
    notifyListeners();
  }

  void _updateMyTeamNick(String? nick) {
    _myTeamNick = nick?.trim();
  }

  void _updateMyTeamRole(NIMTeamMemberRole? role) {
    _myTeamRole = role;
  }

  void _updateChatBanned(bool? banned) {
    _isChatBanned = banned == true;
  }

  void _recomputeMuteStatus({NIMTeamChatBannedMode? mode}) {
    final currentRole = _myTeamRole;
    final bool isPrivileged =
        currentRole == NIMTeamMemberRole.memberRoleOwner ||
            currentRole == NIMTeamMemberRole.memberRoleManager;
    final bool isNormalMember =
        currentRole == NIMTeamMemberRole.memberRoleNormal;
    final effectiveMode = mode ?? teamInfo?.chatBannedMode;
    mute = _isChatBanned ||
        (effectiveMode == NIMTeamChatBannedMode.chatBannedModeBannedNormal &&
            isNormalMember) ||
        (effectiveMode == NIMTeamChatBannedMode.chatBannedModeBannedAll &&
            !isPrivileged);
  }

  String? get myTeamNick => _myTeamNick;

  NIMTeamMemberRole? get myTeamRole => _myTeamRole;

  bool get memberInfoRestricted {
    if (conversationType != NIMConversationType.team) {
      return false;
    }
    final role = _myTeamRole;
    final isNormal = role == null || role == NIMTeamMemberRole.memberRoleNormal;
    return _forbidMemberAddFriend && isNormal;
  }

  bool _containsSensitiveWord(String source) {
    if (_sensitiveWords.isEmpty || source.isEmpty) {
      return false;
    }
    final normalizedSource = source.toLowerCase();
    for (final word in _sensitiveWords) {
      final candidate = word.toLowerCase();
      if (candidate.isNotEmpty && normalizedSource.contains(candidate)) {
        return true;
      }
    }
    return false;
  }

  bool get _isSensitiveCheckPrivileged {
    return _myTeamRole == NIMTeamMemberRole.memberRoleOwner ||
        _myTeamRole == NIMTeamMemberRole.memberRoleManager;
  }

  bool get isSensitiveNicknameBlocked {
    if (conversationType != NIMConversationType.team ||
        _sensitiveWords.isEmpty ||
        _isSensitiveCheckPrivileged) {
      return false;
    }
    final nickname = getIt<IMLoginService>().userInfo?.name;
    if (_containsSensitiveWord(nickname ?? '')) {
      return true;
    }
    if (_containsSensitiveWord(_myTeamNick ?? '')) {
      return true;
    }
    if (_containsSensitiveWord(teamInfo?.name ?? '')) {
      return true;
    }
    return false;
  }

  String? sensitiveNicknameBlockMessage() {
    if (!isSensitiveNicknameBlocked) {
      return null;
    }
    final nickname = getIt<IMLoginService>().userInfo?.name;
    if (_containsSensitiveWord(nickname ?? '') ||
        _containsSensitiveWord(_myTeamNick ?? '')) {
      return S.of().chatMuteNicknameForbiddenUser;
    }
    if (_containsSensitiveWord(teamInfo?.name ?? '')) {
      return S.of().chatMuteNicknameForbiddenTeam;
    }
    return S.of().chatMuteNicknameForbiddenUser;
  }

  bool _containsSensitiveMessageContent(String body, {String? title}) {
    if (conversationType != NIMConversationType.team ||
        _sensitiveWords.isEmpty ||
        _isSensitiveCheckPrivileged) {
      return false;
    }
    if (title?.isNotEmpty == true && _containsSensitiveWord(title!)) {
      return true;
    }
    if (body.isNotEmpty && _containsSensitiveWord(body)) {
      return true;
    }
    return false;
  }

  void _updateForbidAddFriend(String? extension) {
    final flag =
        readTeamExtensionFlag(extension, kTeamExtensionForbidAddFriend);
    if (_forbidMemberAddFriend != flag) {
      _forbidMemberAddFriend = flag;
      notifyListeners();
    } else {
      _forbidMemberAddFriend = flag;
    }
  }

  set reeditMessage(RevokedMessageInfo? value) {
    _reeditMessage = value;
    _replyMessage = null;
    //如果被撤回的消息有被回复的消息，则重新编辑时需要显示被回复的消息
    if (value?.replyMsgId?.isNotEmpty == true) {
      NimCore.instance.messageService.getMessageListByIds(
          messageClientIds: [value!.replyMsgId!]).then((value) {
        if (value.data?.isNotEmpty == true) {
          replyMessage = ChatMessage(value.data!.first);
        }
      });
    }
    notifyListeners();
  }

  void startEditingMessage(ChatMessage message) {
    _editingMessage = message;
    _editInputPayload =
        RevokedMessageInfo.getRevokedMessage(message.nimMessage);
    _reeditMessage = null;
    _replyMessage = null;
    notifyListeners();
  }

  RevokedMessageInfo? consumeEditInputPayload() {
    final payload = _editInputPayload;
    _editInputPayload = null;
    return payload;
  }

  void cancelEditingMessage() {
    _editingMessage = null;
    _editInputPayload = null;
    notifyListeners();
  }

  void resetTyping() {
    isTyping = false;
    notifyListeners();
  }

  ChatMessage? _replyMessage;

  ChatMessage? get replyMessage => _replyMessage;

  set replyMessage(ChatMessage? value) {
    _replyMessage = value;
    notifyListeners();
  }

  bool hasMoreForwardMessages = true;
  bool hasMoreNewerMessages = false;
  bool isLoading = false;

  /// getMessageListEx 返回的分页锚点，用于上拉加载更早的消息
  NIMMessage? _historyPagingAnchor;

  /// 根据最近一次 desc 方向 getMessageListEx 的 anchor 对比结果判断是否还有更多历史消息
  bool? _historyPagingHasMore;

  bool initListener = false;
  static const int messageLimit = 20;
  static const int anchorWindowLimit = 20;

  //是否是多选状态
  bool _isMultiSelected = false;

  bool get isMultiSelected => _isMultiSelected;

  set isMultiSelected(bool value) {
    _isMultiSelected = value;
    if (!value) {
      _selectedMessages.clear();
    }
    notifyListeners();
  }

  //多选状态下选中的消息
  List<NIMMessage> _selectedMessages = [];

  List<NIMMessage> get selectedMessages => _selectedMessages.toList();

  ChatViewModel(this.conversationId, this.conversationType,
      {this.showReadAck = true}) {
    _setNIMMessageListener();
    initData();
    //初始化语音播放器
    ChatAudioPlayer.instance.initAudioPlayer();
  }

  bool voiceFromSpeaker = false;

  initData() async {
    _info('初始化开始 会话:$conversationId 类型:$conversationType');
    int v = await ConfigRepo.getAudioPlayModel();
    voiceFromSpeaker = v == ConfigRepo.audioPlayOutside;
    _sessionId = (await NimCore.instance.conversationIdUtil
            .conversationTargetId(conversationId))
        .data;
    _info('初始化完成会话ID $_sessionId');
    unawaited(_loadConversationTranslateLanguage());
    if (conversationType == NIMConversationType.p2p && _sessionId != null) {
      _info('单聊初始化，拉取联系人 $_sessionId');
      getIt<ContactProvider>().getContact(_sessionId!).then((value) {
        if (value == null) {
          _info('单聊联系人获取为空，使用会话ID兜底: $_sessionId');
          chatTitle = _sessionId!;
          notifyListeners();
          return;
        }
        updateContactInfo(value);

        chatTitle = value.getName();
        initUserState(value.user.accountId!);
        _info('单聊联系人获取成功 acc:${value.user.accountId} online:${value.isOnline}');
        // 补一轮主动刷新，确保进入会话时拿到最新在线状态（避免只依赖异步订阅回调）
        unawaited(_refreshContactInfo(value.user.accountId!));
        notifyListeners();
      });
      ChatMessageRepo.getP2PMessageReceipt(conversationId).then((result) {
        if (result.isSuccess && result.data?.timestamp != null) {
          receiptTime = result.data!.timestamp!;
          _info('单聊回执时间戳:${result.data!.timestamp!}');
        }
      });
    } else if (conversationType == NIMConversationType.team &&
        _sessionId != null) {
      _info('群聊初始化，开始拉取群资料 $_sessionId');
      ChatMessageRepo.queryTeam(_sessionId!).then((value) {
        if (value.isSuccess) {
          teamInfo = value.data;
          _updateSensitiveWords(teamInfo?.serverExtension);
          _updateForbidAddFriend(teamInfo?.serverExtension);
          chatTitle = value.data!.name;
          _info('群资料获取成功 名称:${value.data!.name}');
          try {
            _info('开始获取我的群成员信息');
            NIMChatCache.instance.getMyTeamMember(_sessionId!).then((value) {
              _updateChatBanned(value?.teamInfo.chatBanned);
              _updateMyTeamNick(value?.teamInfo.teamNick);
              _updateMyTeamRole(value?.teamInfo.memberRole);
              _recomputeMuteStatus();
              _info(
                  '群成员信息获取成功 角色:${value?.teamInfo.memberRole} 群禁言:${value?.teamInfo.chatBanned}');
              notifyListeners();
            });
          } catch (e) {
            Alog.e(
                tag: 'ChatViewModel',
                moduleName: 'initData',
                content: 'get team member error $e');
          }
        }
      });
    }
    _initFetch();
    unawaited(_ensureDeviceServerExtension());
    _info('初始化结束，启动首轮消息拉取');
  }

  ///更新语音消息的播放模式
  void updateVoicePlayModel(bool isVoiceFromSpeaker) async {
    await ConfigRepo.updateAudioPlayMode(voiceFromSpeaker
        ? ConfigRepo.audioPlayEarpiece
        : ConfigRepo.audioPlayOutside);
    voiceFromSpeaker = !voiceFromSpeaker;
    //切换后重新初始化
    ChatAudioPlayer.instance.stopAll();
    ChatAudioPlayer.instance.release();
    ChatAudioPlayer.instance.initAudioPlayer();
    notifyListeners();
  }

  ///更新对方的用户信息
  void updateContactInfo(ContactInfo? info) {
    if (info == null) {
      return;
    }
    contactInfo = info;
  }

  Future<void> _refreshContactInfo(String accountId) async {
    try {
      final refreshed = await getIt<ContactProvider>()
          .getContact(accountId, needFriend: false);
      if (refreshed != null) {
        updateContactInfo(refreshed);
        chatTitle = refreshed.getName();
        notifyListeners();
        return;
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<Map<String, dynamic>?> _ensureDeviceServerExtension() {
    final cached = _deviceServerExtension;
    if (cached != null) {
      return Future.value(cached);
    }
    final pending = _deviceServerExtensionFuture;
    if (pending != null) {
      final startedAt = _deviceServerExtensionFutureStartedAt;
      final now = DateTime.now();
      if (startedAt != null &&
          now.difference(startedAt) > const Duration(seconds: 5)) {
        _deviceServerExtensionFuture = null;
        _deviceServerExtensionFutureStartedAt = null;
      } else {
        return pending.timeout(
          const Duration(seconds: 4),
          onTimeout: () {
            _deviceServerExtensionFuture = null;
            _deviceServerExtensionFutureStartedAt = null;
            return null;
          },
        );
      }
    }
    _deviceServerExtensionFutureStartedAt = DateTime.now();
    _deviceServerExtensionFuture = _loadDeviceServerExtension();
    return _deviceServerExtensionFuture!;
  }

  Future<Map<String, dynamic>?> _loadDeviceServerExtension() async {
    try {
      final result = await NimCore.instance.loginService
          .getCurrentLoginClient()
          .timeout(const Duration(seconds: 3));
      final client = result.isSuccess ? result.data : null;
      final extension = _buildDeviceServerExtension(client);
      _deviceServerExtension = extension;
      return extension;
    } on TimeoutException {
      return null;
    } catch (_) {
      return null;
    } finally {
      _deviceServerExtensionFuture = null;
      _deviceServerExtensionFutureStartedAt = null;
    }
  }

  Map<String, dynamic> _buildDeviceServerExtension(NIMLoginClient? client) {
    String typeLabel;
    switch (client?.type) {
      case NIMLoginClientType.loginClientTypeAndroid:
        typeLabel = 'android';
        break;
      case NIMLoginClientType.loginClientTypeIOS:
        typeLabel = 'ios';
        break;
      case NIMLoginClientType.loginClientTypePC:
        typeLabel = 'pc';
        break;
      case NIMLoginClientType.loginClientTypeMac:
        typeLabel = 'mac';
        break;
      case NIMLoginClientType.loginClientTypeWeb:
        typeLabel = 'web';
        break;
      case NIMLoginClientType.loginClientTypeRestful:
        typeLabel = 'rest';
        break;
      case NIMLoginClientType.loginClientTypeHarmony:
        typeLabel = 'harmony';
        break;
      case NIMLoginClientType.loginClientTypeWinPhone:
        typeLabel = 'winphone';
        break;
      case NIMLoginClientType.loginClientTypeUnknown:
      case null:
        typeLabel = 'unknown';
        break;
    }

    return {
      'type': typeLabel,
      'os': client?.os ?? '',
      'clientId': client?.clientId ?? '',
      'clientIp': client?.clientIP ?? '',
    };
  }

  Future<Map<String, dynamic>?> _mergeServerExtension(
    String? existingExtension, {
    Map<String, dynamic>? extraFields,
    bool includeDeviceExtension = true,
  }) async {
    final merged = <String, dynamic>{};
    if (existingExtension?.isNotEmpty == true) {
      try {
        final decoded = jsonDecode(existingExtension!);
        if (decoded is Map) {
          merged.addAll(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {
        merged['raw'] = existingExtension;
      }
    }

    if (includeDeviceExtension) {
      final deviceExtension = await _ensureDeviceServerExtension();
      if (deviceExtension != null && deviceExtension.isNotEmpty) {
        merged['d'] = deviceExtension;
      }
    }

    extraFields?.forEach((key, value) {
      if (value == null) {
        merged.remove(key);
      } else {
        merged[key] = value;
      }
    });

    return merged.isEmpty ? null : merged;
  }

  Future<void> _applyDeviceServerExtension(NIMMessage message) async {
    final merged = await _mergeServerExtension(message.serverExtension);
    if (merged == null) {
      return;
    }
    message.serverExtension = jsonEncode(merged);
  }

  ///初始化用户在线状态
  void initUserState(String accountId) {
    if (!AIUserManager.instance.isAIUser(accountId)) {
      SubscriptionManager.instance.subscribeUserStatus([accountId]);
    }
  }

  List<ChatMessage> _messageList = [];

  List<ChatMessage> get messageList => _messageList.toList();

  bool _isSameMessageIdentity(NIMMessage left, NIMMessage right) {
    final leftClientId = left.messageClientId;
    final rightClientId = right.messageClientId;
    if (leftClientId?.isNotEmpty == true &&
        leftClientId == rightClientId &&
        rightClientId?.isNotEmpty == true) {
      return true;
    }

    final leftServerId = left.messageServerId;
    final rightServerId = right.messageServerId;
    if (leftServerId?.isNotEmpty == true &&
        leftServerId == rightServerId &&
        rightServerId?.isNotEmpty == true) {
      return true;
    }

    return left.createTime == right.createTime &&
        left.senderId == right.senderId;
  }

  bool _holdIncomingMessageUpdates = false;
  final List<ChatMessage> _pendingIncomingMessages = [];
  ValueChanged<int>? onPendingIncomingMessageCountChanged;

  void updateHoldIncomingMessages(bool hold) {
    if (_holdIncomingMessageUpdates == hold) {
      return;
    }
    _holdIncomingMessageUpdates = hold;
    onPendingIncomingMessageCountChanged?.call(_pendingIncomingMessages.length);
    if (!hold) {
      _flushPendingIncomingMessages();
    }
  }

  void _flushPendingIncomingMessages() {
    if (_pendingIncomingMessages.isEmpty) {
      onPendingIncomingMessageCountChanged?.call(0);
      return;
    }
    final pending = List<ChatMessage>.from(_pendingIncomingMessages);
    _pendingIncomingMessages.clear();
    onPendingIncomingMessageCountChanged?.call(0);
    _insertMessages(pending, toEnd: false);
    _scrollToEnd?.call();
  }

  void _queueIncomingMessages(List<ChatMessage> messages) {
    for (final message in messages) {
      final index = _pendingIncomingMessages.indexWhere((element) {
        return _isSameMessageIdentity(element.nimMessage, message.nimMessage);
      });
      if (index >= 0) {
        _pendingIncomingMessages[index] = message;
      } else {
        _pendingIncomingMessages.add(message);
      }
    }
    onPendingIncomingMessageCountChanged?.call(_pendingIncomingMessages.length);
  }

  final Map<String, List<NIMMessageQuickComment>> _quickCommentMap = {};
  final Map<String, QuickReactionAvatarInfo> _quickCommentAvatarCache = {};

  List<NIMMessageQuickComment> quickCommentsForMessage(NIMMessage message) {
    final key = _quickCommentCacheKeyFromMessage(message);
    if (key == null) {
      return const [];
    }
    final comments = _quickCommentMap[key];
    if (comments == null || comments.isEmpty) {
      return const [];
    }
    return List<NIMMessageQuickComment>.from(comments);
  }

  Map<int, List<NIMMessageQuickComment>> quickCommentGroupsForMessage(
      NIMMessage message) {
    final comments = quickCommentsForMessage(message);
    if (comments.isEmpty) {
      return const {};
    }
    final grouped = <int, List<NIMMessageQuickComment>>{};
    for (final comment in comments) {
      final index = comment.index;
      if (index == null) {
        continue;
      }
      grouped.putIfAbsent(index, () => []).add(comment);
    }
    return grouped;
  }

  QuickReactionAvatarInfo? quickReactionAvatar(String accountId) {
    return _quickCommentAvatarCache[accountId];
  }

  //收到消息后滚动到最下边的回调
  void Function()? _scrollToEnd;

  set scrollToEnd(void Function()? scrollToEnd) {
    _scrollToEnd = scrollToEnd;
  }

  void Function(
      {required int changeCount,
      required bool isRemove,
      required bool toEnd})? onMessageListWillChange;

  void _notifyMessageListWillChange(int changeCount,
      {required bool isRemove, required bool toEnd}) {
    if (changeCount <= 0) {
      return;
    }
    final callback = onMessageListWillChange;
    if (callback == null) {
      return;
    }
    if (!isRemove && !toEnd && _messageList.isEmpty) {
      return;
    }
    callback(changeCount: changeCount, isRemove: isRemove, toEnd: toEnd);
  }

  bool _allowMarkReadReceipts = false;

  bool get allowMarkReadReceipts => _allowMarkReadReceipts;

  void updateAllowMarkReadReceipts(bool allow) {
    if (_allowMarkReadReceipts == allow) {
      return;
    }
    _allowMarkReadReceipts = allow;
  }

  NIMMessage? getAnchor(NIMQueryDirection direction) {
    if (_messageList.isEmpty) {
      return null;
    }
    return direction == NIMQueryDirection.asc
        ? _messageList.first.nimMessage
        : _messageList.last.nimMessage;
  }

  set messageList(List<ChatMessage> value) {
    _messageList = value;
    notifyListeners();
    unawaited(_refreshQuickCommentsForMessages(List<ChatMessage>.from(value)));
  }

  final subscriptions = <StreamSubscription>[];

  bool _isFilterMessage(NIMMessage message) {
    if (SystemAccounts.shouldHideMessage(message)) {
      return true;
    }
    if (message.messageType == NIMMessageType.notification &&
        message.attachment is NIMMessageNotificationAttachment) {
      var attachment = message.attachment as NIMMessageNotificationAttachment;
      if (attachment.type == NIMMessageNotificationType.teamUpdateTInfo) {
        // 过滤被邀请人相关通知消息
        // if (attachment.updatedTeamInfo?.agreeMode != null &&
        //     attachment.updatedTeamInfo?.agreeMode != NIMTeamAgreeMode.unknown) {
        //   return true;
        // }
        // // 过滤群信息扩展参数变更通知消息
        // if (attachment.updatedTeamInfo?.serverExtension?.isNotEmpty == true) {
        //   return true;
        // }
      }
    }
    return false;
  }

  void _setNIMMessageListener() {
    if (initListener) return;
    initListener = true;
    _logI('message init listener');
    //new message
    subscriptions.add(
        NimCore.instance.messageService.onReceiveMessages.listen((event) async {
      if (event.isEmpty) {
        return;
      }
      // 非当前会话：仅做后台预下载（若开启）
      if (event.first.conversationId != conversationId) {
        unawaited(_maybePrefetchForOtherSessions(event));
        return;
      }
      _logI('receive msg -->> ${event.length}');
      List<NIMMessage> list = event.where((element) {
        return element.conversationId == conversationId &&
            element.messageServerId != null &&
            !_isFilterMessage(element);
      }).toList();
      if (list.isNotEmpty) {
        // _handleSensitiveAlerts(list);
        var res = await ChatMessageRepo.fillUserInfo(list);
        //用户数据填充完成后再更新过滤
        //解决非常罕见的在填充数据时，消息状态更新回调，导致消息多一条的问题
        final incoming = res
            .where((element) => !_updateNimMessage(element.nimMessage))
            .toList();
        if (incoming.isEmpty) {
          return;
        }
        if (_holdIncomingMessageUpdates) {
          _queueIncomingMessages(incoming);
          return;
        }
        _insertMessages(incoming, toEnd: false);
        _scrollToEnd?.call();
      }
    }));
    //message status change
    subscriptions
        .add(NimCore.instance.messageService.onSendMessage.listen((msg) {
      //非当前会话的消息不处理
      if (msg.conversationId != conversationId) {
        return;
      }
      _logI(
          'onSendMessage ${msg.messageClientId} status change -->> ${msg.sendingState}, ${msg.attachmentUploadState}');
      _maybeLogImageSendFailureFromStatus(msg);
      if (_bindOutgoingImagePlaceholderStatus(msg)) {
        return;
      }
      if (_updateNimMessage(msg,
                  resort:
                      msg.sendingState == NIMMessageSendingState.succeeded) ==
              false &&
          msg.conversationId == conversationId) {
        //撤回的本地消息，不插入
        final chatMessage = ChatMessage(msg);
        if (chatMessage.isRevoke) {
          return;
        }
        //如果更新失败则添加
        _insertMessages([ChatMessage(msg)], toEnd: false);
        _scrollToEnd?.call();
      }
    }));

    subscriptions
        .add(ChatServiceObserverRepo.observeMessageDelete().listen((event) {
      if (event.isNotEmpty) {
        for (var msg in event) {
          if (msg.messageRefer?.conversationId == conversationId &&
              msg.messageRefer?.conversationType == conversationType) {
            _messageList.removeWhere((element) {
              final match = element.nimMessage.messageClientId ==
                  msg.messageRefer?.messageClientId;
              if (match) {
                _evictQuickCommentsForMessage(element.nimMessage);
              }
              return match;
            });
            _selectedMessages.removeWhere(
                (e) => e.messageClientId == msg.messageRefer?.messageClientId);
          }
        }
        if (_messageList.length < _autoFetchMessageSize &&
            hasMoreForwardMessages) {
          fetchMoreMessage(NIMQueryDirection.desc);
        }
        notifyListeners();
      }
    }));

    subscriptions.add(NimCore
        .instance.messageService.onMessageQuickCommentNotification
        .listen(_handleQuickCommentNotification));

    subscriptions
        .add(NimCore.instance.aiService.onProxyAIModelCall.listen((event) {
      final reqId = event.requestId;
      if (reqId == null || !_requestIdToMessageId.containsKey(reqId)) {
        return;
      }
      final messageId = _requestIdToMessageId.remove(reqId);
      _requestIdToLanguage.remove(reqId);
      if (messageId == null || messageId.isEmpty) {
        return;
      }
      _translatingMessageIds.remove(messageId);
      _messageTranslateErrors.remove(messageId);
      if (event.code == aiUserRequestSuccess &&
          event.content?.msg?.isNotEmpty == true) {
        _messageTranslateResults[messageId] = event.content!.msg!;
      } else {
        _messageTranslateErrors[messageId] = event.code ?? -1;
      }
      notifyListeners();
    }));

    //昵称更新
    subscriptions.add(NIMChatCache.instance.contactInfoNotifier.listen((event) {
      if (conversationType == NIMConversationType.p2p &&
          event.user.accountId == _sessionId) {
        updateContactInfo(event);
        chatTitle = event.getName();
      }
      notifyListeners();
    }));

    if (conversationType == NIMConversationType.team) {
      //team message receipt
      subscriptions.add(
          ChatServiceObserverRepo.observeTeamMessageReceipt().listen((event) {
        for (var element in event) {
          _updateTeamReceipt(element);
        }
      }));

      //群信息更新
      subscriptions.add(NIMChatCache.instance.teamInfoNotifier.listen((event) {
        if (event.teamId == _sessionId) {
          teamInfo = event;
          chatTitle = event.name;
          _updateSensitiveWords(teamInfo?.serverExtension);
          _updateForbidAddFriend(teamInfo?.serverExtension);
          final role = NIMChatCache.instance.myTeamRole();
          _updateMyTeamRole(role);
          _recomputeMuteStatus();
          notifyListeners();
        }
      }));

      //群成员更新
      subscriptions
          .add(NIMChatCache.instance.teamMembersNotifier.listen((event) {
        if (event.isEmpty) {
          return;
        }
        if (event.first.teamInfo.teamId == _sessionId) {
          for (var member in event) {
            if (member.teamInfo.accountId == IMKitClient.account()) {
              _updateChatBanned(member.teamInfo.chatBanned);
              _updateMyTeamNick(member.teamInfo.teamNick);
              _updateMyTeamRole(member.teamInfo.memberRole);
              _recomputeMuteStatus();
            }
          }
          notifyListeners();
        }
      }));
    } else if (conversationType == NIMConversationType.p2p) {
      //p2p message receipt
      subscriptions
          .add(ChatServiceObserverRepo.observeMessageReceipt().listen((event) {
        _updateP2PReceipt(event);
      }));

      subscriptions.add(ChatServiceObserverRepo.observeCustomNotification()
          .listen((notifications) {
        notifications.forEach((notification) {
          if (notification.senderId != _sessionId ||
              notification.conversationType != NIMConversationType.p2p) {
            return;
          }
          var content = notification.content;
          if (content?.isNotEmpty == true) {
            Map<String, dynamic> options = jsonDecode(content!);
            if (options[typeState] == 1) {
              isTyping = true;
            } else {
              isTyping = false;
            }
            notifyListeners();
          }
        });
      }));

      // subscriptions.add(NimCore.instance.subscriptionService.onUserStatusChanged
      //     .listen((List<NIMUserStatus> userList) {
      //   bool shouldNotify = false;
      //   final targetAccountId = conversationType == NIMConversationType.p2p
      //       ? ChatKitUtils.getConversationTargetId(conversationId)
      //       : null;
      //   for (final user in userList) {
      //     final String accountId = user.accountId;
      //     if (targetAccountId != null && accountId == targetAccountId) {
      //       final Map<String, dynamic> serverExtension =
      //           jsonDecode(user.serverExtension ?? '{}');
      //       final List? otherOnlineDevices = serverExtension['online'];
      //       bool isOnline =
      //           user.statusType == 1 || otherOnlineDevices?.isNotEmpty == true;
      //       _targetOnline = isOnline;
      //       contactInfo?.isOnline = isOnline;
      //       shouldNotify = true;
      //       if (!isOnline && accountId.isNotEmpty) {
      //         Future.delayed(Duration(seconds: 5)).then((_) {
      //           getIt<ContactProvider>()
      //               .getContact(user.accountId, needRefresh: true);
      //           _refreshContactInfo(accountId);
      //         });
      //       }
      //     }
      //   }
      //   if (shouldNotify) {
      //     notifyListeners();
      //   }
      // }));
    }

    //监听消息修改
    subscriptions
        .add(ChatServiceObserverRepo.observeModifyMessage().listen((msgList) {
      if (msgList.isEmpty) {
        return;
      }
      // 将 msgList 转换为 Map<messageId, Message>
      final msgMap = {for (var msg in msgList) msg.messageClientId: msg};
      // 生成新列表：存在则替换，否则保留原元素
      List<ChatMessage> updatedList = messageList.map((msg) {
        if (msgMap.containsKey(msg.nimMessage.messageClientId)) {
          msg.nimMessage = msgMap[msg.nimMessage.messageClientId!]!;
        }
        return msg;
      }).toList();
      _messageList = updatedList;
      notifyListeners();
    }));

    //监听消息撤回
    subscriptions
        .add(ChatServiceObserverRepo.observeRevokeMessage().listen((messages) {
      _logI('received revokeMessage notify and save a local message');
      messages.forEach((e) {
        if (e.messageRefer?.conversationId == conversationId) {
          _onMessageRevokedNotify(e);
        }
      });
    }));

    //监听Pin消息变化
    subscriptions
        .add(NIMChatCache.instance.pinnedMessagesNotifier.listen((event) {
      Alog.d(tag: 'ChatViewModel', content: 'pinnedMessagesNotifier $event');
      event = event as PinMessageEvent;
      if (event.notification?.pinState == NIMMessagePinState.notPinned &&
          event.notification?.pin != null) {
        _updateMessagePin(event.notification!.pin!, delete: true);
      } else if (event.type == PinEventType.init) {
        for (var message in messageList) {
          message.pinOption = null;
        }
        for (var pin in event.pinMessages) {
          _updateMessagePin(pin);
        }
      } else if (event.notification?.pin != null) {
        _updateMessagePin(event.notification!.pin!);
      }
    }));
  }

  Future<void> _maybePrefetchForOtherSessions(List<NIMMessage> messages) async {
    final settings = MediaSettingsService.instance.settings;
    if (!settings.autoDownload) {
      return;
    }

    for (final message in messages) {
      if (message.conversationId == conversationId) {
        continue;
      }
      final attachment = message.attachment;
      if (attachment is! NIMMessageAttachment) {
        continue;
      }
      if (attachment is! NIMMessageImageAttachment &&
          attachment is! NIMMessageVideoAttachment) {
        continue;
      }
      if (_hasLocalAttachment(attachment)) {
        continue;
      }

      final String url = _prefetchThumbUrl(attachment) ?? '';
      if (url.isEmpty) {
        continue;
      }

      final key = _prefetchKey(message, attachment);
      if (key == null || _prefetchingAttachmentIds.contains(key)) {
        continue;
      }

      final allow = await MediaAutoDownloadPolicy.shouldAutoDownload(
        settings: settings,
        attachment: attachment,
      );
      if (!allow) {
        continue;
      }

      final params = NIMDownloadMessageAttachmentParams(
        attachment: attachment,
        type: NIMDownloadAttachmentType.nimDownloadAttachmentTypeSource,
        thumbSize: attachment is NIMMessageVideoAttachment
            ? NIMSize(width: attachment.width, height: attachment.height)
            : NIMSize(),
        messageClientId: message.messageClientId,
      );

      _prefetchingAttachmentIds.add(key);
      try {
        // 先预取缩略图，使用与渲染相同的 URL/参数确保缓存命中。
        await _precacheImageGlobal(
          CachedNetworkImageProvider(url, cacheKey: url),
        );
        await NimCore.instance.storageService.downloadAttachment(params);
      } catch (_) {
        _prefetchingAttachmentIds.remove(key);
      }
    }
  }

  Future<void> _precacheImageGlobal(ImageProvider provider) {
    final completer = Completer<void>();
    final stream = provider.resolve(const ImageConfiguration());
    late final ImageStreamListener listener;
    listener = ImageStreamListener((_, __) {
      completer.complete();
      stream.removeListener(listener);
    }, onError: (Object error, StackTrace? stackTrace) {
      if (!completer.isCompleted) {
        completer.completeError(error, stackTrace);
      }
      stream.removeListener(listener);
    });
    stream.addListener(listener);
    return completer.future;
  }

  String? _prefetchThumbUrl(NIMMessageAttachment attachment) {
    if (attachment is NIMMessageImageAttachment) {
      final baseUrl = attachment.url ?? '';
      if (baseUrl.isEmpty) return null;
      final logicalSize = _logicalScreenSize();
      if (logicalSize.isEmpty) return null;
      final int width = ((logicalSize.width < logicalSize.height
                  ? logicalSize.width
                  : logicalSize.height) ~/
              2)
          .toInt();
      Thumb thumb = Thumb.Internal;
      if (attachment.width != null &&
          attachment.height != null &&
          attachment.width! > 0 &&
          attachment.height! > 0) {
        final int ratio = attachment.width! > attachment.height!
            ? attachment.width! ~/ attachment.height!
            : attachment.height! ~/ attachment.width!;
        thumb = ratio > 4 ? Thumb.External : Thumb.Internal;
      }
      return ThumbHelper.appendQueryParams(
        baseUrl,
        ThumbHelper.toImageThumbParams(thumb, width, width),
      );
    }

    if (attachment is NIMMessageVideoAttachment) {
      return ThumbHelper.makeVideoThumbUrl(attachment.url);
    }
    return null;
  }

  Size _logicalScreenSize() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) {
      return Size.zero;
    }
    final view = views.first;
    final dp = view.devicePixelRatio;
    final physical = view.physicalSize;
    return Size(physical.width / dp, physical.height / dp);
  }

  String? _prefetchKey(NIMMessage message, NIMMessageAttachment attachment) {
    return message.messageServerId ??
        message.messageClientId ??
        attachment.hashCode.toString();
  }

  bool _hasLocalAttachment(NIMMessageAttachment attachment) {
    try {
      final dynamic candidate = attachment;
      final String? path = candidate.path;
      if (path != null && path.isNotEmpty && File(path).existsSync()) {
        return true;
      }
    } catch (_) {
      // Ignore reflection errors
    }
    return false;
  }

  void _onMessageRevokedNotify(NIMMessageRevokeNotification notification) {
    final clientId = notification.messageRefer?.messageClientId;
    final isSelfRevoker = notification.revokeAccountId == IMKitClient.account();
    if (isSelfRevoker &&
        clientId != null &&
        (revokeMessageId == clientId ||
            _selfRevokeTipClientIds.contains(clientId))) {
      return;
    }
    unawaited(_saveRevokeTipFromNotification(notification));
  }

  Future<void> _saveRevokeTipFromNotification(
      NIMMessageRevokeNotification notification) async {
    final refer = notification.messageRefer;
    if (refer?.conversationId != conversationId) {
      return;
    }
    final clientId = refer?.messageClientId;
    if (clientId != null && !_incomingRevokeTipClientIds.add(clientId)) {
      return;
    }
    final pos = _messageIndexByClientId(clientId);
    final wasVisible = pos >= 0;
    final original = wasVisible ? _messageList[pos] : null;
    final myId = IMKitClient.account();
    final targetId = original?.nimMessage.senderId ?? refer?.senderId;
    final revokerId = notification.revokeAccountId;
    final involved = myId != null && (myId == revokerId || myId == targetId);
    if (!involved) {
      _removeMessageByClientId(clientId);
      return;
    }

    final tipText = await _revokeTipTextForViewer(
      revokerId: revokerId,
      targetId: targetId,
      original: original?.nimMessage,
    );
    NIMResult<NIMMessage>? saved;
    if (original != null) {
      saved =
          await ChatKitClientRepo.instance.onMessageRevoked(original, tipText);
    } else if (refer?.conversationId?.isNotEmpty == true) {
      saved = await _insertPlainRevokeTip(refer!, tipText);
    }
    if (saved == null || !saved.isSuccess || saved.data == null) {
      return;
    }
    final currentPos = _messageIndexByClientId(clientId);
    if (currentPos >= 0) {
      _evictQuickCommentsForMessage(_messageList[currentPos].nimMessage);
      _messageList[currentPos] = ChatMessage(saved.data!);
      _selectedMessages
          .removeWhere((element) => element.messageClientId == clientId);
    } else if (wasVisible) {
      _insertMessages([ChatMessage(saved.data!)], toEnd: false);
    }
    notifyListeners();
  }

  int _messageIndexByClientId(String? clientId) {
    if (clientId == null || clientId.isEmpty) {
      return -1;
    }
    return _messageList.indexWhere(
        (element) => element.nimMessage.messageClientId == clientId);
  }

  void _removeMessageByClientId(String? clientId) {
    final pos = _messageIndexByClientId(clientId);
    if (pos < 0) {
      return;
    }
    final removed = _messageList.removeAt(pos);
    _evictQuickCommentsForMessage(removed.nimMessage);
    _selectedMessages
        .removeWhere((element) => element.messageClientId == clientId);
    notifyListeners();
  }

  Future<String> _revokeTipTextForViewer({
    required String? revokerId,
    required String? targetId,
    required NIMMessage? original,
  }) async {
    final l10n = S.of();
    final content = original == null
        ? l10n.chatMessageRevokedContentGeneric
        : _resolveOperationMessageContent(original);
    final myId = IMKitClient.account();
    if (myId != null && myId == revokerId) {
      if (myId == targetId) {
        return l10n.chatMessageRevokeSelfTip(content);
      }
      return l10n.chatMessageRevokeOtherTip(content);
    }
    final revokerName = await _revokeDisplayName(revokerId);
    final targetName = await _revokeDisplayName(targetId);
    return l10n.chatMessageRevokedOperatorTip(revokerName, targetName, content);
  }

  Future<String> _revokeDisplayName(String? accountId) async {
    final myId = IMKitClient.account();
    if (accountId == null || accountId.isEmpty) {
      return '';
    }
    if (accountId == myId) {
      return S.of().chatPronounSelf;
    }
    try {
      final name = await accountId.getUserName(needAlias: true);
      if (name.isNotEmpty) {
        return name;
      }
    } catch (_) {}
    return accountId;
  }

  Future<NIMResult<NIMMessage>> _insertPlainRevokeTip(
      NIMMessageRefer refer, String tipText) async {
    final created = await MessageCreator.createTextMessage(tipText);
    if (!created.isSuccess || created.data == null) {
      return NIMResult.failure(message: 'build message error');
    }
    final message = created.data!;
    message.localExtension = jsonEncode({ChatMessage.keyRevokeMsg: true});
    message.messageConfig = NIMMessageConfig(
      unreadEnabled: false,
      lastMessageUpdateEnabled: true,
    );
    message.isSelf = refer.senderId == IMKitClient.account();
    return NimCore.instance.messageService.insertMessageToLocal(
      message: message,
      conversationId: refer.conversationId!,
      senderId: refer.senderId,
      createTime: refer.createTime,
    );
  }

  ///将消息插入列表，确保插入后的消息新消息在前，
  ///[toEnd] true:插入到最后，false:插入到最前
  void _insertMessages(List<ChatMessage> messages, {bool toEnd = true}) {
    if (messages.isEmpty) {
      return;
    }
    if (_messageList.isNotEmpty) {
      _notifyMessageListWillChange(messages.length,
          isRemove: false, toEnd: toEnd);
    }
    //如果第一条比最后一条旧，则反转,确保最新的消息在最前
    bool needReverse = messages.first.nimMessage.createTime! <
        messages.last.nimMessage.createTime!;
    if (needReverse) {
      messages = messages.reversed.toList();
    }
    if (_messageList.isEmpty) {
      _messageList.addAll(messages);
    } else {
      //获取第一条，结果为最新的消息
      var lastMsg = messages.first;
      var index = 0;
      if (toEnd) {
        //如果最新消息比消息列表中最后一条消息还要旧，则插入到最后
        if (lastMsg.nimMessage.createTime! <
            _messageList.last.nimMessage.createTime!) {
          index = _messageList.length;
        } else {
          //则从后遍历，插入到比自己新的消息之后的位置
          for (int i = _messageList.length - 1; i >= 0; i--) {
            //找到第一条比最新的消息更新的消息，插入到该消息后面
            if (lastMsg.nimMessage.createTime! <
                _messageList[i].nimMessage.createTime!) {
              index = i + 1;
              break;
            }
          }
        }
      } else if (lastMsg.nimMessage.createTime! <
          _messageList.first.nimMessage.createTime!) {
        //如果消息列表中的第一条消息比最新消息新，则从前遍历，插入到比自己旧的消息之前的位置
        for (int i = 0; i < _messageList.length; i++) {
          //找到第一条比最新的消息旧的消息，插入到该消息前面
          if (lastMsg.nimMessage.createTime! >
              _messageList[i].nimMessage.createTime!) {
            index = i;
            break;
          }
        }
      }

      _logD('insert message at $index to end:$toEnd');
      _messageList.insertAll(index, messages);
      _messageList
          .sort((a, b) => b.nimMessage.createTime! - a.nimMessage.createTime!);
    }
    notifyListeners();
    unawaited(
        _refreshQuickCommentsForMessages(List<ChatMessage>.from(messages)));
  }

  Future<String?> _resolveDebugIncomingTeamSenderId() async {
    if (conversationType != NIMConversationType.team &&
        conversationType != NIMConversationType.superTeam) {
      return null;
    }
    final selfAccount = IMKitClient.account();
    final teamId = await sessionId;
    if (teamId.isEmpty) {
      return null;
    }

    final ownerId = teamInfo?.ownerAccountId;
    if (ownerId?.isNotEmpty == true && ownerId != selfAccount) {
      return ownerId;
    }

    final teamType = conversationType == NIMConversationType.superTeam
        ? NIMTeamType.typeSuper
        : NIMTeamType.typeNormal;

    String? nextToken;
    var finished = false;
    while (!finished) {
      final option = NIMTeamMemberQueryOption(
        roleQueryType: NIMTeamMemberRoleQueryType.memberRoleQueryTypeAll,
        nextToken: nextToken,
        limit: 100,
      );
      try {
        final result = await NimCore.instance.teamService
            .getTeamMemberList(teamId, teamType, option);
        if (!result.isSuccess || result.data == null) {
          break;
        }
        final members = result.data?.memberList;
        if (members != null) {
          for (final member in members) {
            final account = member.accountId;
            if (account.isNotEmpty && account != selfAccount) {
              return account;
            }
          }
        }
        finished = result.data?.finished ?? true;
        nextToken = result.data?.nextToken;
        if (nextToken?.isEmpty ?? true) {
          nextToken = null;
        }
        if (!finished && nextToken == null) {
          finished = true;
        }
      } catch (_) {
        break;
      }
    }
    return null;
  }

  Future<bool> debugInjectIncomingTeamMessage(
      {int count = 100, int intervalMs = 30}) async {
    if (count <= 0 ||
        conversationType != NIMConversationType.team &&
            conversationType != NIMConversationType.superTeam) {
      return false;
    }
    final senderId = await _resolveDebugIncomingTeamSenderId();
    if (senderId == null || senderId.isEmpty) {
      return false;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < count; i++) {
      final content = '临时模拟收到消息 ${i + 1}/$count ${DateTime.now()}';
      final buildResult = await MessageCreator.createTextMessage(
          Encrypt.shared.encrypt(content));
      final msg = buildResult.data;
      if (!buildResult.isSuccess || msg == null) {
        return false;
      }
      msg.senderId = senderId;
      msg.conversationId = conversationId;
      msg.conversationType = conversationType;
      msg.createTime = now + i;

      final filled = await ChatMessageRepo.fillUserInfo([msg]);
      final insertList = filled.isNotEmpty ? filled : [ChatMessage(msg)];
      _insertMessages(insertList, toEnd: false);

      if (i < count - 1 && intervalMs > 0) {
        await Future.delayed(Duration(milliseconds: intervalMs));
      }
    }
    return true;
  }

  void sendInputNotification(bool isTyping) {
    Map<String, dynamic> content = {typeState: isTyping ? 1 : 0};
    var json = jsonEncode(content);
    var params = NIMSendCustomNotificationParams(
        notificationConfig:
            NIMNotificationConfig(unreadEnabled: false, offlineEnabled: false),
        pushConfig: NIMNotificationPushConfig(pushEnabled: false));
    ChatMessageRepo.sendCustomNotification(conversationId, json, params);
  }

  void _initFetch() async {
    _info('首屏消息拉取开始');
    _historyPagingAnchor = null;
    _historyPagingHasMore = null;
    hasMoreForwardMessages = true;
    hasMoreNewerMessages = false;
    _fetchMoreMessage(anchor: null, init: true);
  }

  Future<void> loadAllNewerUntilEnd({int maxRounds = 50}) async {
    var rounds = 0;
    while (hasMoreNewerMessages && rounds < maxRounds) {
      if (!isLoading) {
        fetchMoreMessage(NIMQueryDirection.asc);
      }
      var waitSpins = 0;
      while (isLoading && waitSpins < 40) {
        await Future.delayed(const Duration(milliseconds: 50));
        waitSpins++;
      }
      rounds++;
    }
  }

  Future<void> fastJumpToLatest() async {
    _logI('fastJumpToLatest -->>');
    isMultiSelected = false;
    _selectedMessages.clear();
    _messageList.clear();
    _pendingIncomingMessages.clear();
    onPendingIncomingMessageCountChanged?.call(0);
    _quickCommentMap.clear();
    _historyPagingAnchor = null;
    _historyPagingHasMore = null;
    hasMoreForwardMessages = true;
    hasMoreNewerMessages = false;
    isLoading = false;
    notifyListeners();

    _initFetch();

    var waitSpins = 0;
    while (isLoading && waitSpins < 40) {
      await Future.delayed(const Duration(milliseconds: 50));
      waitSpins++;
    }
  }

  Future<void> loadMessageWithAnchor(NIMMessage anchor,
      {int windowLimit = anchorWindowLimit}) async {
    _logI('initFetch -->> anchor:${anchor.text}');
    _messageList.clear();
    _quickCommentMap.clear();
    _historyPagingAnchor = null;
    _historyPagingHasMore = null;
    hasMoreForwardMessages = true;
    hasMoreNewerMessages = true;
    await _fetchMessageListBothDirect(anchor, windowLimit: windowLimit);
  }

  Future<void> _fetchMessageListBothDirect(NIMMessage anchor,
      {int windowLimit = anchorWindowLimit}) async {
    _logI('fetchMessageListBothDirect');

    isLoading = true;

    NIMMessageListOption optionNewer = NIMMessageListOption(
      conversationId: conversationId,
      limit: windowLimit,
      direction: NIMQueryDirection.asc,
      anchorMessage: anchor,
      onlyQueryLocal: true,
    );
    final newerMsgs = await ChatMessageRepo.getMessageList(optionNewer,
        enablePin: IMKitClient.enablePin, addUserInfo: true);

    if (newerMsgs.isSuccess) {
      hasMoreNewerMessages = newerMsgs.data?.isNotEmpty == true;
      if (newerMsgs.data?.isNotEmpty == true) {
        _messageList.addAll(newerMsgs.data!.reversed);
      }
    }

    ChatMessage anchorMessage = ChatMessage(anchor);
    var contact = await getIt<ContactProvider>()
        .getContact(anchor.senderId!, needFriend: false);
    anchorMessage.fromUser = contact?.user;

    List<NIMMessagePin> pinRes = NIMChatCache.instance.pinnedMessages;
    if (pinRes.isNotEmpty) {
      var pinList = pinRes;
      anchorMessage.pinOption = pinList.firstWhereOrNull(
          (pin) => _isSameMessage(anchorMessage.nimMessage, pin));
    }

    _messageList.add(anchorMessage);

    NIMMessageListOption optionOlder = NIMMessageListOption(
      conversationId: conversationId,
      limit: windowLimit,
      direction: NIMQueryDirection.desc,
      anchorMessage: anchor,
      onlyQueryLocal: true,
    );
    final olderMsgs = await ChatMessageRepo.getMessageList(optionOlder,
        enablePin: IMKitClient.enablePin, addUserInfo: true);
    if (olderMsgs.isSuccess) {
      hasMoreForwardMessages = olderMsgs.data?.isNotEmpty == true;
      if (olderMsgs.data?.isNotEmpty == true) {
        _messageList.addAll(olderMsgs.data!);
      }
    }

    isLoading = false;

    notifyListeners();
  }

  fetchMoreMessage(NIMQueryDirection direction) {
    _fetchMoreMessage(
      anchor: getAnchor(direction),
      direction: direction,
      useSavedAnchor: direction == NIMQueryDirection.desc,
    );
  }

  /// 与 [ChatMessageRepo.getMessageList] 逻辑一致，但调用 SDK 的 getMessageListEx，
  /// 并记录返回结果中的 anchorMessage 供后续分页使用。
  Future<NIMResult<List<ChatMessage>>> getMessageListEx(
    NIMMessageListOption option, {
    bool enablePin = true,
    bool addUserInfo = true,
  }) async {
    final msgRes =
        await NimCore.instance.messageService.getMessageListEx(option);
    if (msgRes.isSuccess &&
        msgRes.data != null &&
        msgRes.data?.messages != null) {
      final anchor = msgRes.data!.anchorMessage;
      if (option.direction == NIMQueryDirection.desc) {
        _historyPagingHasMore = _updateHistoryPagingAnchor(anchor);
        _info(
            'getMessageListEx 分页锚点 serverId:${anchor?.messageServerId} clientId:${anchor?.messageClientId} 还有更多:${_historyPagingHasMore}');
      }
      List<ChatMessage> result;
      if (addUserInfo) {
        result = await ChatMessageRepo.fillUserInfo(msgRes.data!.messages!);
      } else {
        result = msgRes.data!.messages!.map((e) => ChatMessage(e)).toList();
      }
      if (enablePin) {
        result = _fillPinForMessages(result);
      }
      return NIMResult(msgRes.code, result, msgRes.errorDetails);
    }
    return NIMResult(msgRes.code, null, msgRes.errorDetails);
  }

  /// 更新历史分页锚点；若新 anchor 与上次一致，表示没有更多历史消息。
  bool _updateHistoryPagingAnchor(NIMMessage? newAnchor) {
    if (newAnchor == null) {
      return false;
    }
    final previous = _historyPagingAnchor;
    if (previous != null && _isSameMessageIdentity(previous, newAnchor)) {
      return false;
    }
    _historyPagingAnchor = newAnchor;
    return true;
  }

  List<ChatMessage> _fillPinForMessages(List<ChatMessage> list) {
    final pinRes = NIMChatCache.instance.pinnedMessages;
    if (pinRes.isEmpty) {
      return list;
    }
    for (final msg in list) {
      NIMMessagePin? matched;
      for (final pin in pinRes) {
        if (_isSameMessage(msg.nimMessage, pin)) {
          matched = pin;
          break;
        }
      }
      msg.pinOption = matched;
    }
    return list;
  }

  _fetchMoreMessage({
    NIMMessage? anchor,
    int? limit,
    NIMQueryDirection direction = NIMQueryDirection.desc,
    bool init = false,
    bool queryLocal = false,
    bool useSavedAnchor = false,
  }) {
    final resolvedAnchor = useSavedAnchor && _historyPagingAnchor != null
        ? _historyPagingAnchor
        : anchor;
    _info(
        '拉取消息开始 anchorTime:${resolvedAnchor?.createTime} 方向:$direction 首次:$init 锚点消息: ${resolvedAnchor?.messageServerId}');

    isLoading = true;
    NIMMessageListOption option = NIMMessageListOption(
      conversationId: conversationId,
      limit: limit ?? messageLimit,
      strictMode: init,
      direction: direction,
      anchorMessage: resolvedAnchor,
      onlyQueryLocal: init,
    );
    getMessageListEx(option,
            enablePin: IMKitClient.enablePin, addUserInfo: true)
        .then((value) {
      if (value.isSuccess && value.data != null) {
        _info('拉取消息成功 数量:${value.data?.length} 首次:$init');
        if (init &&
            value.data?.isNotEmpty != true &&
            AIUserManager.instance.isAIUser(_sessionId)) {
          //如果拉取不到消息，并且是数字人，则插入消息
          final welcomeText =
              AIUserManager.instance.getWelcomeText(_sessionId!);
          if (welcomeText?.isNotEmpty == true) {
            ChatMessageRepo.insertLocalTextMessage(conversationId, welcomeText!,
                senderId: _sessionId);
          }
          isLoading = false;
        } else {
          final chained = _onListFetchSuccess(
            value.data!,
            direction,
            fromInit: init,
            anchor: anchor,
            limit: limit,
          );
          if (chained) {
            return;
          }
        }

        // }
      } else {
        if (init) {
          _fetchMoreMessage(
              anchor: anchor, limit: limit, direction: direction, init: false);
        } else {
          _info(
              '拉取消息失败 code:${value.code} error:${value.errorDetails} 首次:$init');
          _onListFetchFailed(
              value.code,
              ErrorCode.message(
                value.code,
                locale: CommonUIDefaultLanguage.commonDefaultLanguage,
              ));
        }
      }
    });
  }

  ///会话对象是否是数字人
  bool isAIUser() {
    if (conversationType != NIMConversationType.p2p) {
      return false;
    }
    return AIUserManager.instance.isAIUser(_sessionId);
  }

  /// 返回 true 表示已链式发起下一次拉取，调用方无需重置 isLoading。
  bool _onListFetchSuccess(
    List<ChatMessage> rawList,
    NIMQueryDirection direction, {
    bool fromInit = false,
    NIMMessage? anchor,
    int? limit,
  }) {
    final rawCount = rawList.length;
    final filtered = _successMessageFilter(rawList) ?? <ChatMessage>[];
    final filteredCount = filtered.length;

    if (direction == NIMQueryDirection.desc) {
      hasMoreForwardMessages = _historyPagingHasMore ?? false;
      _info(
          '历史消息拉取成功 原始:$rawCount 过滤后:$filteredCount 还有更多:$hasMoreForwardMessages');
      if (filtered.isNotEmpty) {
        _insertMessages(filtered, toEnd: true);
      }
    } else {
      hasMoreNewerMessages = rawCount > 0;
      _info(
          '新消息拉取成功 原始:$rawCount 过滤后:$filteredCount 还有更新:$hasMoreNewerMessages');
      if (filtered.isNotEmpty) {
        _insertMessages(filtered, toEnd: false);
        notifyListeners();
      }
    }

    if (rawCount > 0 && filteredCount == 0) {
      _info('本页消息全部被过滤，继续拉取下一页');
      isLoading = true;
      _fetchMoreMessage(
        anchor: _anchorFromBatch(rawList, direction),
        limit: limit,
        direction: direction,
      );
      return true;
    }

    final pageLimit = limit ?? messageLimit;
    if (fromInit && rawCount < pageLimit) {
      _info('首屏消息不足$pageLimit条($rawCount)，补拉云端');
      isLoading = true;
      _fetchMoreMessage(
        anchor: null,
        limit: limit,
        direction: direction,
        init: false,
      );
      return true;
    }

    isLoading = false;
    return false;
  }

  NIMMessage? _anchorFromBatch(
      List<ChatMessage> batch, NIMQueryDirection direction) {
    if (batch.isEmpty) {
      return null;
    }
    ChatMessage target = batch.first;
    for (final message in batch.skip(1)) {
      final targetTime = target.nimMessage.createTime ?? 0;
      final messageTime = message.nimMessage.createTime ?? 0;
      if (direction == NIMQueryDirection.desc) {
        if (messageTime < targetTime) {
          target = message;
        }
      } else if (messageTime > targetTime) {
        target = message;
      }
    }
    return target.nimMessage;
  }

  //请求列表成功后过滤掉不需要添加的消息
  List<ChatMessage>? _successMessageFilter(List<ChatMessage>? list) {
    return list
        ?.where((element) =>
            !_isFilterMessage(element.nimMessage) &&
            !_updateNimMessage(element.nimMessage))
        .toList();
  }

  _onListFetchFailed(int code, String? errorMsg) {
    isLoading = false;
    _logI('onListFetchFailed code:$code, msg:$errorMsg');
  }

  void _updateTeamReceipt(NIMTeamMessageReadReceipt messageReceipt) {
    for (var message in _messageList) {
      if (message.nimMessage.messageClientId ==
          messageReceipt.messageClientId) {
        message.unAckCount = messageReceipt.unreadCount;
        message.ackCount = messageReceipt.readCount;
        _updateMessage(message);
      }
    }
  }

  void _updateP2PReceipt(List<NIMP2PMessageReadReceipt> receipts) {
    for (var element in receipts) {
      if (receiptTime < element.timestamp!) {
        receiptTime = element.timestamp!;
      }
    }
  }

  void _updateMessage(ChatMessage message) {
    int pos = _messageList.indexOf(message);
    _logI('update message find $pos');
    if (pos >= 0) {
      _logI('update message at $pos');
      _messageList[pos] = message;
      notifyListeners();
    }
  }

  ///是否是被选中的消息
  bool isSelectedMessage(NIMMessage message) {
    return _selectedMessages.firstWhereOrNull(
            (element) => element.messageClientId == message.messageClientId) !=
        null;
  }

  ///添加选中的消息
  void addSelectedMessage(NIMMessage message) {
    if (isSelectedMessage(message)) {
      return;
    }
    _selectedMessages.add(message);
    notifyListeners();
  }

  ///移除选中的消息
  void removeSelectedMessage(NIMMessage message) {
    _selectedMessages.removeWhere(
        (element) => element.messageClientId == message.messageClientId);
    notifyListeners();
  }

  ///移除选中的消息
  void removeSelectedMessages(List<NIMMessage> messages) {
    for (var msg in messages) {
      _selectedMessages.removeWhere(
          (element) => element.messageClientId == msg.messageClientId);
    }
    notifyListeners();
  }

  void _updateMessagePin(NIMMessagePin messagePin, {bool delete = false}) {
    for (int i = 0; i < _messageList.length; i++) {
      if (_isSameMessage(_messageList[i].nimMessage, messagePin)) {
        _messageList[i].pinOption = delete ? null : messagePin;
        notifyListeners();
        break;
      }
    }
  }

  Future<bool> sendTextMessage(String text,
      {NIMMessage? replyMsg,
      List<String>? pushList,
      AitContactsModel? aitContactsModel,
      String? title}) async {
    if (_editingMessage != null) {
      return await _modifyEditingTextMessage(
        text,
        title: title,
        aitContactsModel: aitContactsModel,
      );
    }
    final body = text.trim();
    final trimmedTitle = title?.trim();

    if (_containsSensitiveMessageContent(body, title: trimmedTitle)) {
      ChatToast.toast(S.of().chatSensitiveContentForbidden);
      return false;
    }
    var aitMap;

    if (aitContactsModel?.aitBlocks.isNotEmpty == true) {
      aitMap = aitContactsModel?.toMap();
      print("ddd2==${aitMap}");
    }
    aitMap ??= {};
    String effectiveContent = text;

    var customData = ChatMessageHelper.getMultiLineMessageMap(
        title: trimmedTitle, content: effectiveContent);

    var customJson = customData == null ? '' : jsonEncode(customData);
    NIMMessagePushConfig? pushConfig;

    var msgBuildResult = (trimmedTitle?.isNotEmpty == true)
        ? (await MessageCreator.createCustomMessage("", customJson))
        : (await MessageCreator.createTextMessage(
            Encrypt.shared.encrypt(effectiveContent)));
    if (msgBuildResult.isSuccess && msgBuildResult.data != null) {
      if (conversationType == NIMConversationType.team && pushList != null) {
        pushConfig = NIMMessagePushConfig(
          pushContent: trimmedTitle ?? effectiveContent,
          forcePush: true,
          forcePushContent: trimmedTitle ?? effectiveContent,
          forcePushAccountIds: pushList,
        );
      } else {
        //兼容单聊@ 数字人的case，此处forcePush 不生效，只用于获取数字人agent
        pushConfig = NIMMessagePushConfig(
          pushContent: trimmedTitle ?? effectiveContent,
          forcePushAccountIds: pushList,
        );
      }
      if (aitMap != null) {
        msgBuildResult.data!.serverExtension = jsonEncode({
          ChatMessage.keyAitMsg: aitMap,
        });
      }
      sendMessage(
        msgBuildResult.data!,
        replyMsg: replyMsg,
        pushConfig: pushConfig,
      );
      return true;
    }
    return false;
  }

  Future<bool> _modifyEditingTextMessage(
    String text, {
    String? title,
    AitContactsModel? aitContactsModel,
  }) async {
    try {
      final editingMessage = _editingMessage;
      if (editingMessage == null) {
        _logI('modifyEditingTextMessage ignored: editingMessage is null');
        LogUtils.instance.i('ConversationKit',
            'ChatViewModel: editFlow modify ignored editingMessage=null');
        return false;
      }
      final nimMessage = editingMessage.nimMessage;
      final trimmedTitle = title?.trim();
      final body = text.trim();
      if (trimmedTitle?.isEmpty != false && body.isEmpty) {
        return false;
      }
      if (_containsSensitiveMessageContent(body, title: trimmedTitle)) {
        ChatToast.toast(S.of().chatSensitiveContentForbidden);
        return false;
      }

      final params = NIMModifyMessageParams();
      if (nimMessage.messageType == NIMMessageType.text) {
        params.text = Encrypt.shared.encrypt(body);
      } else {
        final customData = ChatMessageHelper.getMultiLineMessageMap(
          title: trimmedTitle,
          content: body,
        );
        if (customData != null) {
          params.attachment = NIMMessageAttachment(raw: jsonEncode(customData));
        }
      }

      _logI(
          'modifyEditingTextMessage mergeExtension start cid=${nimMessage.conversationId}');
      Map<String, dynamic>? mergedExtension;
      try {
        mergedExtension = await _mergeServerExtension(
          nimMessage.serverExtension,
          extraFields: {
            ChatMessage.keyAitMsg: aitContactsModel?.toMap(),
            'originalText': Encrypt.shared.decrypt(nimMessage.text ?? ''),
            'mt': DateTime.now().millisecondsSinceEpoch,
            'ma': getIt<IMLoginService>().userInfo?.accountId,
          },
        ).timeout(
          const Duration(seconds: 2),
          onTimeout: () {
            return null;
          },
        );
      } catch (e, s) {
        LogUtils.instance.e(
            logTag, 'modifyEditingTextMessage mergeExtension exception', e, s);
      }
      if (mergedExtension != null) {
        params.serverExtension = jsonEncode(mergedExtension);
      }

      final result = await NimCore.instance.messageService
          .modifyMessage(nimMessage, params);
      if (result.isSuccess && result.data?.message != null) {
        final updated = result.data!.message!;
        final index = _messageList.indexWhere((element) =>
            element.nimMessage.messageClientId == nimMessage.messageClientId);
        if (index >= 0) {
          _messageList[index].nimMessage = updated;
        }
        unawaited(_refreshConversationAfterMessageModified(updated));
        _editingMessage = null;
        _editInputPayload = null;
        notifyListeners();
        return true;
      } else {
        ChatToast.toast(ErrorCode.message(
          result.code,
          locale: CommonUIDefaultLanguage.commonDefaultLanguage,
        ));
        return false;
      }
    } catch (e, s) {
      LogUtils.instance.e(logTag, 'modifyEditingTextMessage exception', e, s);
    }
    return false;
  }

  Future<void> _refreshConversationAfterMessageModified(
      NIMMessage message) async {
    final vm = Global.conversationViewModel;
    if (vm == null) {
      return;
    }
    await vm.syncModifiedMessageToConversation(message, notify: true);

    // 会话快照可能存在短暂延迟，补两次重试，避免最后一条消息预览停留旧值。
    for (final delay in const [
      Duration(milliseconds: 500),
      Duration(milliseconds: 1500),
    ]) {
      Future.delayed(delay, () async {
        final retryVm = Global.conversationViewModel;
        if (retryVm == null) {
          return;
        }
        await retryVm.syncModifiedMessageToConversation(message, notify: false);
      });
    }
  }

  void sendAudioMessage(String filePath, String? name, int duration,
      {NIMMessage? replyMsg}) {
    MessageCreator.createAudioMessage(filePath, name, null, duration)
        .then((value) {
      if (value.isSuccess) {
        sendMessage(value.data!, replyMsg: replyMsg);
      }
    });
  }

  Future<void> _sendTextMessageWithAck(String conversationId, String text,
      {NIMMessageAIConfigParams? aiConfigParams}) async {
    final msgBuildResult = await MessageCreator.createTextMessage(text);
    if (!msgBuildResult.isSuccess || msgBuildResult.data == null) {
      return;
    }

    await _applyDeviceServerExtension(msgBuildResult.data!);

    final readEnable = await ConfigRepo.getShowReadStatus();
    final params = NIMSendMessageParams(
      messageConfig: NIMMessageConfig(readReceiptEnabled: readEnable),
    );
    params.aiConfig = aiConfigParams;

    final result = await ChatMessageRepo.sendMessage(
      message: msgBuildResult.data!,
      conversationId: conversationId,
      params: params,
    );
    if (!result.isSuccess) {
      if (result.code == ChatMessageRepo.errorInBlackList) {
        ChatMessageRepo.saveTipsMessage(
            conversationId, S.of().chatMessageSendFailedByBlackList);
      }
      if (result.code == 104404) {
        ChatMessageRepo.saveTipsMessage(
            conversationId, S.of().notFriendLocalTips);
      }
    }
  }

  Future<void> sendImageMessage(
    String filePath,
    String? name,
    int width,
    int height, {
    NIMMessage? replyMsg,
    String? imageType,
    String? caption,
  }) async {
    final trimmedCaption = caption?.trim() ?? '';
    if (trimmedCaption.isNotEmpty &&
        _containsSensitiveMessageContent(trimmedCaption)) {
      ChatToast.toast(S.of().chatSensitiveContentForbidden);
      return;
    }
    final trimmedPath = filePath.trim();
    if (trimmedPath.isEmpty) {
      unawaited(_showImageSendFailureDialog(
        type: ImageSendFailureDialogType.send,
        reason: 'source_file_missing_or_empty',
        sourcePath: trimmedPath,
      ));
      return;
    }

    final imageFile = File(trimmedPath);
    if (!imageFile.existsSync()) {
      unawaited(_showImageSendFailureDialog(
        type: ImageSendFailureDialogType.send,
        reason: 'source_file_missing_or_empty',
        sourcePath: trimmedPath,
      ));
      return;
    }

    String? placeholderClientId;
    try {
      placeholderClientId = _insertOutgoingImagePlaceholder(
        path: trimmedPath,
        name: name,
        width: width,
        height: height,
        imageType: imageType,
        replyMsg: replyMsg,
        caption: trimmedCaption,
      );
      // 先让占位气泡和转圈画完一帧，再开始压缩。
      await Future<void>.delayed(Duration.zero);

      final prepared = await ImageSendPrepare.prepare(
        trimmedPath,
        displayName: name,
      );
      if (prepared == null) {
        _markOutgoingImagePlaceholderFailed(placeholderClientId);
        unawaited(ImageSendFailureLogger.record(
          stage: 'sendImageMessage',
          reason: 'source_file_missing_or_empty',
          sourcePath: trimmedPath,
          conversationId: conversationId,
        ));
        unawaited(_showImageSendFailureDialog(
          type: ImageSendFailureDialogType.send,
          reason: 'source_file_missing_or_empty',
          sourcePath: trimmedPath,
        ));
        return;
      }

      if (prepared.usedOriginal &&
          prepared.conversionError != null &&
          prepared.conversionError!.isNotEmpty) {
        unawaited(ImageSendFailureLogger.record(
          stage: 'imageCompress',
          reason: 'compress_webp_failed',
          sourcePath: trimmedPath,
          conversationId: conversationId,
          extra: {'detail': prepared.conversionError!},
        ));
        unawaited(_showImageSendFailureDialog(
          type: ImageSendFailureDialogType.convert,
          reason: 'compress_webp_failed',
          errorDetails: prepared.conversionError,
          sourcePath: trimmedPath,
          extra: {
            'usedOriginal': '${prepared.usedOriginal}',
            'outputPath': prepared.path,
            'fileName': prepared.fileName,
          },
        ));
      }

      final pathToSend = prepared.path;
      final nameToSend = name?.isNotEmpty == true ? name : prepared.fileName;
      final typeToSend = prepared.imageType;
      final widthToSend = prepared.width > 0 ? prepared.width : width;
      final heightToSend = prepared.height > 0 ? prepared.height : height;

      await Future<void>.delayed(Duration.zero);
      final value = await MessageCreator.createImageMessage(
              pathToSend, nameToSend, null, widthToSend, heightToSend)
          .timeout(const Duration(seconds: 20));
      if (!value.isSuccess || value.data == null) {
        _markOutgoingImagePlaceholderFailed(placeholderClientId);
        unawaited(ImageSendFailureLogger.record(
          stage: 'createImageMessage',
          reason: 'create_image_message_failed',
          errorCode: value.code,
          errorDetails: value.errorDetails,
          sourcePath: pathToSend,
          conversationId: conversationId,
          extra: {
            'usedOriginal': '${prepared.usedOriginal}',
            'width': '$widthToSend',
            'height': '$heightToSend',
            'imageType': typeToSend,
          },
        ));
        unawaited(_showImageSendFailureDialog(
          type: ImageSendFailureDialogType.send,
          reason: 'create_image_message_failed',
          errorCode: value.code,
          errorDetails: value.errorDetails,
          sourcePath: pathToSend,
          extra: {
            'usedOriginal': '${prepared.usedOriginal}',
            'width': '$widthToSend',
            'height': '$heightToSend',
            'imageType': typeToSend,
          },
        ));
        return;
      }
      value.data!.serverExtension =
          jsonEncode({ChatMessage.keyImageType: typeToSend});
      value.data!.text = _outgoingImageText(trimmedCaption);
      _writeOriginalImagePath(value.data!, trimmedPath);
      final realClientId = value.data!.messageClientId;
      if (placeholderClientId != null &&
          placeholderClientId.isNotEmpty &&
          realClientId != null &&
          realClientId.isNotEmpty) {
        _outgoingImagePlaceholderByRealId[realClientId] = placeholderClientId;
      }
      sendMessage(value.data!, replyMsg: replyMsg);
    } catch (e, s) {
      _markOutgoingImagePlaceholderFailed(placeholderClientId);
      unawaited(ImageSendFailureLogger.record(
        stage: 'sendImageMessage',
        reason: 'send_image_exception',
        sourcePath: trimmedPath,
        conversationId: conversationId,
        error: e,
        stackTrace: s,
      ));
      unawaited(_showImageSendFailureDialog(
        type: ImageSendFailureDialogType.send,
        reason: 'send_image_exception',
        sourcePath: trimmedPath,
        error: e,
        stackTrace: s,
      ));
    }
  }

  Map<String, dynamic> _readLocalExtension(NIMMessage message) {
    final raw = message.localExtension;
    if (raw == null || raw.isEmpty) {
      return <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return <String, dynamic>{};
  }

  void _writeOriginalImagePath(NIMMessage message, String originalPath) {
    final trimmed = originalPath.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final merged = _readLocalExtension(message);
    merged[_originalImagePathKey] = trimmed;
    message.localExtension = jsonEncode(merged);
  }

  String? _readOriginalImagePath(NIMMessage message) {
    final value = _readLocalExtension(message)[_originalImagePathKey];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }

  String? _resolveExistingImagePath(NIMMessage message) {
    final attachment = message.attachment;
    if (attachment is NIMMessageImageAttachment) {
      final path = attachment.path?.trim() ?? '';
      if (path.isNotEmpty && File(path).existsSync()) {
        return path;
      }
    }
    final original = _readOriginalImagePath(message);
    if (original != null && File(original).existsSync()) {
      return original;
    }
    return null;
  }

  bool _isLocalOutgoingImagePlaceholder(NIMMessage message) {
    final clientId = message.messageClientId ?? '';
    return clientId.startsWith(_localOutgoingImagePrefix);
  }

  String _outgoingImageText(String? caption) {
    final trimmed = caption?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
    return S.of().chatMessageBriefImage;
  }

  /// SDK 未填写说明时会把附件 JSON 留在 text 上，这里改回「[图片]」。
  void _restoreDefaultImageText(NIMMessage message, {String? fallback}) {
    if (message.messageType != NIMMessageType.image) {
      return;
    }
    final text = message.text?.trim() ?? '';
    final raw = message.attachment?.raw?.trim() ?? '';
    final isAttachmentBody = text.isNotEmpty && raw.isNotEmpty && text == raw;
    if (!isAttachmentBody && text.isNotEmpty) {
      return;
    }
    final fallbackText = fallback?.trim() ?? '';
    if (fallbackText.isNotEmpty &&
        !isDefaultImageCaptionText(
          fallbackText,
          attachment: message.attachment,
        )) {
      message.text = fallbackText;
      return;
    }
    message.text = S.of().chatMessageBriefImage;
  }

  /// 压缩完成前先用原图占位上屏，避免等 WebP 转换才出气泡。
  /// 只构造本地气泡，不调用 SDK createImageMessage，避免 native 文件句柄/上传队列被占位消息污染。
  String? _insertOutgoingImagePlaceholder({
    required String path,
    required String? name,
    required int width,
    required int height,
    String? imageType,
    NIMMessage? replyMsg,
    String? caption,
  }) {
    try {
      final attachment = NIMMessageImageAttachment(
        width: width > 0 ? width : null,
        height: height > 0 ? height : null,
      );
      attachment.path = path;
      attachment.name = name;
      if (imageType != null && imageType.isNotEmpty) {
        attachment.ext = imageType;
      }
      final message = NIMMessage(
        isSelf: true,
        sendingState: NIMMessageSendingState.sending,
        messageType: NIMMessageType.image,
        attachment: attachment,
      );
      message.messageClientId =
          '$_localOutgoingImagePrefix${const Uuid().v4()}';
      message.conversationId = conversationId;
      message.conversationType = conversationType;
      message.senderId = IMKitClient.account();
      message.createTime = DateTime.now().millisecondsSinceEpoch;
      if (imageType != null && imageType.isNotEmpty) {
        message.serverExtension =
            jsonEncode({ChatMessage.keyImageType: imageType});
      }
      message.text = _outgoingImageText(caption);
      _writeOriginalImagePath(message, path);
      _insertMessages([ChatMessage(message, replyMsg: replyMsg)], toEnd: false);
      _scrollToEnd?.call();
      return message.messageClientId;
    } catch (e, s) {
      debugPrint('insert outgoing image placeholder failed: $e\n$s');
      return null;
    }
  }

  bool _bindOutgoingImagePlaceholderStatus(NIMMessage realMessage) {
    final realClientId = realMessage.messageClientId;
    if (realClientId == null || realClientId.isEmpty) {
      return false;
    }
    final placeholderClientId = _outgoingImagePlaceholderByRealId[realClientId];
    if (placeholderClientId == null) {
      return false;
    }
    final done = realMessage.sendingState == NIMMessageSendingState.succeeded ||
        realMessage.sendingState == NIMMessageSendingState.failed;
    if (done) {
      _outgoingImagePlaceholderByRealId.remove(realClientId);
      _replaceOutgoingImagePlaceholder(placeholderClientId, realMessage);
      return true;
    }
    final pos = _messageList.indexWhere(
        (element) => element.nimMessage.messageClientId == placeholderClientId);
    if (pos < 0) {
      return false;
    }
    final placeholder = _messageList[pos].nimMessage;
    placeholder.sendingState = realMessage.sendingState;
    placeholder.attachmentUploadState = realMessage.attachmentUploadState;
    notifyListeners();
    return true;
  }

  void _replaceOutgoingImagePlaceholder(
      String? placeholderClientId, NIMMessage realMessage) {
    if (placeholderClientId == null || placeholderClientId.isEmpty) {
      return;
    }
    final pos = _messageList.indexWhere(
        (element) => element.nimMessage.messageClientId == placeholderClientId);
    if (pos < 0) {
      return;
    }
    final placeholder = _messageList[pos];
    realMessage.isSelf = true;
    realMessage.sendingState ??= NIMMessageSendingState.sending;
    realMessage.conversationId ??=
        placeholder.nimMessage.conversationId ?? conversationId;
    realMessage.conversationType ??=
        placeholder.nimMessage.conversationType ?? conversationType;
    realMessage.senderId ??=
        placeholder.nimMessage.senderId ?? IMKitClient.account();
    realMessage.createTime ??= placeholder.nimMessage.createTime;
    final originalPath = _readOriginalImagePath(placeholder.nimMessage);
    if (originalPath != null) {
      _writeOriginalImagePath(realMessage, originalPath);
    }
    final placeholderCaption = imageMessageCaption(placeholder.nimMessage);
    if (placeholderCaption != null &&
        imageMessageCaption(realMessage) == null) {
      realMessage.text = placeholder.nimMessage.text;
    } else {
      _restoreDefaultImageText(realMessage, fallback: placeholder.nimMessage.text);
    }
    _messageList[pos] =
        ChatMessage(realMessage, replyMsg: placeholder.replyMsg);
    notifyListeners();
  }

  void _markOutgoingImagePlaceholderFailed(String? placeholderClientId) {
    if (placeholderClientId == null || placeholderClientId.isEmpty) {
      return;
    }
    final pos = _messageList.indexWhere(
        (element) => element.nimMessage.messageClientId == placeholderClientId);
    if (pos < 0) {
      return;
    }
    _messageList[pos].nimMessage.sendingState = NIMMessageSendingState.failed;
    notifyListeners();
  }

  /// 失败消息重发：图片在本地路径仍存在时重新走发送前处理。
  Future<void> resendFailedMessage(ChatMessage chatMessage) async {
    final nim = chatMessage.nimMessage;
    if (nim.messageType == NIMMessageType.image) {
      final attachment = nim.attachment;
      if (attachment is NIMMessageImageAttachment) {
        final path = _resolveExistingImagePath(nim) ?? '';
        if (path.isEmpty) {
          unawaited(ImageSendFailureLogger.record(
            stage: 'resendFailedMessage',
            reason: 'resend_attachment_path_missing',
            sourcePath: attachment.path,
            conversationId: conversationId,
            messageClientId: nim.messageClientId,
            message: nim,
          ));
          unawaited(_showImageSendFailureDialog(
            type: ImageSendFailureDialogType.send,
            reason: 'resend_attachment_path_missing',
            sourcePath: attachment.path,
            message: nim,
          ));
          return;
        }
        final preferredIndex = _findMessageIndex(nim);
        if (!_isLocalOutgoingImagePlaceholder(nim)) {
          try {
            await ChatMessageRepo.deleteLocalMessage(nim)
                .timeout(const Duration(seconds: 5));
          } catch (e, s) {
            debugPrint('deleteLocalMessage before image resend failed: $e\n$s');
          }
        }
        await _onMessageDeleted(chatMessage, preferredIndex: preferredIndex);
        await sendImageMessage(
          path,
          attachment.name,
          attachment.width ?? 0,
          attachment.height ?? 0,
          replyMsg: chatMessage.replyMsg,
          caption: imageMessageCaption(nim),
        );
        return;
      }
    }
    sendMessage(nim, replyMsg: chatMessage.replyMsg);
  }

  void _maybeLogImageSendFailureFromStatus(NIMMessage msg) {
    if (msg.messageType != NIMMessageType.image) {
      return;
    }
    if (msg.sendingState != NIMMessageSendingState.failed) {
      return;
    }
    final clientId = msg.messageClientId;
    if (clientId == null || clientId.isEmpty) {
      return;
    }
    if (_loggedImageSendFailureClientIds.contains(clientId)) {
      return;
    }
    _loggedImageSendFailureClientIds.add(clientId);
    unawaited(ImageSendFailureLogger.record(
      stage: 'onSendMessage',
      reason: 'message_sending_state_failed',
      conversationId: conversationId,
      messageClientId: clientId,
      message: msg,
    ));
    unawaited(_showImageSendFailureDialog(
      type: ImageSendFailureDialogType.send,
      reason: 'message_sending_state_failed',
      message: msg,
    ));
  }

  Future<void> _showImageSendFailureDialog({
    required ImageSendFailureDialogType type,
    int? errorCode,
    String? errorDetails,
    String? reason,
    String? sourcePath,
    NIMMessage? message,
    Object? error,
    StackTrace? stackTrace,
    Map<String, String>? extra,
  }) async {
    final body = ImageSendFailureMessage.title(type);
    final detail = ImageSendFailureMessage.copyText(
      type: type,
      errorCode: errorCode,
      errorDetails: errorDetails,
      reason: reason,
      sourcePath: sourcePath,
      message: message,
      error: error,
      stackTrace: stackTrace,
      extra: extra,
    );
    await ImageSendFailureDialog.show(message: body, copyText: detail);
  }

  void sendStickerMessage(String path, String name) async {
    final attachmentMap = StickerAttachment.buildAttachment(path, name);
    final attachmentJson = jsonEncode(attachmentMap);

    final msgBuildResult = await MessageCreator.createCustomMessage(
        kCustomMessageStickerKey, attachmentJson);
    if (msgBuildResult.isSuccess && msgBuildResult.data != null) {
      sendMessage(msgBuildResult.data!);
    }
  }

  /// 红包被领取后，插入 tips：领取人 / 发包人看到不同文案
  Future<void> sendRedPacketClaimTip({
    required String packetSenderId,
    required String packetSenderName,
  }) async {
    final claimerId = IMKitClient.account();
    if (claimerId == null || claimerId.isEmpty || packetSenderId.isEmpty) {
      return;
    }

    var claimerName = await ChatMessageHelper.resolveMemberDisplayName(
      accountId: claimerId,
      teamId: conversationType == NIMConversationType.team ||
              conversationType == NIMConversationType.superTeam
          ? await sessionId
          : null,
    );
    if (claimerName.isEmpty) {
      claimerName = claimerId;
    }
    final senderName =
        packetSenderName.isNotEmpty ? packetSenderName : packetSenderId;

    final attachment = RedPacketClaimTipData.buildAttachment(
      claimerId: claimerId,
      claimerName: claimerName,
      packetSenderId: packetSenderId,
      packetSenderName: senderName,
    );
    final msgBuildResult = await MessageCreator.createCustomMessage(
      '',
      jsonEncode(attachment),
    );
    if (!msgBuildResult.isSuccess || msgBuildResult.data == null) {
      return;
    }

    final message = msgBuildResult.data!;
    message.messageConfig = NIMMessageConfig(
      unreadEnabled: false,
      historyEnabled: true,
    );
    message.pushConfig = NIMMessagePushConfig(pushEnabled: false);

    sendMessage(
      message,
      pushConfig: NIMMessagePushConfig(pushEnabled: false),
    );
  }

  //发送位置消息，不能用位置消息回复其他消息
  void sendLocationMessage(LocationInfo location) {
    MessageCreator.createLocationMessage(
            location.latitude, location.longitude, location.address ?? '')
        .then((ret) {
      if (ret.isSuccess && ret.data != null) {
        ret.data!.text = location.name;
        sendMessage(ret.data!);
      }
    });
  }

  void sendVideoMessage(
      String videoPath, String? name, int duration, int width, int height,
      {NIMMessage? replyMsg}) {
    MessageCreator.createVideoMessage(
            videoPath, name, null, duration, width, height)
        .then((value) {
      if (value.isSuccess) {
        sendMessage(value.data!, replyMsg: replyMsg);
      }
    });
  }

  void sendFileMessage(String filePath, String name, {NIMMessage? replyMsg}) {
    MessageCreator.createFileMessage(filePath, name, null)
        .then((value) => sendMessage(value.data!, replyMsg: replyMsg));
  }

  void resendMessage(ChatMessage message, {NIMMessage? replyMsg}) {
    unawaited(resendFailedMessage(message));
  }

  ///发送消息最终实现
  ///[message] 消息
  ///[replyMsg] 回复消息
  /// [pushConfig] 推送配置
  /// [aiAgent] 消息发送的AI代理
  void sendMessage(
    NIMMessage message, {
    NIMMessage? replyMsg,
    NIMMessagePushConfig? pushConfig,
    NIMMessageTargetConfig? targetConfig,
  }) async {
    final sw = Stopwatch()..start();
    final traceId = const Uuid().v4();
    final context =
        'trace=$traceId 会话=$conversationId clientId=${message.messageClientId} 类型=${message.messageType}';
    final sendInvokeStack = StackTrace.current;
    var stage = '初始化发送参数';
    var finished = false;
    var stageStartMs = 0;
    var stageTimeoutLogged = false;
    Timer? stageTimeoutTimer;
    final stageEnterStacks = <String, StackTrace>{};

    void scheduleStageTimeoutProbe() {
      stageTimeoutTimer?.cancel();
      stageTimeoutTimer = Timer(const Duration(seconds: 2), () {
        if (finished) return;
        stageTimeoutLogged = true;
        final stack = stageEnterStacks[stage] ?? sendInvokeStack;
        LogUtils.instance.e(
          logTag,
          '阶段[$stage] 执行超过2秒，当前总耗时${sw.elapsedMilliseconds}ms，开始打印堆栈定位卡点',
          null,
          stack,
        );
      });
    }

    void finishTrack() {
      finished = true;
      stageTimeoutTimer?.cancel();
      final currentStageCost = sw.elapsedMilliseconds - stageStartMs;
      if (currentStageCost >= 2000 && !stageTimeoutLogged) {
        final stack = stageEnterStacks[stage] ?? sendInvokeStack;
        LogUtils.instance.e(
          logTag,
          '阶段[$stage] 结束时耗时${currentStageCost}ms（超过2秒），补充堆栈信息',
          null,
          stack,
        );
      }
    }

    void logStage(String text, {bool warning = false}) {
      final msg = '发送消息链路[$stage] $text，耗时${sw.elapsedMilliseconds}ms，$context';
      if (warning) {
        LogUtils.instance.w(logTag, msg);
      } else {
        LogUtils.instance.i(logTag, msg);
      }
    }

    void logStep(String step) {
      LogUtils.instance.i(
        logTag,
        '发送消息步骤[$step]，耗时${sw.elapsedMilliseconds}ms，$context',
      );
    }

    void enterStage(String newStage, {String? beginLog}) {
      if (stageStartMs > 0) {
        final previousStageCost = sw.elapsedMilliseconds - stageStartMs;
        if (previousStageCost >= 2000 && !stageTimeoutLogged) {
          final stack = stageEnterStacks[stage] ?? sendInvokeStack;
          LogUtils.instance.e(
            logTag,
            '阶段[$stage] 耗时${previousStageCost}ms（超过2秒），阶段切换时补充堆栈信息',
            null,
            stack,
          );
        }
      }
      stage = newStage;
      stageEnterStacks[stage] = StackTrace.current;
      stageStartMs = sw.elapsedMilliseconds;
      stageTimeoutLogged = false;
      scheduleStageTimeoutProbe();
      if (beginLog != null) {
        logStage(beginLog);
      }
    }

    void startSlowProbe() {
      const thresholds = <int>[500, 1500, 3000];
      for (final ms in thresholds) {
        Future.delayed(Duration(milliseconds: ms), () {
          if (finished) return;
          if (sw.elapsedMilliseconds >= ms) {
            LogUtils.instance.w(
              logTag,
              '发送消息耗时告警：已执行${sw.elapsedMilliseconds}ms，当前阶段[$stage]，可能出现主线程/事件循环卡顿',
            );
          }
        });
      }
    }

    LogUtils.instance.i(
      logTag,
      '发送消息开始：$context，是否回复=${replyMsg != null}',
    );
    logStep('S01-发送入口已进入');
    startSlowProbe();
    logStep('S02-慢探针已启动');
    stageStartMs = sw.elapsedMilliseconds;
    scheduleStageTimeoutProbe();
    logStep('S03-阶段超时探针已启动');

    logStep('S04-准备构建pushConfig');
    var pc = pushConfig ?? NIMMessagePushConfig();
    logStep('S05-pushConfig对象已就绪');
    if (Platform.isWindows || Platform.isMacOS) {
      logStep('S06-读取Global.pushContentByLocale前');
      pc.pushContent = Global.pushContentByLocale();
      logStep('S07-读取Global.pushContentByLocale后');
    } else if (Platform.isAndroid || Platform.isIOS) {
      logStep('S08-读取Global.pushContent前');
      pc.pushContent = Global.pushContent;
      logStep('S09-读取Global.pushContent后');
    }

    logStep('S10-pushContent已设置');

    logStep('S11-开始计算basePushEnabled');
    bool basePushEnabled = false;
    switch (message.messageType) {
      case NIMMessageType.audio:
      case NIMMessageType.image:
      case NIMMessageType.video:
      case NIMMessageType.text:
      case NIMMessageType.custom:
        basePushEnabled = true;
        break;
      default:
        basePushEnabled = false;
        break;
    }
    logStep('S12-basePushEnabled计算完成:$basePushEnabled');

    logStep('S13-开始计算会话/权限/at目标');
    final isTeamConversation = conversationType == NIMConversationType.team;
    final isPrivilegedSender =
        _myTeamRole == NIMTeamMemberRole.memberRoleOwner ||
            _myTeamRole == NIMTeamMemberRole.memberRoleManager;
    final pushTargets = (pc.forcePushAccountIds?.isNotEmpty == true
            ? pc.forcePushAccountIds
            : message.pushConfig?.forcePushAccountIds) ??
        [];
    final hasMentions = pushTargets.isNotEmpty;
    logStep(
        'S14-会话态计算完成 isTeam=$isTeamConversation isPrivileged=$isPrivilegedSender hasMentions=$hasMentions');

    logStep('S15-开始写入最终push策略');
    if (isTeamConversation) {
      if (hasMentions) {
        pc.forcePush = true;
        pc.forcePushAccountIds = pushTargets;
        pc.forcePushContent ??= pc.pushContent;
        pc.pushEnabled = true;
      } else {
        pc.pushEnabled = isPrivilegedSender ? basePushEnabled : false;
        if (!(pc.pushEnabled ?? false)) {
          pc.forcePush = false;
          pc.forcePushAccountIds = null;
        }
      }
    } else {
      pc.pushEnabled = basePushEnabled;
    }
    logStep(
        'S16-push策略写入完成 pushEnabled=${pc.pushEnabled} forcePush=${pc.forcePush}');

    pushConfig = pc;
    logStep('S17-准备进入getSenderParams阶段');
    enterStage('构建发送参数', beginLog: '开始调用 getSenderParams');
    logStep('S18-已进入构建发送参数阶段，await前');
    final params = await ChatMessageHelper.getSenderParams(
        message, conversationId,
        pushConfig: pushConfig);
    logStep('S19-getSenderParams await返回');
    logStage('getSenderParams 完成');
    if (message.messageConfig != null) {
      params.messageConfig = message.messageConfig;
    }
    params.messageConfig?.readReceiptEnabled = true;
    //设置aiAgent
    // 根据forcePushAccountIds 设置
    NIMAIUser? aiAgent;
    if (pushConfig.forcePushAccountIds?.isNotEmpty == true ||
        message.pushConfig?.forcePushAccountIds?.isNotEmpty == true) {
      final pushList = pushConfig.forcePushAccountIds?.isNotEmpty == true
          ? pushConfig.forcePushAccountIds
          : message.pushConfig?.forcePushAccountIds;
      for (var accId in pushList!) {
        if (AIUserManager.instance.getAIUserById(accId!) != null) {
          aiAgent = AIUserManager.instance.getAIUserById(accId);
          break;
        }
      }
    }
    if (aiAgent == null && isAIUser()) {
      //如果是AI用户，设置aiAgent 为单聊对象
      aiAgent = AIUserManager.instance.getAIUserById(_sessionId!);
    }
    //处理重发的case，从消息的 Config 中获取
    if (aiAgent == null && message.aiConfig?.accountId?.isNotEmpty == true) {
      aiAgent =
          AIUserManager.instance.getAIUserById(message.aiConfig!.accountId!);
    }
    //根据回复消息设置上下文
    List<NIMAIModelCallMessage>? aiMessages;
    if (aiAgent != null && replyMsg != null) {
      final textMsg = ChatMessageHelper.getAIContentMsg(replyMsg);
      if (textMsg != null) {
        aiMessages = [
          NIMAIModelCallMessage(
              type: 0, msg: textMsg, role: NIMAIModelRoleType.user)
        ];
      }
    }
    NIMMessageAIConfigParams? aiConfigParams;
    if (aiAgent != null) {
      final aiStreamMode = await IMKitClient.enableAIStream;
      // AI 参数处理
      aiConfigParams = NIMMessageAIConfigParams(
          accountId: aiAgent.accountId, aiStream: aiStreamMode);
      if (ChatMessageHelper.getAIContentMsg(message)?.isNotEmpty == true) {
        NIMAIModelCallContent content = NIMAIModelCallContent(
            type: 0, msg: ChatMessageHelper.getAIContentMsg(message));
        aiConfigParams.content = content;
      }
    }
    //处理与数字人单聊的上下文
    if (aiConfigParams != null) {
      if (aiMessages?.isNotEmpty == true) {
        aiConfigParams.messages = aiMessages;
      } else if (isAIUser()) {
        enterStage('构建AI上下文', beginLog: '开始读取AI上下文消息');
        //如果没有AI上下文，则取最近的30条消息
        aiConfigParams.messages = getAIMessages();
        logStage('读取AI上下文消息完成');
      }
    }

    params.aiConfig = aiConfigParams;
    if (targetConfig != null) {
      params.targetConfig = targetConfig;
    }

    //处理重发case
    if (replyMsg == null &&
        message.sendingState == NIMMessageSendingState.failed &&
        message.threadReply?.messageClientId?.isNotEmpty == true) {
      replyMsg = (await NimCore.instance.messageService
              .getMessageListByRefers(messageRefers: [message.threadReply!]))
          .data
          ?.first;
    }

    //发送前的对外回调
    if (ChatKitClient.instance.messageAction != null) {
      enterStage('发送前回调', beginLog: '开始执行 messageAction 回调');
      ChatKitClient.instance.messageAction!(message, conversationId, params);
      logStage('messageAction 回调执行完成');
    }

    await _applyDeviceServerExtension(message);

    if (replyMsg != null) {
      enterStage('调用SDK回复消息', beginLog: '即将调用 replyMessage');
      final sdkInvokeStartedMs = sw.elapsedMilliseconds;
      final future = ChatMessageRepo.replyMessage(
          msg: message, replyMsg: replyMsg, params: params);
      final sdkInvokeCostMs = sw.elapsedMilliseconds - sdkInvokeStartedMs;
      if (sdkInvokeCostMs >= 200) {
        LogUtils.instance.e(
          logTag,
          'replyMessage 调用返回Future耗时${sdkInvokeCostMs}ms，疑似Dart到Native调用阻塞',
          null,
          stageEnterStacks[stage] ?? sendInvokeStack,
        );
      }
      future.then((result) {
        finishTrack();
        logStage(
            'replyMessage 返回结果 code:${result.code} success:${result.isSuccess}');
        if (!result.isSuccess) {
          LogUtils.instance.e(logTag,
              'replyMessage failed code:${result.code} msg:${result.errorDetails}');
        }
        //如果是被拉黑，则提示
        if (result.code == ChatMessageRepo.errorInBlackList) {
          _saveBlackListTips();
        }
        if (result.code == 104404) {
          _saveNoFriendTips();
        }
      }).catchError((Object error, StackTrace stackTrace) {
        finishTrack();
        LogUtils.instance.e(logTag, 'replyMessage 调用异常', error, stackTrace);
      });
    } else {
      enterStage('调用SDK发送消息', beginLog: '即将调用 sendMessage');
      final sdkInvokeStartedMs = sw.elapsedMilliseconds;
      final future = ChatMessageRepo.sendMessage(
          message: message, conversationId: conversationId, params: params);
      final sdkInvokeCostMs = sw.elapsedMilliseconds - sdkInvokeStartedMs;
      if (sdkInvokeCostMs >= 200) {
        LogUtils.instance.e(
          logTag,
          'sendMessage 调用返回Future耗时${sdkInvokeCostMs}ms，疑似Dart到Native调用阻塞',
          null,
          stageEnterStacks[stage] ?? sendInvokeStack,
        );
      }
      future.then((result) {
        finishTrack();
        logStage(
            'sendMessage 返回结果 code:${result.code} success:${result.isSuccess}');
        if (!result.isSuccess) {
          LogUtils.instance.e(logTag,
              'sendMessage failed code:${result.code} msg:${result.errorDetails}');
          if (message.messageType == NIMMessageType.image) {
            unawaited(ImageSendFailureLogger.record(
              stage: 'sendMessage',
              reason: 'sdk_send_message_failed',
              errorCode: result.code,
              errorDetails: result.errorDetails,
              conversationId: conversationId,
              messageClientId: message.messageClientId,
              message: message,
            ));
            unawaited(_showImageSendFailureDialog(
              type: ImageSendFailureDialogType.send,
              reason: 'sdk_send_message_failed',
              errorCode: result.code,
              errorDetails: result.errorDetails,
              message: message,
            ));
          } else {
            ChatToast.toast(ErrorCode.message(
              result.code,
              locale: CommonUIDefaultLanguage.commonDefaultLanguage,
            ));
          }
        }
        //如果是被拉黑，则提示
        if (result.code == ChatMessageRepo.errorInBlackList) {
          _saveBlackListTips();
        }
        if (result.code == 104404) {
          _saveNoFriendTips();
        }
      }).catchError((Object error, StackTrace stackTrace) {
        finishTrack();
        LogUtils.instance.e(logTag, 'sendMessage 调用异常', error, stackTrace);
        if (message.messageType == NIMMessageType.image) {
          unawaited(ImageSendFailureLogger.record(
            stage: 'sendMessage',
            reason: 'sdk_send_message_exception',
            conversationId: conversationId,
            messageClientId: message.messageClientId,
            message: message,
            error: error,
            stackTrace: stackTrace,
          ));
          unawaited(_showImageSendFailureDialog(
            type: ImageSendFailureDialogType.send,
            reason: 'sdk_send_message_exception',
            message: message,
            error: error,
            stackTrace: stackTrace,
          ));
        }
      });
      logStage('sendMessage 已返回 Future（若本条日志明显延后，说明卡顿可能在Dart到Native调用过程）');
    }
  }

  ///获取AI消息的上下文
  ///仅对数字人单聊
  List<NIMAIModelCallMessage?>? getAIMessages() {
    int size = min(_messageList.length, aiMessageSize);
    List<NIMAIModelCallMessage?>? aiMessages;
    if (isAIUser() && _messageList.isNotEmpty) {
      aiMessages = <NIMAIModelCallMessage?>[];
      //第一条消息不能是数字人消息
      // 标记是否已经设置过第一条消息
      bool firstSet = false;
      for (int index = 0; index < size; index++) {
        final message = _messageList[index];
        bool isFromAI =
            AIUserManager.instance.isAIUser(message.nimMessage.senderId);
        //1 如果第一条是数字人消息，则不再添加
        //2 如果消息已经撤回，则不再添加
        //3 如果消息没有服务器ID，说明不是发出去的消息，则不再添加
        //4 如果没有消息内容，则不再添加
        if ((!firstSet && !isFromAI) ||
            message.isRevoke ||
            message.nimMessage.messageServerId?.isNotEmpty != true ||
            ChatMessageHelper.getAIContentMsg(message.nimMessage)?.isNotEmpty !=
                true) {
          continue;
        }
        firstSet = true;
        aiMessages.add(NIMAIModelCallMessage(
            type: 0,
            msg: ChatMessageHelper.getAIContentMsg(message.nimMessage),
            role: isFromAI
                ? NIMAIModelRoleType.assistant
                : NIMAIModelRoleType.user));
      }
    }
    return aiMessages;
  }

  void translateInputText(String sourceText, String language) {
    NIMProxyAIModelCallParams request = NIMProxyAIModelCallParams();
    request.accountId = AIUserManager.instance.getAITranslateUser()?.accountId;

    translationLanguageRequestId = Uuid().v4().toUpperCase();
    request.requestId = translationLanguageRequestId;

    NIMAIModelCallContent content = NIMAIModelCallContent(type: 0);
    content.msg = sourceText;
    request.content = content;

    NIMAIModelConfigParams configParams = NIMAIModelConfigParams();
    configParams.temperature = translateTemperature;
    request.modelConfigParams = configParams;

    String promptKey = translatePromptKey;
    final Map<String, dynamic> promptVariables = {};
    promptVariables[promptKey] = language;
    request.promptVariables = jsonEncode(promptVariables);

    NimCore.instance.aiService.proxyAIModelCall(request);
  }

  List<String> get translateLanguageOptions =>
      const ['简体中文', 'English', 'Tiếng Việt'];

  String? get conversationTranslateLanguage => _conversationTranslateLanguage;

  String? translationForMessage(NIMMessage message) {
    final key = _messageKey(message);
    final result = _messageTranslateResults[key];
    return result;
  }

  int? translationErrorCode(NIMMessage message) {
    return _messageTranslateErrors[_messageKey(message)];
  }

  bool isMessageTranslating(NIMMessage message) {
    return _translatingMessageIds.contains(_messageKey(message));
  }

  Future<void> setConversationTranslateLanguage(String language) async {
    if (_conversationTranslateLanguage == language) {
      return;
    }
    _conversationTranslateLanguage = language;
    _messageTranslateResults.clear();
    _messageTranslateErrors.clear();
    _translatingMessageIds.clear();
    await PreferenceUtils.saveString(_conversationLanguageKey(), language);
    await _loadTranslationCache();
    notifyListeners();
  }

  Future<void> _loadConversationTranslateLanguage() async {
    final saved =
        await PreferenceUtils.getString(_conversationLanguageKey(), '');
    if (saved.isNotEmpty) {
      _conversationTranslateLanguage = saved;
      await _loadTranslationCache();
      notifyListeners();
    }
  }

  Future<void> _loadTranslationCache() async {
    final cacheKey = _translationCacheKey();
    final cacheJson = await PreferenceUtils.getString(cacheKey, '');
    if (cacheJson.isNotEmpty) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(cacheJson);
        _messageTranslateResults.clear();
        decoded.forEach((key, value) {
          if (value is String) {
            _messageTranslateResults[key] = value;
          }
        });
        _logI('加载翻译缓存: ${_messageTranslateResults.length} 条');
      } catch (e) {
        _logI('加载翻译缓存失败: $e');
      }
    }
  }

  Future<void> _saveTranslationCache() async {
    final cacheKey = _translationCacheKey();
    try {
      final cacheJson = jsonEncode(_messageTranslateResults);
      await PreferenceUtils.saveString(cacheKey, cacheJson);
    } catch (e) {
      _logI('保存翻译缓存失败: $e');
    }
  }

  String _translationCacheKey() {
    return '$_translateCachePrefPrefix${conversationId}_${_conversationTranslateLanguage ?? ""}';
  }

  String _conversationLanguageKey() {
    return '$_translateLanguagePrefPrefix$conversationId';
  }

  String _messageKey(NIMMessage message) {
    if (message.messageServerId?.isNotEmpty == true) {
      return message.messageServerId!;
    }
    if (message.messageClientId?.isNotEmpty == true) {
      return message.messageClientId!;
    }
    return '${message.hashCode}';
  }

  Future<bool> translateMessage(ChatMessage message, String language) async {
    if (!Global.enableTranslate) {
      return false;
    }
    if (message.nimMessage.messageType != NIMMessageType.text) {
      return false;
    }

    var text = message.nimMessage.text ?? '';
    try {
      text = Encrypt.shared.decrypt(text);
    } catch (_) {}
    if (text.trim().isEmpty) {
      return false;
    }

    final messageId = _messageKey(message.nimMessage);
    _translatingMessageIds.add(messageId);
    _messageTranslateResults.remove(messageId);
    _messageTranslateErrors.remove(messageId);
    notifyListeners();

    try {
      final translatedText = await YunxinTranslateService().translate(
        text: text,
        targetLanguage: language,
      );

      if (translatedText != null && translatedText.isNotEmpty) {
        _messageTranslateResults[messageId] = translatedText;
        _translatingMessageIds.remove(messageId);
        await _saveTranslationCache();
        notifyListeners();
        return true;
      } else {
        throw Exception('翻译结果为空');
      }
    } catch (e) {
      _logI('翻译失败: $e');
      _translatingMessageIds.remove(messageId);
      _messageTranslateErrors[messageId] = -1;
      notifyListeners();
      return false;
    }
  }

  void cancelMessageTranslation(ChatMessage message) {
    final messageId = _messageKey(message.nimMessage);
    _messageTranslateResults.remove(messageId);
    _messageTranslateErrors.remove(messageId);
    _translatingMessageIds.remove(messageId);
    _saveTranslationCache();
    notifyListeners();
  }

  void _saveBlackListTips() {
    MessageCreator.createTipsMessage(S.of().chatMessageSendFailedByBlackList)
        .then((value) {
      if (value.isSuccess && value.data != null) {
        // value.data!.config =
        //     NIMCustomMessageConfig(enablePush: false, enableUnreadCount: false);
        value.data!.pushConfig = NIMMessagePushConfig(pushEnabled: false);
        value.data!.messageConfig = NIMMessageConfig(unreadEnabled: false);
        NimCore.instance.messageService.insertMessageToLocal(
          message: value.data!,
          conversationId: conversationId,
        );
        _messageList.insert(0, ChatMessage(value.data!));
        notifyListeners();
      }
    });
  }

  void _saveNoFriendTips() {
    MessageCreator.createTipsMessage(S.of().notFriendLocalTips).then((value) {
      if (value.isSuccess && value.data != null) {
        // value.data!.config =
        //     NIMCustomMessageConfig(enablePush: false, enableUnreadCount: false);
        value.data!.pushConfig = NIMMessagePushConfig(pushEnabled: false);
        value.data!.messageConfig = NIMMessageConfig(unreadEnabled: false);
        NimCore.instance.messageService.insertMessageToLocal(
          message: value.data!,
          conversationId: conversationId,
        );
        _messageList.insert(0, ChatMessage(value.data!));
        notifyListeners();
      }
    });
  }

  bool _updateNimMessage(NIMMessage nimMessage, {bool resort = false}) {
    int pos = _messageList.indexWhere((element) =>
        nimMessage.messageClientId == element.nimMessage.messageClientId);
    if (pos >= 0) {
      _logI('update nim message at $pos');
      _restoreDefaultImageText(
        nimMessage,
        fallback: _messageList[pos].nimMessage.text,
      );
      //如果列表中的附件已经是完成状态，而更新的文件是传输状态，则不更新
      if (!(_messageList[pos].nimMessage.attachmentUploadState ==
              NIMMessageAttachmentUploadState.succeed &&
          nimMessage.attachmentUploadState ==
              NIMMessageAttachmentUploadState.uploading)) {
        _messageList[pos].nimMessage = nimMessage;
      }
      if (resort) {
        _messageList.sort(
            (a, b) => b.nimMessage.createTime! - a.nimMessage.createTime!);
      }
      notifyListeners();
      return true;
    }
    return false;
  }

  ///合并转发
  ///[exitMultiMode] 是否退出多选模式
  ///[postScript] 转发后的附言
  ///[conversationId] 转发的目标会话id
  ///[errorToast] 转发失败的提示
  void mergedMessageForward(String conversationId,
      {String? postScript,
      String? errorToast,
      bool exitMultiMode = true}) async {
    if (await haveConnectivity()) {
      _selectedMessages.removeWhere((element) =>
          element.sendingState == NIMMessageSendingState.failed ||
          element.sendingState == NIMMessageSendingState.sending);
      _selectedMessages.sort((a, b) => a.createTime! - b.createTime!);
      MergeMessageHelper.createMergedMessage(selectedMessages)
          .then((value) async {
        if (value.isSuccess && value.data != null) {
          await _applyDeviceServerExtension(value.data!);
          final params = await ChatMessageHelper.getSenderParams(
              value.data!, conversationId);
          final sendResult = await ChatMessageRepo.sendMessage(
            message: value.data!,
            conversationId: conversationId,
            params: params,
          );
          if (sendResult.code == ChatMessageRepo.errorInBlackList) {
            ChatMessageRepo.saveTipsMessage(
                conversationId, S.of().chatMessageSendFailedByBlackList);
          }
          if (sendResult.code == 104404) {
            _saveNoFriendTips();
          }
          if (postScript?.isNotEmpty == true) {
            final newText = Encrypt.shared.encrypt(postScript!);
            await _sendTextMessageWithAck(conversationId, newText);
          }
        } else {
          _logI(
              'createMergedMessage failed, code = ${value.code}, error = ${value.errorDetails}');
          if (errorToast?.isNotEmpty == true) {
            ChatToast.toast(errorToast!);
          }
        }
        if (exitMultiMode) {
          isMultiSelected = false;
        }
        notifyListeners();
      });
    }
  }

  bool filterForwardMessage(bool Function(NIMMessage) filter) {
    var oldLength = _selectedMessages.length;
    _selectedMessages.removeWhere((element) => filter(element));
    notifyListeners();
    return oldLength > _selectedMessages.length;
  }

  ///逐条转发
  ///[exitMultiMode] 是否退出多选模式
  ///[postScript] 转发后的附言
  ///[conversationId] 转发的目标会话id
  void forwardMessageOneByOne(String conversationId,
      {String? postScript, bool exitMultiMode = true}) async {
    if (!await haveConnectivity()) {
      return;
    }
    _selectedMessages.removeWhere((element) =>
        element.sendingState == NIMMessageSendingState.failed ||
        element.sendingState == NIMMessageSendingState.sending);
    for (var element in _selectedMessages) {
      forwardMessage(element, conversationId);
    }
    if (postScript?.isNotEmpty == true) {
      final newText = Encrypt.shared.encrypt(postScript!);
      await _sendTextMessageWithAck(conversationId, newText);
    }
    if (exitMultiMode) {
      isMultiSelected = false;
    }
    notifyListeners();
  }

  ///逐条删除
  void deleteMessageOneByOne() async {
    if (!await haveConnectivity()) {
      return;
    }

    if (_selectedMessages.length < 100) {
      _deleteMsgList(_selectedMessages);
    } else {
      //远端删除消息，每次最多删除99条
      int i = 0;
      int j = 99;
      final deleteMessage = List.of(_selectedMessages);
      while (i < deleteMessage.length && j <= deleteMessage.length) {
        //异步操作防止触发频控
        await _deleteMsgList(
            deleteMessage.sublist(i, min(j, deleteMessage.length)));
        i = j;
        j = min(j + 99, deleteMessage.length);
      }
    }
  }

  //批量删除消息
  //如果是本地消息，则直接删除本地消息
  //如果是远程消息，则删除远程消息
  Future<void> _deleteMsgList(List<NIMMessage> deleteMsgList) async {
    var localMessage = deleteMsgList
        .where((element) =>
            element.sendingState == NIMMessageSendingState.failed ||
            element.messageServerId == '0')
        .toList();
    if (localMessage.isNotEmpty) {
      await ChatMessageRepo.deleteLocalMessageList(localMessage);
      var uuidList = localMessage.map((e) => e.messageClientId).toList();
      _messageList
          .removeWhere((e) => uuidList.contains(e.nimMessage.messageClientId));
    }

    var remoteMessage = deleteMsgList
        .where((element) =>
            element.sendingState == NIMMessageSendingState.succeeded ||
            element.messageServerId != '0')
        .toList();
    if (remoteMessage.isNotEmpty) {
      var remoteResult = await ChatMessageRepo.deleteMessageList(remoteMessage);
      if (remoteResult.isSuccess) {
        var uuidList = remoteMessage.map((e) => e.messageClientId).toList();
        _messageList.removeWhere(
            (e) => uuidList.contains(e.nimMessage.messageClientId));
      }
    }
    isMultiSelected = false;
    notifyListeners();
    if (_messageList.length < _autoFetchMessageSize && hasMoreForwardMessages) {
      fetchMoreMessage(NIMQueryDirection.desc);
    }
  }

  void forwardMessage(NIMMessage message, String conversationId,
      {String? postScript}) async {
    if (await haveConnectivity()) {
      NIMMessageAIConfigParams? aiConfigParams;

      if ((await ConversationIdUtil().conversationType(conversationId)).data ==
          NIMConversationType.p2p) {
        NIMAIUser? aiAgent = AIUserManager.instance.getAIUserById(
            ChatKitUtils.getConversationTargetId(conversationId));
        if (aiAgent != null) {
          final aiStreamMode = await IMKitClient.enableAIStream;
          // AI 参数处理
          aiConfigParams = NIMMessageAIConfigParams(
              accountId: aiAgent.accountId, aiStream: aiStreamMode);
          if (ChatMessageHelper.getAIContentMsg(message)?.isNotEmpty == true) {
            NIMAIModelCallContent content = NIMAIModelCallContent(
                type: 0, msg: ChatMessageHelper.getAIContentMsg(message));
            aiConfigParams.content = content;
          }
        }
      }

      final params =
          await ChatMessageHelper.getSenderParams(message, conversationId);
      params.aiConfig = aiConfigParams;

      await _applyDeviceServerExtension(message);

      var pc = NIMMessagePushConfig();
      if (Platform.isWindows || Platform.isMacOS) {
        pc.pushContent = Global.pushContentByLocale();
      } else if (Platform.isAndroid || Platform.isIOS) {
        pc.pushContent = Global.pushContent;
      }

      bool basePushEnabled = false;
      switch (message.messageType) {
        case NIMMessageType.audio:
        case NIMMessageType.image:
        case NIMMessageType.video:
        case NIMMessageType.text:
        case NIMMessageType.custom:
          basePushEnabled = true;
          break;
        default:
          basePushEnabled = false;
          break;
      }

      final isTeamConversation =
          message.conversationType == NIMConversationType.team;
      // final isPrivilegedSender =
      //     _myTeamRole == NIMTeamMemberRole.memberRoleOwner ||
      //         _myTeamRole == NIMTeamMemberRole.memberRoleManager;
      final pushTargets = (pc.forcePushAccountIds?.isNotEmpty == true
              ? pc.forcePushAccountIds
              : message.pushConfig?.forcePushAccountIds) ??
          [];
      final hasMentions = pushTargets.isNotEmpty;

      if (isTeamConversation) {
        if (hasMentions) {
          pc.forcePush = true;
          pc.forcePushAccountIds = pushTargets;
          pc.forcePushContent ??= pc.pushContent;
          pc.pushEnabled = true;
        } else {
          pc.pushEnabled = basePushEnabled;
          if (!(pc.pushEnabled ?? false)) {
            pc.forcePush = false;
            pc.forcePushAccountIds = null;
          }
        }
      } else {
        pc.pushEnabled = basePushEnabled;
      }
      params.pushConfig = pc;

      ChatMessageRepo.forwardMessage(message, conversationId, params: params)
          .then((value) async {
        if (value.code == ChatMessageRepo.errorInBlackList) {
          ChatMessageRepo.saveTipsMessage(
              conversationId, S.of().chatMessageSendFailedByBlackList);
        }
        if (value.code == 104404) {
          ChatMessageRepo.saveTipsMessage(
              conversationId, S.of().notFriendLocalTips);
        }
        if (postScript?.isNotEmpty == true) {
          //处理AI Config
          NIMMessageAIConfigParams? aiConfigParams;

          if ((await ConversationIdUtil().conversationType(conversationId))
                  .data ==
              NIMConversationType.p2p) {
            NIMAIUser? aiAgent = AIUserManager.instance.getAIUserById(
                ChatKitUtils.getConversationTargetId(conversationId));
            if (aiAgent != null) {
              final aiStreamMode = await IMKitClient.enableAIStream;
              // AI 参数处理
              aiConfigParams = NIMMessageAIConfigParams(
                  accountId: aiAgent.accountId, aiStream: aiStreamMode);
              NIMAIModelCallContent content =
                  NIMAIModelCallContent(type: 0, msg: postScript);
              aiConfigParams.content = content;
            }
          }
          final newText = Encrypt.shared.encrypt(postScript!);
          await _sendTextMessageWithAck(conversationId, newText,
              aiConfigParams: aiConfigParams);
        }
        notifyListeners();
      });
    }
  }

  Future<NIMResult<void>> addMessagePin(NIMMessage message,
      {String? ext}) async {
    if (!await haveConnectivity()) {
      return NIMResult.failure();
    }
    final value = await ChatMessageRepo.addMessagePin(message, ext: ext);
    if (value.isSuccess) {
      _updateMessagePin(NIMMessagePin(
          messageRefer: NIMMessageRefer(
              senderId: message.senderId,
              receiverId: message.receiverId,
              messageClientId: message.messageClientId,
              messageServerId: message.messageServerId,
              conversationId: message.conversationId,
              conversationType: message.conversationType,
              createTime: message.createTime)));
      unawaited(_updateTeamTopMessageExtension(message, operation: 0));
    }
    return value;
  }

  void removeMessagePin(NIMMessage message, {String? ext}) async {
    if (!await haveConnectivity()) {
      return;
    }
    ChatMessageRepo.removeMessagePin(message, ext: ext).then((value) {
      if (value.isSuccess) {
        _updateMessagePin(
            NIMMessagePin(
                messageRefer: NIMMessageRefer(
                    senderId: message.senderId,
                    receiverId: message.receiverId,
                    messageClientId: message.messageClientId,
                    messageServerId: message.messageServerId,
                    conversationId: message.conversationId,
                    conversationType: message.conversationType,
                    createTime: message.createTime)),
            delete: true);
        unawaited(_updateTeamTopMessageExtension(message, operation: 1));
      }
    });
  }

  Future<void> _updateTeamTopMessageExtension(NIMMessage message,
      {required int operation}) async {
    if (conversationType != NIMConversationType.team &&
        conversationType != NIMConversationType.superTeam) {
      return;
    }
    final tid = await sessionId;
    if (tid.isEmpty) {
      return;
    }
    final teamType = conversationType == NIMConversationType.superTeam
        ? NIMTeamType.typeSuper
        : NIMTeamType.typeNormal;
    final latestTeam = await TeamRepo.getTeamInfo(tid, teamType);
    final extensionText =
        latestTeam?.serverExtension ?? teamInfo?.serverExtension;

    final previewContent =
        operation == 0 ? ChatMessageHelper.getMessageBrief(message) : '';
    final payload = buildTeamTopMessagePayload(
      idClient: message.messageClientId,
      from: message.senderId,
      receiverId: message.receiverId,
      to: message.conversationId,
      idServer: message.messageServerId,
      time: message.createTime ?? 0,
      operation: operation,
      previewContent: previewContent,
    );
    final merged = tryMergeTeamTopMessageIntoExtension(
      extensionText,
      payload: payload,
    );
    if (merged == null) {
      return;
    }
    final success = await TeamRepo.updateTeamExtension(tid, teamType, merged);
    if (success) {
      notifyListeners();
    }
  }

  void collectMessage(NIMMessage message) {
    ChatMessageRepo.collectMessage(message);
  }

  ///delete message
  void deleteMessage(ChatMessage message) async {
    if (!await haveConnectivity()) {
      return;
    }
    final preferredIndex = _findMessageIndex(message.nimMessage);

    ///删除消息,如果失败则调用本地删除
    sdkDeleteMessage(message.nimMessage).then((value) {
      if (value.isSuccess) {
        unawaited(_onMessageDeleted(message, preferredIndex: preferredIndex));
      } else {
        ChatMessageRepo.deleteLocalMessage(message.nimMessage).then((value) {
          unawaited(_onMessageDeleted(message, preferredIndex: preferredIndex));
        });
      }
    });
  }

  Future<NIMResult<void>> sdkDeleteMessage(NIMMessage anchor,
      {String? ext}) async {
    return NimCore.instance.messageService.deleteMessage(
        message: anchor, serverExtension: ext, onlyDeleteLocal: true);
  }

  Future<void> _onMessageDeleted(ChatMessage message,
      {int? preferredIndex}) async {
    // Snapshot the position before any await. After awaits the
    // observeMessageDelete listener may have already removed the message,
    // so `pos` is used only as a fallback insertion point.
    var pos = _findMessageIndex(message.nimMessage);
    final foundOriginal = pos >= 0;
    _evictQuickCommentsForMessage(message.nimMessage);
    if (!foundOriginal) {
      if (preferredIndex == null || preferredIndex < 0) {
        return;
      }
      pos = preferredIndex > _messageList.length
          ? _messageList.length
          : preferredIndex;
    }

    final tipText = _composeLocalOperationMessageText(
      originalMessage: message.nimMessage,
      operation: _LocalOperationType.delete,
      operatorId: IMKitClient.account(),
      targetId: message.nimMessage.senderId,
    );

    final localMessage =
        await ChatKitClientRepo.instance.onMessageRevoked(message, tipText);
    // After the await, observeMessageDelete may have fired and already removed
    // the original message. Re-check to avoid overwriting an unrelated message.
    final currentPos = _findMessageIndex(message.nimMessage);
    if (localMessage.isSuccess && localMessage.data != null) {
      final replacement = ChatMessage(localMessage.data!);
      if (currentPos >= 0) {
        _messageList[currentPos] = replacement;
      } else {
        _messageList.insert(pos.clamp(0, _messageList.length), replacement);
      }
    } else {
      final localTips =
          await _buildLocalOperationTipsMessage(tipText, message.nimMessage);
      if (localTips != null) {
        // Re-check again after the second await.
        final currentPos2 = _findMessageIndex(message.nimMessage);
        if (currentPos2 >= 0) {
          _messageList[currentPos2] = localTips;
        } else {
          _messageList.insert(pos.clamp(0, _messageList.length), localTips);
        }
      }
    }
    _selectedMessages.removeWhere((element) =>
        element.messageClientId == message.nimMessage.messageClientId);
    notifyListeners();
  }

  ///撤回消息
  Future<NIMResult<void>> revokeMessage(ChatMessage message) async {
    final target = await _resolveLocalMessage(message);
    final clientId = target.nimMessage.messageClientId;
    if (clientId?.isNotEmpty == true) {
      revokeMessageId = clientId;
      _selfRevokeTipClientIds.add(clientId!);
    }
    final value = await ChatMessageRepo.revokeMessage(
      target.nimMessage,
      revokeParams: NIMMessageRevokeParams(
        serverExtension: target.nimMessage.serverExtension,
      ),
    );
    if (value.isSuccess) {
      _logI('revokeMessage success and save a local message');
      _onMessageRevoked(target);
    } else if (clientId?.isNotEmpty == true) {
      _selfRevokeTipClientIds.remove(clientId);
    }
    return value;
  }

  Future<ChatMessage> _resolveLocalMessage(ChatMessage message) async {
    final clientId = message.nimMessage.messageClientId;
    if (clientId == null || clientId.isEmpty) {
      return message;
    }
    try {
      final loaded = await NimCore.instance.messageService
          .getMessageListByIds(messageClientIds: [clientId]);
      if (loaded.isSuccess && loaded.data?.isNotEmpty == true) {
        return ChatMessage(loaded.data!.first);
      }
    } catch (error) {
      _logI('resolve local message failed $clientId $error');
    }
    return message;
  }

  void _onMessageRevoked(ChatMessage revokedMsg) async {
    final tipText = _composeLocalOperationMessageText(
      originalMessage: revokedMsg.nimMessage,
      operation: _LocalOperationType.revoke,
      operatorId: IMKitClient.account(),
      targetId: revokedMsg.nimMessage.senderId,
    );
    final localMessage =
        await ChatKitClientRepo.instance.onMessageRevoked(revokedMsg, tipText);
    if (localMessage.isSuccess && localMessage.data != null) {
      int pos = _findMessageIndex(revokedMsg.nimMessage);
      if (pos >= 0) {
        _messageList[pos] = ChatMessage(localMessage.data!);
        _selectedMessages.removeWhere((element) =>
            element.messageClientId == revokedMsg.nimMessage.messageClientId);
        notifyListeners();
      }
    }
  }

  int _findMessageIndex(NIMMessage target) {
    final clientId = target.messageClientId;
    if (clientId?.isNotEmpty == true) {
      final byClient = _messageList.indexWhere(
          (e) => e.nimMessage.messageClientId == target.messageClientId);
      if (byClient >= 0) {
        return byClient;
      }
    }

    final serverId = target.messageServerId;
    if (serverId?.isNotEmpty == true && serverId != '0' && serverId != '-1') {
      final byServer = _messageList
          .indexWhere((e) => e.nimMessage.messageServerId == serverId);
      if (byServer >= 0) {
        return byServer;
      }
    }

    return -1;
  }

  String _composeLocalOperationMessageText(
      {required NIMMessage originalMessage,
      required _LocalOperationType operation,
      required String? operatorId,
      required String? targetId}) {
    final l10n = S.of();
    final String contentLabel =
        _resolveOperationMessageContent(originalMessage);
    final String? selfId = IMKitClient.account();
    final bool operatorIsSelf = operatorId?.isNotEmpty == true &&
        selfId != null &&
        operatorId == selfId;
    final bool targetIsSelf =
        targetId?.isNotEmpty == true && selfId != null && targetId == selfId;

    if (operation == _LocalOperationType.revoke) {
      if (!operatorIsSelf || targetIsSelf) {
        return l10n.chatMessageRevokeSelfTip(contentLabel);
      }
      return l10n.chatMessageRevokeOtherTip(contentLabel);
    }

    if (!operatorIsSelf || targetIsSelf) {
      return l10n.chatMessageDeleteSelfTip(contentLabel);
    }
    return l10n.chatMessageDeleteOtherTip(contentLabel);
  }

  String _resolveOperationMessageContent(NIMMessage message) {
    final l10n = S.of();
    switch (message.messageType) {
      case NIMMessageType.text:
        return l10n.chatMessageRevokedContentText;
      case NIMMessageType.image:
        return l10n.chatMessageRevokedContentImage;
      case NIMMessageType.audio:
        return l10n.chatMessageRevokedContentAudio;
      case NIMMessageType.video:
        return l10n.chatMessageRevokedContentVideo;
      case NIMMessageType.file:
        return l10n.chatMessageRevokedContentFile;
      case NIMMessageType.location:
        return l10n.chatMessageRevokedContentLocation;
      case NIMMessageType.call:
        return l10n.chatMessageRevokedContentCall;
      case NIMMessageType.custom:
        if (message.text == kCustomMessageStickerKey) {
          return l10n.chatMessageRevokedContentSticker;
        }
        return l10n.chatMessageRevokedContentGeneric;
      default:
        return l10n.chatMessageRevokedContentGeneric;
    }
  }

  Future<ChatMessage?> _buildLocalOperationTipsMessage(
      String tipText, NIMMessage referenceMessage) async {
    final tipResult = await MessageCreator.createTipsMessage(tipText);
    if (!tipResult.isSuccess || tipResult.data == null) {
      return null;
    }
    final message = tipResult.data!;
    message.conversationId = referenceMessage.conversationId ?? conversationId;
    message.conversationType =
        referenceMessage.conversationType ?? conversationType;
    message.senderId = IMKitClient.account();
    message.messageConfig =
        NIMMessageConfig(unreadEnabled: false, historyEnabled: false);
    message.createTime = referenceMessage.createTime;
    await NimCore.instance.messageService.insertMessageToLocal(
      message: message,
      conversationId: conversationId,
    );
    return ChatMessage(message);
  }

  String? _quickCommentCacheKeyFromMessage(NIMMessage message) {
    final conversationId = message.conversationId;
    if (conversationId == null || conversationId.isEmpty) {
      return null;
    }
    final serverId = message.messageServerId;
    if (serverId != null &&
        serverId.isNotEmpty &&
        serverId != '0' &&
        serverId != '-1') {
      return '$conversationId#$serverId';
    }
    final clientId = message.messageClientId;
    if (clientId == null || clientId.isEmpty) {
      return null;
    }
    return '$conversationId#$clientId';
  }

  String? _quickCommentCacheKeyFromRefer(NIMMessageRefer? refer) {
    if (refer == null) {
      return null;
    }
    final conversationId = refer.conversationId;
    if (conversationId == null || conversationId.isEmpty) {
      return null;
    }
    final serverId = refer.messageServerId;
    if (serverId != null &&
        serverId.isNotEmpty &&
        serverId != '0' &&
        serverId != '-1') {
      return '$conversationId#$serverId';
    }
    final clientId = refer.messageClientId;
    if (clientId == null || clientId.isEmpty) {
      return null;
    }
    return '$conversationId#$clientId';
  }

  ChatMessage? _findChatMessageByRefer(NIMMessageRefer? refer) {
    if (refer == null) {
      return null;
    }
    return _messageList.firstWhereOrNull((element) {
      final nim = element.nimMessage;
      if (refer.messageServerId != null &&
          refer.messageServerId!.isNotEmpty &&
          refer.messageServerId != '0' &&
          refer.messageServerId != '-1') {
        return nim.messageServerId == refer.messageServerId;
      }
      if (refer.messageClientId != null && refer.messageClientId!.isNotEmpty) {
        return nim.messageClientId == refer.messageClientId;
      }
      return false;
    });
  }

  Future<bool> _ensureQuickReactionAvatars(Iterable<String> accountIds) async {
    final missing = accountIds
        .where(
            (id) => id.isNotEmpty && !_quickCommentAvatarCache.containsKey(id))
        .toSet();
    if (missing.isEmpty) {
      return false;
    }
    final provider = getIt<ContactProvider>();
    bool changed = false;
    for (final accountId in missing) {
      try {
        final contact = await provider.getContact(accountId, needFriend: false);
        final displayName = contact?.getName() ?? accountId;
        final avatar = contact?.user.avatar;
        _quickCommentAvatarCache[accountId] = QuickReactionAvatarInfo(
            accountId: accountId, displayName: displayName, avatar: avatar);
      } catch (_) {
        _quickCommentAvatarCache[accountId] = QuickReactionAvatarInfo(
            accountId: accountId, displayName: accountId);
      }
      changed = true;
    }
    return changed;
  }

  Future<void> _refreshQuickCommentsForMessages(
      List<ChatMessage> messages) async {
    if (messages.isEmpty) {
      return;
    }
    final queryMessages = <NIMMessage>[];
    final messageKeys = <String, NIMMessage>{};

    for (final message in messages) {
      final key = _quickCommentCacheKeyFromMessage(message.nimMessage);
      if (key == null) {
        continue;
      }
      messageKeys[key] = message.nimMessage;
      queryMessages.add(message.nimMessage);
    }

    if (queryMessages.isEmpty) {
      return;
    }

    try {
      if (queryMessages.isEmpty) {
        return;
      }

      for (final message in queryMessages) {
        if (message.senderId == null ||
            message.receiverId == null ||
            message.conversationId == null) {
          return;
        }
      }
      Map<String, List<NIMMessageQuickComment>?>? data;
      try {
        final result = await NimCore.instance.messageService
            .getQuickCommentList(messages: queryMessages);
        data = result.data;
        if (data == null) {
          return;
        }
      } catch (e) {
        return;
      }

      final grouped = <String, List<NIMMessageQuickComment>>{};
      for (final commentList in data.values) {
        if (commentList == null) {
          continue;
        }
        for (final comment in commentList) {
          final key = _quickCommentCacheKeyFromRefer(comment.messageRefer);
          if (key == null) {
            continue;
          }
          grouped.putIfAbsent(key, () => []).add(comment);
        }
      }

      bool changed = false;
      final avatarAccounts = <String>{};

      for (final entry in messageKeys.entries) {
        final key = entry.key;
        final comments = grouped[key];
        if (comments == null || comments.isEmpty) {
          if (_quickCommentMap.remove(key) != null) {
            changed = true;
          }
          continue;
        }

        comments
            .sort((a, b) => (a.createTime ?? 0).compareTo(b.createTime ?? 0));
        _quickCommentMap[key] = List<NIMMessageQuickComment>.from(comments);
        changed = true;

        for (final comment in comments) {
          final accountId = comment.operatorId;
          if (accountId?.isNotEmpty == true) {
            avatarAccounts.add(accountId!);
          }
        }
      }

      if (avatarAccounts.isNotEmpty) {
        final avatarsChanged =
            await _ensureQuickReactionAvatars(avatarAccounts);
        changed = changed || avatarsChanged;
      }

      if (changed) {
        notifyListeners();
      }
    } catch (error) {
      _logI('refresh quick comments failed: $error');
    }
  }

  bool _evictQuickCommentsForMessage(NIMMessage message) {
    final key = _quickCommentCacheKeyFromMessage(message);
    if (key == null) {
      return false;
    }
    return _quickCommentMap.remove(key) != null;
  }

  void _handleQuickCommentNotification(
      NIMMessageQuickCommentNotification notification) {
    final refer = notification.quickComment?.messageRefer;
    final key = _quickCommentCacheKeyFromRefer(refer);
    if (key == null) {
      return;
    }

    final message = _findChatMessageByRefer(refer);
    if (message == null) {
      return;
    }

    final comment = notification.quickComment;
    final avatarAccounts = <String>{};
    bool changed = false;
    bool needsRefresh = false;

    switch (notification.operationType) {
      case NIMMessageQuickCommentType.add:
        if (comment != null) {
          final list = _quickCommentMap.putIfAbsent(key, () => []);
          final index = list.indexWhere((element) =>
              element.operatorId == comment.operatorId &&
              element.index == comment.index);
          if (index >= 0) {
            list[index] = comment;
          } else {
            list.add(comment);
          }
          list.sort((a, b) => (a.createTime ?? 0).compareTo(b.createTime ?? 0));
          changed = true;
          final accountId = comment.operatorId;
          if (accountId?.isNotEmpty == true) {
            avatarAccounts.add(accountId!);
          }
        } else {
          needsRefresh = true;
        }
        break;
      case NIMMessageQuickCommentType.remove:
        if (comment != null) {
          final list = _quickCommentMap[key];
          if (list != null) {
            list.removeWhere((element) =>
                element.operatorId == comment.operatorId &&
                element.index == comment.index);
            if (list.isEmpty) {
              _quickCommentMap.remove(key);
            }
            changed = true;
          } else {
            needsRefresh = true;
          }
        } else {
          needsRefresh = true;
        }
        break;
      default:
        needsRefresh = true;
        break;
    }

    if (needsRefresh) {
      unawaited(_refreshQuickCommentsForMessages([message]));
      return;
    }

    if (avatarAccounts.isNotEmpty) {
      unawaited(
        _ensureQuickReactionAvatars(avatarAccounts).then((avatarChanged) {
          if (avatarChanged || changed) {
            notifyListeners();
          }
        }),
      );
    } else if (changed) {
      notifyListeners();
    }
  }

  //发送已读回执，只有当前的消息比之前发的新的时候才发
  void sendMessageP2PReceipt(NIMMessage message) {
    if (!_allowMarkReadReceipts) {
      return;
    }
    if ((message.createTime ?? 0) > markP2PMessageReadReceiptTime) {
      ChatMessageRepo.markP2PMessageRead(message: message).then((result) {
        if (result.isSuccess) {
          markP2PMessageReadReceiptTime = message.createTime!;
        }
      });
    }
  }

  void sendTeamMessageReceipt(ChatMessage message) {
    if (!_allowMarkReadReceipts) {
      return;
    }
    ChatMessageRepo.markTeamMessageRead([message.nimMessage]).then((result) {
      //do nothing
    });
  }

  bool _isSameMessage(NIMMessage nimMessage, NIMMessagePin messagePin) {
    if (nimMessage.messageServerId != null &&
        nimMessage.messageServerId != '-1' &&
        messagePin.messageRefer?.messageServerId != null &&
        messagePin.messageRefer?.messageServerId != '-1') {
      return nimMessage.messageServerId ==
          messagePin.messageRefer?.messageServerId;
    } else {
      return nimMessage.messageClientId ==
          messagePin.messageRefer?.messageClientId;
    }
  }

  void _logI(String content) {
    Alog.i(tag: 'ChatKit', moduleName: '$logTag $_sessionId', content: content);
  }

  void _logD(String content) {
    Alog.d(tag: 'ChatKit', moduleName: '$logTag $_sessionId', content: content);
  }

  void _info(String content) {
    LogUtils.instance.i(logTag, content);
  }

  @override
  void dispose() {
    _inputActionController.close();
    for (var sub in subscriptions) {
      sub.cancel();
    }
    ChatAudioPlayer.instance.release();
    super.dispose();
  }
}
