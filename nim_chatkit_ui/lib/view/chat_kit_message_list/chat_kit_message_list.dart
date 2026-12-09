// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:common/error_code.dart';
import 'package:flutter/material.dart';
import 'package:common/common.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:netease_common/netease_common.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/widgets/neListView/size_cache_widget.dart';
import 'package:nim_chatkit/router/imkit_router.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit/message/message_helper.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/repo/conversation_repo.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/helper/money_message_actions.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/pop_menu/chat_kit_message_pop_menu.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/pop_menu/chat_kit_pop_actions.dart';
import 'package:nim_chatkit_ui/view/page/chat_message_ack_page.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:provider/provider.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:scrollview_observer/scrollview_observer.dart';
import 'package:netease_common_ui/base/default_language.dart';

import '../../chat_kit_client.dart';
import '../../helper/chat_message_helper.dart';
import '../../helper/media_attachment_actions.dart';
import '../../helper/navigation_helper.dart';
import '../../model/revoke_custom_message.dart';
import '../../view_model/chat_view_model.dart';
import 'item/chat_kit_message_item.dart';

class ChatKitMessageList extends StatefulWidget {
  final AutoScrollController scrollController;

  final ChatKitMessageBuilder? messageBuilder;

  final bool Function(ChatMessage message)? onMessageItemClick;

  final bool Function(ChatMessage message)? onMessageItemLongClick;

  final bool Function(String? userID, {bool isSelf})? onTapAvatar;

  final bool Function(String? userID, {bool isSelf})? onAvatarLongPress;

  final PopMenuAction? popMenuAction;

  final NIMTeam? teamInfo;

  final NIMMessage? anchor;

  final ChatUIConfig? chatUIConfig;

  final int? initialUnreadOverride;

  final ValueChanged<int>? onPendingNewMessageCountChanged;

  final ValueChanged<List<int>>? onVisibleIndicesChanged;

  final int resetVersion;
  final int rebaseVersion;

  ChatKitMessageList(
      {Key? key,
      required this.scrollController,
      this.resetVersion = 0,
      this.rebaseVersion = 0,
      this.anchor,
      this.messageBuilder,
      this.popMenuAction,
      this.onTapAvatar,
      this.teamInfo,
      this.chatUIConfig,
      this.onMessageItemClick,
      this.onAvatarLongPress,
      this.onMessageItemLongClick,
      this.initialUnreadOverride,
      this.onPendingNewMessageCountChanged,
      this.onVisibleIndicesChanged})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => ChatKitMessageListState();
}

class ChatKitMessageListState extends State<ChatKitMessageList>
    with RouteAware {
  static const String _audioToTextExtensionKey = 'nimAudioToText';
  static const String _audioToTextTextKey = 'text';
  static const String _audioToTextVisibleKey = 'visible';

  NIMMessage? findAnchor;

  //是否在当前页面
  bool isInCurrentPage = true;

  static const double _kAutoScrollThreshold = 48.0;
  static const double _kIncomingRefreshThreshold = 600.0;

  bool _isNearBottom = false;

  int _pendingNewMessageCount = 0;

  bool _newMessageIndicatorDismissed = true;

  String? _lastSeenMessageKey;

  VoidCallback? _scrollListener;

  int? _initialUnreadCount;

  bool _initialUnreadResolved = false;

  String? _firstUnreadMessageKey;

  bool _awaitingUserScrollBeforeClearingUnread = false;

  final GlobalKey _firstUnreadSeparatorKey = GlobalKey();
  final GlobalKey _manualSeparatorWidgetKey = GlobalKey();
  bool _isFirstUnreadVisible = false;
  bool _firstUnreadVisibilityCheckScheduled = false;
  late final ListObserverController _observerController;
  late final ChatScrollObserver _chatScrollObserver;
  bool _shrinkWrapCheckScheduled = false;
  final Set<String> _sessionReadPendingKeys = <String>{};
  final Set<String> _baselineReadMessageKeys = <String>{};
  int? _initialUnreadBoundaryIndex;
  bool _indicatorAwaitingFirstReceipt = false;
  bool _manualSeparatorActive = false;
  String? _manualSeparatorKey;
  int _seenResetVersion = 0;
  int _seenRebaseVersion = 0;
  bool _pendingResetJump = false;
  Timer? _autoScrollRequestTimer;
  int _frozenIncomingMessageCount = 0;
  bool _anchorLoadInProgress = false;
  bool _anchorNavigationInProgress = false;
  int _replyJumpToken = 0;
  bool _pendingCountNotifyScheduled = false;
  int _lastNotifiedPendingCount = -1;
  DateTime? _suppressAutoScrollUntil;

  bool _isAutoScrollSuppressedNow() {
    final suppressUntil = _suppressAutoScrollUntil;
    if (suppressUntil == null) {
      return false;
    }
    final now = DateTime.now();
    if (now.isBefore(suppressUntil)) {
      return true;
    }
    _suppressAutoScrollUntil = null;
    return false;
  }

  void _applyResetIfNeeded() {
    if (widget.resetVersion == _seenResetVersion) {
      return;
    }
    _seenResetVersion = widget.resetVersion;
    _pendingNewMessageCount = 0;
    _lastSeenMessageKey = null;
    _firstUnreadMessageKey = null;
    _awaitingUserScrollBeforeClearingUnread = false;
    _isFirstUnreadVisible = false;
    _newMessageIndicatorDismissed = true;
    _sessionReadPendingKeys.clear();
    _baselineReadMessageKeys.clear();
    _initialUnreadBoundaryIndex = null;
    _indicatorAwaitingFirstReceipt = false;
    _manualSeparatorActive = false;
    _manualSeparatorKey = null;
    _isNearBottom = true;
    _pendingResetJump = true;
    _notifyPendingNewMessageCount();
  }

  void _logI(String content) {
    Alog.i(tag: 'ChatKit', moduleName: 'message list', content: content);
  }

  void _notifyPendingNewMessageCount() {
    final callback = widget.onPendingNewMessageCountChanged;
    if (callback != null) {
      final count = _pendingNewMessageCount + _frozenIncomingMessageCount;
      if (_lastNotifiedPendingCount == count) {
        return;
      }

      final phase = WidgetsBinding.instance.schedulerPhase;
      final shouldDefer = phase == SchedulerPhase.persistentCallbacks;
      if (shouldDefer) {
        if (_pendingCountNotifyScheduled) {
          return;
        }
        _pendingCountNotifyScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _pendingCountNotifyScheduled = false;
          if (!mounted) {
            return;
          }
          final deferredCount =
              _pendingNewMessageCount + _frozenIncomingMessageCount;
          if (_lastNotifiedPendingCount == deferredCount) {
            return;
          }
          _lastNotifiedPendingCount = deferredCount;
          callback(deferredCount);
        });
        return;
      }

      _lastNotifiedPendingCount = count;
      callback(count);
    }
  }

  void rebaseUnreadBaseline() {
    if (!mounted) {
      return;
    }
    final messages = context.read<ChatViewModel>().messageList;
    final latestKey =
        messages.isNotEmpty ? _messageKey(messages.first.nimMessage) : null;
    _baselineReadMessageKeys
      ..clear()
      ..addAll(messages.map((e) => _messageKey(e.nimMessage)));
    setState(() {
      _initialUnreadCount = 0;
      _initialUnreadResolved = true;
      _pendingNewMessageCount = 0;
      _lastSeenMessageKey = latestKey;
      _firstUnreadMessageKey = null;
      _awaitingUserScrollBeforeClearingUnread = false;
      _isFirstUnreadVisible = false;
      _newMessageIndicatorDismissed = true;
      _sessionReadPendingKeys.clear();
      _initialUnreadBoundaryIndex = null;
      _indicatorAwaitingFirstReceipt = false;
      _manualSeparatorActive = false;
      _manualSeparatorKey = null;
      _isNearBottom = false;
    });
    _notifyPendingNewMessageCount();
  }

  void _scheduleFirstUnreadVisibilityCheck() {
    if (_firstUnreadVisibilityCheckScheduled) {
      return;
    }
    _firstUnreadVisibilityCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _firstUnreadVisibilityCheckScheduled = false;
      _updateFirstUnreadVisibility();
    });
  }

  void _initScrollObserver() {
    _observerController =
        ListObserverController(controller: widget.scrollController)
          ..cacheJumpIndexOffset = false;
    _chatScrollObserver = ChatScrollObserver(_observerController)
      ..fixedPositionOffset = _kAutoScrollThreshold
      ..toRebuildScrollViewCallback = _handleObserverRebuild;
  }

  void _handleObserverRebuild() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  void _handleMessageListWillChange(
      {required int changeCount, required bool isRemove, required bool toEnd}) {
    if (!mounted || changeCount <= 0) {
      return;
    }
    unawaited(_chatScrollObserver.standby(
      changeCount: changeCount,
      isRemove: isRemove,
    ));
  }

  void _syncIncomingMessageHoldState(ChatViewModel viewModel) {
    final bool inIncomingRefreshRange = widget.scrollController.hasClients
        ? widget.scrollController.position.pixels <= _kIncomingRefreshThreshold
        : true;
    final holdIncoming = !inIncomingRefreshRange ||
        _anchorNavigationInProgress ||
        _isAutoScrollSuppressedNow();
    viewModel.updateHoldIncomingMessages(holdIncoming);
  }

  void _handleFrozenIncomingMessageCountChanged(int count) {
    if (!mounted || _frozenIncomingMessageCount == count) {
      return;
    }
    setState(() {
      _frozenIncomingMessageCount = count;
    });
    _notifyPendingNewMessageCount();
  }

  Future<void> jumpToMessageIndex(int index,
      {bool rebaseUnreadAfterJump = false}) async {
    if (!mounted || !widget.scrollController.hasClients || index < 0) {
      return;
    }
    _suppressAutoScrollUntil =
        DateTime.now().add(const Duration(milliseconds: 2000));
    if (_isNearBottom) {
      setState(() {
        _isNearBottom = false;
      });
    }
    try {
      await _observerController.innerJumpTo(index: index, alignment: 0.1);
      await widget.scrollController.highlight(index);
      if (rebaseUnreadAfterJump) {
        rebaseUnreadBaseline();
      }
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) {
        return;
      }
      await widget.scrollController.highlight(index);
    } catch (_) {}
  }

  void _handleMessageVisible(ChatMessage message) {
    if (!mounted) {
      return;
    }
    if (_pendingNewMessageCount <= 0) {
      return;
    }
    final key = _messageKey(message.nimMessage);
    if (_sessionReadPendingKeys.contains(key)) {
      return;
    }
    final messages = context.read<ChatViewModel>().messageList;
    if (!_isPendingMessageKey(key, messages)) {
      return;
    }
    _sessionReadPendingKeys.add(key);
    final pending = _calculatePendingMessageCount(messages);
    final bool shouldRevealIndicator = _indicatorAwaitingFirstReceipt;
    if (pending == _pendingNewMessageCount && !shouldRevealIndicator) {
      return;
    }
    setState(() {
      if (shouldRevealIndicator) {
        _indicatorAwaitingFirstReceipt = false;
      }
      _pendingNewMessageCount = pending;
      if (_pendingNewMessageCount <= 0) {
        _lastSeenMessageKey =
            messages.isNotEmpty ? _messageKey(messages.first.nimMessage) : null;
        _firstUnreadMessageKey = null;
        _awaitingUserScrollBeforeClearingUnread = false;
        _isFirstUnreadVisible = false;
        _newMessageIndicatorDismissed = true;
        _sessionReadPendingKeys.clear();
        _initialUnreadBoundaryIndex = null;
        if (!_manualSeparatorActive) {
          _manualSeparatorKey = null;
        }
      } else {
        final resolved = _resolveFirstUnreadMessageKey(messages);
        if (resolved != null) {
          _firstUnreadMessageKey = resolved;
          if (_manualSeparatorActive) {
            _manualSeparatorKey = resolved;
          }
        } else if (_manualSeparatorActive) {
          _manualSeparatorActive = false;
          _manualSeparatorKey = null;
        }
      }
    });
    if (_pendingNewMessageCount > 0) {
      _scheduleFirstUnreadVisibilityCheck();
    }
    _notifyPendingNewMessageCount();
  }

  bool _isPendingMessageKey(String messageKey, List<ChatMessage> messages) {
    if (_pendingNewMessageCount <= 0) {
      return false;
    }
    final targetIndex = messages
        .indexWhere((element) => _messageKey(element.nimMessage) == messageKey);
    if (targetIndex < 0) {
      return false;
    }
    final limit = _pendingEvaluationLimit(messages);
    return targetIndex < limit;
  }

  String? _resolveFirstUnreadMessageKey(List<ChatMessage> messages) {
    if (messages.isEmpty) {
      return null;
    }
    final limit = _pendingEvaluationLimit(messages);
    if (limit <= 0) {
      return null;
    }
    for (var i = 0; i < limit && i < messages.length; i++) {
      final key = _messageKey(messages[i].nimMessage);
      if (_sessionReadPendingKeys.contains(key)) {
        continue;
      }
      return key;
    }
    return null;
  }

  void _scheduleShrinkWrapEvaluation() {
    if (_shrinkWrapCheckScheduled) {
      return;
    }
    _shrinkWrapCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _shrinkWrapCheckScheduled = false;
      if (!mounted) {
        return;
      }
      _chatScrollObserver.observeSwitchShrinkWrap();
    });
  }

  void _updateFirstUnreadVisibility() {
    if (!mounted) {
      return;
    }
    if (_firstUnreadMessageKey == null) {
      if (_isFirstUnreadVisible) {
        setState(() {
          _isFirstUnreadVisible = false;
        });
      }
      return;
    }
    final separatorContext = _firstUnreadSeparatorKey.currentContext;
    final position = widget.scrollController.hasClients
        ? widget.scrollController.position
        : null;
    if (separatorContext == null || position == null) {
      if (_isFirstUnreadVisible) {
        setState(() {
          _isFirstUnreadVisible = false;
        });
      }
      return;
    }
    final renderObject = separatorContext.findRenderObject();
    if (renderObject == null || !renderObject.attached) {
      if (_isFirstUnreadVisible) {
        setState(() {
          _isFirstUnreadVisible = false;
        });
      }
      return;
    }
    final viewport = RenderAbstractViewport.of(renderObject);
    double offsetToStart;
    double offsetToEnd;
    try {
      offsetToStart = viewport.getOffsetToReveal(renderObject, 0.0).offset;
      offsetToEnd = viewport.getOffsetToReveal(renderObject, 1.0).offset;
    } catch (_) {
      // The separator may be detached during a frame boundary.
      if (_isFirstUnreadVisible) {
        setState(() {
          _isFirstUnreadVisible = false;
        });
      }
      return;
    }
    final double minVisible = position.pixels;
    final double maxVisible = position.pixels + position.viewportDimension;
    final bool visible =
        offsetToStart >= minVisible - 1 && offsetToEnd <= maxVisible + 1;
    if (visible != _isFirstUnreadVisible) {
      setState(() {
        _isFirstUnreadVisible = visible;
      });
    }
  }

  bool _onMessageCopy(ChatMessage message) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageCopy != null &&
        customActions!.onMessageCopy!(message)) {
      return true;
    }
    if (message.nimMessage.messageType == NIMMessageType.text &&
        message.nimMessage.text?.isNotEmpty == true) {
      final textToCopy = _decryptForCopy(message.nimMessage.text);
      if (textToCopy.isEmpty) {
        return false;
      }
      Clipboard.setData(ClipboardData(text: textToCopy));
      ChatToast.show(S.of().chatMessageCopySuccess);
      return true;
    }
    final revokeMessage =
        RevokeCustomMessageData.fromMessage(message.nimMessage);
    if (revokeMessage != null) {
      final tipText = revokeMessage.buildDisplayText(
          i18n: S.of(context), viewerAccountId: IMKitClient.account());
      Clipboard.setData(ClipboardData(text: tipText));
      ChatToast.show(S.of().chatMessageCopySuccess);
      return true;
    }
    var multiLineMap = MessageHelper.parseMultiLineMessage(message.nimMessage);
    if (multiLineMap != null) {
      final rawTitle = multiLineMap[ChatMessage.keyMultiLineTitle];
      final rawBody = multiLineMap[ChatMessage.keyMultiLineBody];
      final String? bodyText = rawBody is String ? rawBody : null;
      final String? titleText = rawTitle is String ? rawTitle : null;
      final candidate =
          bodyText?.isNotEmpty == true ? bodyText! : (titleText ?? '');
      final textToCopy = _decryptForCopy(candidate);
      if (textToCopy.isEmpty) {
        return false;
      }
      Clipboard.setData(ClipboardData(text: textToCopy));
      ChatToast.show(S.of().chatMessageCopySuccess);
      return true;
    }
    if (_supportsImageCopy(message)) {
      unawaited(
          MediaAttachmentActions.copyImageToClipboard(message.nimMessage));
      return true;
    }
    return false;
  }

  bool _onMessageCopyData(ChatMessage message) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageCopyData != null &&
        customActions!.onMessageCopyData!(message)) {
      return true;
    }
    if (!_supportsImageCopy(message)) {
      return false;
    }
    unawaited(
        MediaAttachmentActions.copyMessageDataToClipboard(message.nimMessage));
    return true;
  }

  bool _onMessageCopyText(ChatMessage message) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageCopyText != null &&
        customActions!.onMessageCopyText!(message)) {
      return true;
    }
    final text = message.nimMessage.text;
    if (text == null || text.isEmpty) {
      return false;
    }
    unawaited(
        MediaAttachmentActions.copyMessageTextToClipboard(message.nimMessage));
    return true;
  }

  bool _onMessageCopyMoneyAnalysis(ChatMessage message) {
    final customActions = widget.popMenuAction;
    if (customActions?.onMessageCopyMoneyAnalysis != null &&
        customActions!.onMessageCopyMoneyAnalysis!(message)) {
      return true;
    }
    unawaited(MoneyMessageActions.copyAnalysisDataToClipboard(message));
    return true;
  }

  bool _onMessageSave(ChatMessage message) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageSave != null &&
        customActions!.onMessageSave!(message)) {
      return true;
    }
    final type = message.nimMessage.messageType;
    if (type == NIMMessageType.image) {
      unawaited(MediaAttachmentActions.saveImage(message.nimMessage));
      return true;
    }
    if (type == NIMMessageType.video) {
      unawaited(MediaAttachmentActions.saveVideo(message.nimMessage));
      return true;
    }
    return false;
  }

  String _decryptForCopy(String? raw) {
    if (raw == null || raw.isEmpty) {
      return '';
    }
    try {
      final decrypted = Encrypt.shared.decrypt(raw);
      if (decrypted.isNotEmpty) {
        return decrypted;
      }
    } catch (_) {
      // ignore decryption failure and fall back to raw text
    }
    return raw;
  }

  bool _supportsImageCopy(ChatMessage message) {
    if (!NavigationHelper.isDesktop) {
      return false;
    }
    return message.nimMessage.messageType == NIMMessageType.image;
  }

  String _messageKey(NIMMessage message) {
    final clientId = message.messageClientId;
    if (clientId != null && clientId.isNotEmpty) {
      return 'c:$clientId';
    }
    final serverId = message.messageServerId;
    if (serverId != null && serverId.isNotEmpty) {
      return 's:$serverId';
    }
    final createTime = message.createTime ?? 0;
    final senderId = message.senderId ?? '';
    return 'f:$senderId:$createTime';
  }

  int _pendingEvaluationLimit(List<ChatMessage> messages) {
    if (messages.isEmpty) {
      return 0;
    }
    final lastSeenKey = _lastSeenMessageKey;
    if (lastSeenKey != null) {
      final lastSeenIndex = messages.indexWhere(
          (element) => _messageKey(element.nimMessage) == lastSeenKey);
      if (lastSeenIndex >= 0) {
        return lastSeenIndex;
      }
    }
    final boundary = _initialUnreadBoundaryIndex;
    if (boundary != null) {
      if (boundary <= 0) {
        return 0;
      }
      return boundary >= messages.length ? messages.length : boundary;
    }
    return messages.length;
  }

  int _calculatePendingMessageCount(List<ChatMessage> messages) {
    if (messages.isEmpty) {
      return 0;
    }
    final limit = _pendingEvaluationLimit(messages);
    if (limit <= 0) {
      return 0;
    }
    var count = 0;
    final currentAccount = IMKitClient.account();
    for (var i = 0; i < limit && i < messages.length; i++) {
      final message = messages[i].nimMessage;
      if (message.senderId == currentAccount) {
        continue;
      }
      final key = _messageKey(message);
      if (_baselineReadMessageKeys.contains(key)) {
        continue;
      }
      if (_sessionReadPendingKeys.contains(key)) {
        continue;
      }
      count++;
    }
    return count;
  }

  Future<void> _loadInitialUnreadCount() async {
    if (widget.anchor != null) {
      if (!mounted) {
        return;
      }
      setState(() {
        _initialUnreadCount = 0;
        _initialUnreadResolved = true;
        _isNearBottom = false;
      });
      return;
    }
    try {
      final conversationId = context.read<ChatViewModel>().conversationId;
      final result = await ConversationRepo.getConversation(conversationId);
      if (!mounted) {
        return;
      }
      // Programmatic jumps (pin/search) may rebase unread baseline before this
      // async query returns. Do not overwrite that newer baseline with stale
      // conversation unread data.
      if (_initialUnreadResolved && _lastSeenMessageKey != null) {
        _logI('skip stale initial unread apply after rebased baseline');
        return;
      }
      final unread = result.data?.unreadCount ?? 0;
      setState(() {
        _initialUnreadCount = unread;
        _initialUnreadResolved = unread <= 0;
      });
      _logI('loaded initial unread count: $unread');
    } catch (error) {
      _logI('load initial unread failed: $error');
      if (!mounted) {
        return;
      }
      setState(() {
        _initialUnreadCount = 0;
        _initialUnreadResolved = true;
      });
    }
  }

  void _updateFirstUnreadFromPending(
      List<ChatMessage> messages, int pendingCount) {
    final clampedPending = pendingCount.clamp(0, messages.length);
    if (clampedPending <= 0) {
      return;
    }
    final key = _messageKey(messages[clampedPending - 1].nimMessage);
    if (_pendingNewMessageCount == clampedPending &&
        _firstUnreadMessageKey == key) {
      return;
    }
    setState(() {
      _sessionReadPendingKeys.clear();
      _pendingNewMessageCount = clampedPending;
      _firstUnreadMessageKey = key;
      _awaitingUserScrollBeforeClearingUnread = true;
      _isFirstUnreadVisible = false;
      _initialUnreadBoundaryIndex =
          _lastSeenMessageKey == null ? clampedPending : null;
      if (_manualSeparatorActive) {
        _manualSeparatorKey = key;
      }
    });
    _notifyPendingNewMessageCount();
    _scheduleFirstUnreadVisibilityCheck();
  }

  void _syncLastSeenIfNeeded(ChatViewModel viewModel) {
    final hasUnreadInitially = (_initialUnreadCount ?? 0) > 0;
    if (!_initialUnreadResolved ||
        _lastSeenMessageKey != null ||
        hasUnreadInitially ||
        _firstUnreadMessageKey != null) {
      return;
    }
    final messages = viewModel.messageList;
    if (messages.isEmpty) {
      return;
    }
    final latestKey = _messageKey(messages.first.nimMessage);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _lastSeenMessageKey = latestKey;
        _pendingNewMessageCount = 0;
        _initialUnreadBoundaryIndex = null;
      });
      _notifyPendingNewMessageCount();
      if (widget.scrollController.hasClients) {
        final atBottom =
            widget.scrollController.position.pixels <= _kAutoScrollThreshold;
        _onNearBottomChanged(atBottom);
      }
    });
  }

  void _maybeHandleInitialUnreadScroll(ChatViewModel viewModel) {
    if (_initialUnreadResolved || widget.anchor != null) {
      return;
    }
    final unread = _initialUnreadCount;
    if (unread == null) {
      return;
    }
    final messages = viewModel.messageList;
    if (messages.isEmpty) {
      return;
    }
    if (unread <= 0) {
      _initialUnreadResolved = true;
      _syncLastSeenIfNeeded(viewModel);
      return;
    }
    final effectiveUnread = unread > messages.length ? messages.length : unread;
    if (effectiveUnread <= 0) {
      _initialUnreadResolved = true;
      _syncLastSeenIfNeeded(viewModel);
      return;
    }
    final targetIndex = effectiveUnread - 1;
    final firstUnreadKey = _messageKey(messages[targetIndex].nimMessage);
    final lastSeenKey = messages.length > effectiveUnread
        ? _messageKey(messages[effectiveUnread].nimMessage)
        : null;
    _initialUnreadResolved = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _firstUnreadMessageKey = firstUnreadKey;
        _lastSeenMessageKey = lastSeenKey;
        _pendingNewMessageCount = effectiveUnread;
        _isNearBottom = false;
        _awaitingUserScrollBeforeClearingUnread = true;
        _newMessageIndicatorDismissed = false;
        _isFirstUnreadVisible = false;
        _initialUnreadBoundaryIndex =
            lastSeenKey == null ? effectiveUnread : null;
        _indicatorAwaitingFirstReceipt = true;
        _manualSeparatorActive = false;
        _manualSeparatorKey = null;
      });
      _notifyPendingNewMessageCount();
      _scheduleFirstUnreadVisibilityCheck();
    });
  }

  bool _isValidServerMessageId(String? serverId) {
    return serverId != null &&
        serverId.isNotEmpty &&
        serverId != '0' &&
        serverId != '-1';
  }

  int _indexOfReply({String? clientId, String? serverId}) {
    final messages = context.read<ChatViewModel>().messageList;
    if (clientId != null && clientId.isNotEmpty) {
      final index = messages.indexWhere((element) =>
          element.nimMessage.messageClientId?.isNotEmpty == true &&
          element.nimMessage.messageClientId == clientId);
      if (index >= 0) {
        return index;
      }
    }
    if (_isValidServerMessageId(serverId)) {
      final index = messages.indexWhere((element) =>
          element.nimMessage.messageServerId?.isNotEmpty == true &&
          element.nimMessage.messageServerId == serverId);
      if (index >= 0) {
        return index;
      }
    }
    return -1;
  }

  void _holdListForReplyJump() {
    _suppressAutoScrollUntil =
        DateTime.now().add(const Duration(milliseconds: 2000));
    if (_isNearBottom && mounted) {
      setState(() {
        _isNearBottom = false;
      });
    }
  }

  Future<NIMMessage?> _loadReplyTarget(NIMMessageRefer refer) async {
    try {
      final byRefer = await NimCore.instance.messageService
          .getMessageListByRefers(messageRefers: [refer]);
      if (byRefer.isSuccess && byRefer.data?.isNotEmpty == true) {
        return byRefer.data!.first;
      }
    } catch (_) {}
    final clientId = refer.messageClientId;
    if (clientId == null || clientId.isEmpty) {
      return null;
    }
    try {
      final byId = await NimCore.instance.messageService
          .getMessageListByIds(messageClientIds: [clientId]);
      if (byId.isSuccess && byId.data?.isNotEmpty == true) {
        return byId.data!.first;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _revealReplyMessage({
    required String? clientId,
    required String? serverId,
    required bool Function() isCurrent,
  }) async {
    if (!isCurrent()) {
      return;
    }
    if (!widget.scrollController.hasClients) {
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!isCurrent() || !widget.scrollController.hasClients) {
      return;
    }
    final first = _indexOfReply(clientId: clientId, serverId: serverId);
    if (first < 0) {
      return;
    }
    await jumpToMessageIndex(first);
    if (!isCurrent() || !widget.scrollController.hasClients) {
      return;
    }
    final second = _indexOfReply(clientId: clientId, serverId: serverId);
    if (second >= 0 && second != first) {
      await jumpToMessageIndex(second);
    }
  }

  Future<void> _scrollToReplyMessage(NIMMessageRefer refer) async {
    final token = ++_replyJumpToken;
    bool isCurrent() => mounted && token == _replyJumpToken;

    final clientId = refer.messageClientId;
    final serverId = refer.messageServerId;
    if ((clientId == null || clientId.isEmpty) &&
        !_isValidServerMessageId(serverId)) {
      return;
    }

    if (_indexOfReply(clientId: clientId, serverId: serverId) >= 0) {
      await _revealReplyMessage(
        clientId: clientId,
        serverId: serverId,
        isCurrent: isCurrent,
      );
      return;
    }

    _anchorNavigationInProgress = true;
    _holdListForReplyJump();
    try {
      final message = await _loadReplyTarget(refer);
      if (!isCurrent() || message == null) {
        return;
      }
      final resolvedClientId = message.messageClientId ?? clientId;
      final resolvedServerId = message.messageServerId ?? serverId;
      if (_indexOfReply(
            clientId: resolvedClientId,
            serverId: resolvedServerId,
          ) <
          0) {
        await context.read<ChatViewModel>().loadMessageWithAnchor(message);
        if (!isCurrent()) {
          return;
        }
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!isCurrent()) {
        return;
      }
      await _revealReplyMessage(
        clientId: resolvedClientId,
        serverId: resolvedServerId,
        isCurrent: isCurrent,
      );
    } finally {
      if (isCurrent()) {
        _anchorNavigationInProgress = false;
        _syncIncomingMessageHoldState(context.read<ChatViewModel>());
      }
    }
  }

  _scrollToAnchor(NIMMessage anchor) {
    _anchorNavigationInProgress = true;
    if (!widget.scrollController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _scrollToAnchor(anchor);
        }
      });
      return;
    }
    final messages = context.read<ChatViewModel>().messageList;
    if (messages.isEmpty) {
      _logI('scrollToAnchor: messageList is empty');
      _anchorNavigationInProgress = false;
      _syncIncomingMessageHoldState(context.read<ChatViewModel>());
      return;
    }

    final String? anchorClientId = anchor.messageClientId;
    final String? anchorServerId = anchor.messageServerId;

    int index = -1;
    if (anchorClientId?.isNotEmpty == true) {
      index = messages.indexWhere((element) =>
          element.nimMessage.messageClientId?.isNotEmpty == true &&
          element.nimMessage.messageClientId == anchorClientId);
    }

    if (index < 0 && anchorServerId?.isNotEmpty == true) {
      final bool isValidServerId =
          anchorServerId != '0' && anchorServerId != '-1';
      if (isValidServerId) {
        index = messages.indexWhere((element) =>
            element.nimMessage.messageServerId?.isNotEmpty == true &&
            element.nimMessage.messageServerId == anchorServerId);
      }
    }

    if (index >= 0) {
      _logI('scrollToAnchor: found anchor index found:$index');
      unawaited(_completeAnchorJump(index));
      return;
    }

    _logI(
        'scrollToAnchor: not found in ${messages.length} items, _findAnchorRemote -->> ');
    if (_anchorLoadInProgress) {
      return;
    }
    _anchorLoadInProgress = true;
    _findAnchorRemote(anchor);
  }

  Future<void> _completeAnchorJump(int index) async {
    try {
      await jumpToMessageIndex(index, rebaseUnreadAfterJump: true);
    } finally {
      if (!mounted) {
        return;
      }
      findAnchor = null;
      _anchorLoadInProgress = false;
      _anchorNavigationInProgress = false;
      _syncIncomingMessageHoldState(context.read<ChatViewModel>());
    }
  }

  Future<void> _animateToBottom() async {
    if (!widget.scrollController.hasClients) {
      return;
    }
    try {
      await widget.scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.ease,
      );
    } catch (_) {
      // ignore failure to animate when the controller is detached
    }
  }

  Future<void> _animateToBottomAndMarkSeen() async {
    await _animateToBottom();
    if (!mounted) {
      return;
    }
    final viewModel = context.read<ChatViewModel>();
    final messages = context.read<ChatViewModel>().messageList;
    final latestKey =
        messages.isNotEmpty ? _messageKey(messages.first.nimMessage) : null;
    setState(() {
      _isNearBottom = true;
      _pendingNewMessageCount = 0;
      _lastSeenMessageKey = latestKey;
      _firstUnreadMessageKey = null;
      _awaitingUserScrollBeforeClearingUnread = false;
      _isFirstUnreadVisible = false;
      _sessionReadPendingKeys.clear();
      _initialUnreadBoundaryIndex = null;
    });
    _notifyPendingNewMessageCount();
    viewModel.updateAllowMarkReadReceipts(true);
  }

  void _onNearBottomChanged(bool atBottom) {
    if (!mounted) {
      return;
    }
    final viewModel = context.read<ChatViewModel>();
    final bool holdingPending = _awaitingUserScrollBeforeClearingUnread &&
        _firstUnreadMessageKey != null &&
        _pendingNewMessageCount > 0;
    if (atBottom && holdingPending) {
      if (_isNearBottom) {
        setState(() {
          _isNearBottom = false;
        });
        _syncIncomingMessageHoldState(viewModel);
      }
      return;
    }
    if (atBottom) {
      final messages = viewModel.messageList;
      var pending = _calculatePendingMessageCount(messages);
      if (_lastSeenMessageKey == null && _firstUnreadMessageKey == null) {
        pending = 0;
      }
      if (_firstUnreadMessageKey != null &&
          !_awaitingUserScrollBeforeClearingUnread &&
          pending > 0) {
        pending = 0;
      }
      final latestKey =
          messages.isNotEmpty ? _messageKey(messages.first.nimMessage) : null;
      final bool holdUnread = _firstUnreadMessageKey != null && pending > 0;
      final bool newNearBottom = holdUnread ? false : true;
      final bool shouldUpdateState = _isNearBottom != newNearBottom ||
          _pendingNewMessageCount != pending ||
          (!holdUnread &&
              (_lastSeenMessageKey != latestKey ||
                  _firstUnreadMessageKey != null));
      if (shouldUpdateState) {
        setState(() {
          _isNearBottom = newNearBottom;
          _pendingNewMessageCount = pending;
          if (!holdUnread) {
            _lastSeenMessageKey = latestKey;
            _firstUnreadMessageKey = null;
            _awaitingUserScrollBeforeClearingUnread = false;
            _isFirstUnreadVisible = false;
            _sessionReadPendingKeys.clear();
            _initialUnreadBoundaryIndex = null;
          }
        });
        _notifyPendingNewMessageCount();
        if (_isNearBottom) {}
      }
      _syncIncomingMessageHoldState(viewModel);
      return;
    }
    if (_isNearBottom) {
      setState(() {
        _isNearBottom = false;
      });
    }
    _syncIncomingMessageHoldState(viewModel);
  }

  bool _isEffectivelyNearBottom() {
    if (_isNearBottom) {
      return true;
    }
    if (!widget.scrollController.hasClients) {
      return false;
    }
    return widget.scrollController.position.pixels <=
        _kIncomingRefreshThreshold;
  }

  void _handleAutoScrollRequest() {
    if (!mounted) {
      return;
    }
    _autoScrollRequestTimer?.cancel();
    _autoScrollRequestTimer = Timer(const Duration(milliseconds: 32), () {
      if (!mounted) {
        return;
      }
      if (_anchorNavigationInProgress || _isAutoScrollSuppressedNow()) {
        _syncIncomingMessageHoldState(context.read<ChatViewModel>());
        return;
      }
      final viewModel = context.read<ChatViewModel>();
      final messages = viewModel.messageList;
      final allowAutoScroll = viewModel.allowMarkReadReceipts;
      final bool isAtBottom = _isEffectivelyNearBottom();
      if (_firstUnreadMessageKey != null) {
        final pending = _calculatePendingMessageCount(messages);
        _updateFirstUnreadFromPending(messages, pending);
        return;
      }
      if (!isAtBottom || !allowAutoScroll) {
        final pending = _calculatePendingMessageCount(messages);
        _updateFirstUnreadFromPending(messages, pending);
        return;
      }
      final hadPending = _pendingNewMessageCount > 0;
      if (hadPending) {
        final pending = _calculatePendingMessageCount(messages);
        if (pending > 0) {
          _updateFirstUnreadFromPending(messages, pending);
          unawaited(widget.scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.ease,
          ));
          return;
        }
      }
      unawaited(_animateToBottomAndMarkSeen());
    });
  }

  ScrollPhysics _buildScrollPhysics() {
    if (_chatScrollObserver.isShrinkWrap) {
      return const NeverScrollableScrollPhysics();
    }
    return ChatObserverClampingScrollPhysics(observer: _chatScrollObserver);
  }

  Future<void> _scrollToFirstUnread({String? overrideKey}) async {
    final key = overrideKey ?? _firstUnreadMessageKey;
    if (key == null) {
      await _animateToBottomAndMarkSeen();
      return;
    }
    final messages = context.read<ChatViewModel>().messageList;
    final targetIndex = messages
        .indexWhere((element) => _messageKey(element.nimMessage) == key);
    if (targetIndex < 0) {
      await _animateToBottomAndMarkSeen();
      return;
    }
    if (!widget.scrollController.hasClients) {
      await _animateToBottomAndMarkSeen();
      return;
    }
    try {
      await widget.scrollController.scrollToIndex(targetIndex,
          preferPosition: AutoScrollPosition.middle);
      await widget.scrollController.highlight(targetIndex);
    } catch (_) {}
    if (mounted && !_newMessageIndicatorDismissed) {
      setState(() {
        _newMessageIndicatorDismissed = true;
      });
    }
  }

  bool _handleUserScrollNotification(UserScrollNotification notification) {
    if (!mounted || notification.direction == ScrollDirection.idle) {
      return false;
    }
    var changed = false;
    if (_awaitingUserScrollBeforeClearingUnread) {
      _awaitingUserScrollBeforeClearingUnread = false;
      changed = true;
    }
    if (_manualSeparatorActive) {
      _manualSeparatorActive = false;
      _manualSeparatorKey = null;
      changed = true;
    }
    if (changed) {
      setState(() {});
    }
    return false;
  }

  Future<void> _onNewMessageIndicatorTap() async {
    final manualKey = _firstUnreadMessageKey;
    final messages = context.read<ChatViewModel>().messageList;
    final latestKey =
        messages.isNotEmpty ? _messageKey(messages.first.nimMessage) : null;
    if (mounted) {
      setState(() {
        _pendingNewMessageCount = 0;
        _lastSeenMessageKey = latestKey;
        _firstUnreadMessageKey = null;
        _awaitingUserScrollBeforeClearingUnread = false;
        _isFirstUnreadVisible = false;
        _newMessageIndicatorDismissed = true;
        _sessionReadPendingKeys.clear();
        _initialUnreadBoundaryIndex = null;
        _indicatorAwaitingFirstReceipt = false;
        if (manualKey != null) {
          _manualSeparatorKey = manualKey;
          _manualSeparatorActive = true;
        } else {
          _manualSeparatorKey = null;
          _manualSeparatorActive = false;
        }
      });
    }
    _notifyPendingNewMessageCount();
    await _scrollToFirstUnread(overrideKey: manualKey);
  }

  Widget _buildNewMessageIndicator(BuildContext context) {
    final theme = Theme.of(context);
    const background = Colors.white;
    const arrowColor = Color(0xFF1677FF);
    const textColor = Colors.black;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _onNewMessageIndicatorTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: Color(0x26000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.arrow_upward, size: 16, color: arrowColor),
              const SizedBox(width: 6),
              Text(
                S
                    .of(context)
                    .pendingNewMessageCountTips(_pendingNewMessageCount),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnreadSeparator(BuildContext context, {Key? key}) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.labelMedium?.copyWith(
      color: const Color(0xFFE5E6EB),
      fontWeight: FontWeight.w600,
    );
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1,
              color: const Color(0xFFE5E6EB),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(S.of(context).chatNewMessagesBelow, style: textStyle),
          ),
          Expanded(
            child: Container(
              height: 1,
              color: const Color(0xFFE5E6EB),
            ),
          ),
        ],
      ),
    );
  }

  bool _onMessageCollect(ChatMessage message) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageCollect != null &&
        customActions!.onMessageCollect!(message)) {
      return true;
    }
    unawaited(_collectMessageWithMeta(message));
    return true;
  }

  Future<void> _collectMessageWithMeta(ChatMessage message) async {
    final viewModel = context.read<ChatViewModel>();
    final result = await ChatMessageRepo.addCollectMessage(
      message.nimMessage,
      conversationName: viewModel.chatTitle,
      senderName: message.getNickName(),
      avatar: message.fromUser?.avatar,
    );
    if (!mounted) {
      return;
    }
    if (result.isSuccess) {
      ChatToast.toast(S.of().chatMessageCollectSuccess);
    } else if (result.code == ChatMessage.CollectionMessageLimit) {
      ChatToast.toast(S.of().chatMessageCollectedLimit);
    } else {
      ChatToast.toast(result.errorDetails ?? S.of().chatMessageNonsupport);
    }
  }

  bool _onMessageQuickReaction(ChatMessage message, String emoji) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageQuickReaction != null &&
        customActions!.onMessageQuickReaction!(message, emoji)) {
      return true;
    }
    unawaited(_handleQuickReaction(message, emoji));
    return true;
  }

  Future<void> _handleQuickReaction(ChatMessage message, String emoji) async {
    final accountId = getIt<IMLoginService>().userInfo?.accountId;
    if (accountId == null || accountId.isEmpty) {
      _logI('quick reaction skipped: accountId unavailable');
      return;
    }
    final emojis = _resolveQuickReactionEmojis();
    final emojiIndex = emojis.indexOf(emoji);
    if (emojiIndex < 0) {
      _logI('quick reaction emoji "$emoji" not recognized');
      return;
    }
    final quickCommentIndex = emojiIndex + 1;

    try {
      final quickCommentResult = await NimCore.instance.messageService
          .getQuickCommentList(messages: [message.nimMessage]);
      List<NIMMessageQuickComment> commentList = const [];
      final mappedComments = quickCommentResult.data;
      if (mappedComments != null && mappedComments.isNotEmpty) {
        for (final entry in mappedComments.entries) {
          final list = entry.value;
          if (list != null) {
            commentList = list;
            break;
          }
        }
      }

      final hasExisting = commentList.any((comment) =>
          comment.index == quickCommentIndex &&
          comment.operatorId == accountId);

      if (hasExisting) {
        final refer = NIMMessageRefer(
          senderId: message.nimMessage.senderId,
          receiverId: message.nimMessage.receiverId,
          messageClientId: message.nimMessage.messageClientId,
          messageServerId: message.nimMessage.messageServerId,
          conversationType: message.nimMessage.conversationType,
          conversationId: message.nimMessage.conversationId,
          createTime: message.nimMessage.createTime,
        );
        final removeResult = await NimCore.instance.messageService
            .removeQuickComment(messageRefer: refer, index: quickCommentIndex);
        if (!removeResult.isSuccess) {
          final error = ErrorCode.message(
            removeResult.code,
            locale: CommonUIDefaultLanguage.commonDefaultLanguage,
          );
          ChatToast.toast(error);
        }
        return;
      }

      final addResult = await NimCore.instance.messageService.addQuickComment(
          message: message.nimMessage, index: quickCommentIndex);
      if (!addResult.isSuccess) {
        final error = ErrorCode.message(
          addResult.code,
          locale: CommonUIDefaultLanguage.commonDefaultLanguage,
        );
        ChatToast.toast(error);
      }
    } catch (error) {
      _logI('quick reaction failed: $error');
      Alog.e(
        tag: 'ChatKit',
        moduleName: 'ChatKitMessageList',
        content: 'quick reaction failed: $error',
      );
      ChatToast.toast(error.toString());
    }
  }

  List<String> _resolveQuickReactionEmojis() {
    final override = widget.chatUIConfig?.quickReactionEmojis;
    final global = ChatKitClient.instance.chatUIConfig.quickReactionEmojis;
    final source =
        override ?? global ?? ChatKitMessagePopMenu.defaultQuickReactionEmojis;
    return source
        .where((element) => element.trim().isNotEmpty)
        .toList(growable: false);
  }

  bool _onMessageReply(ChatMessage message) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageReply != null &&
        customActions!.onMessageReply!(message)) {
      return true;
    }
    context.read<ChatViewModel>().replyMessage = message;
    return true;
  }

  bool _onMessageEdit(ChatMessage message) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageEdit != null &&
        customActions!.onMessageEdit!(message)) {
      return true;
    }
    context.read<ChatViewModel>().startEditingMessage(message);
    return true;
  }

  bool _onMessageForward(ChatMessage message) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageForward != null &&
        customActions!.onMessageForward!(message)) {
      return true;
    }
    // 转发
    var sessionName = context.read<ChatViewModel>().chatTitle;
    ChatMessageHelper.showForwardSelector(context, (conversationId,
        {String? postScript, bool? isLastUser}) {
      context.read<ChatViewModel>().forwardMessage(
          message.nimMessage, conversationId,
          postScript: postScript);
    }, sessionName: sessionName);

    return true;
  }

  bool _onMessagePin(ChatMessage message, bool isCancel) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessagePin != null &&
        customActions!.onMessagePin!(message, isCancel)) {
      return true;
    }
    if (isCancel) {
      context.read<ChatViewModel>().removeMessagePin(message.nimMessage);
    } else {
      context
          .read<ChatViewModel>()
          .addMessagePin(message.nimMessage)
          .then((result) {
        if (result.code == ChatMessageRepo.errorPINLimited) {
          ChatToast.toast(S.of(context).chatMessagePinLimitTips);
        }
      });
    }
    return true;
  }

  bool _onMessageMultiSelect(ChatMessage message) {
    context.read<ChatViewModel>().isMultiSelected = true;
    context.read<ChatViewModel>().addSelectedMessage(message.nimMessage);
    hideKeyboard();
    return true;
  }

  bool _onMessageDelete(ChatMessage message) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageDelete != null &&
        customActions!.onMessageDelete!(message)) {
      return true;
    }
    showCommonDialog(
            context: context,
            title: S.of().chatMessageActionDelete,
            content: S.of().chatMessageDeleteConfirm)
        .then((value) => {
              if (value ?? false)
                context.read<ChatViewModel>().deleteMessage(message)
            });
    return true;
  }

  void _resendMessage(ChatMessage message) {
    context.read<ChatViewModel>().resendFailedMessage(message);
  }

  bool _onVoicePlayModelChange(bool isVoiceFromSpeaker) {
    var customActions = widget.popMenuAction;
    if (customActions?.onVoiceSpeakerSwitch != null &&
        customActions!.onVoiceSpeakerSwitch!(isVoiceFromSpeaker)) {
      return true;
    }
    if (isVoiceFromSpeaker) {
      ChatToast.toast(S.of().chatVoiceFromSpeakerTips);
    } else {
      ChatToast.toast(S.of().chatVoiceFromEarSpeakerTips);
    }
    context.read<ChatViewModel>().updateVoicePlayModel(isVoiceFromSpeaker);
    return true;
  }

  bool _onMessageRevoke(ChatMessage message) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageRevoke != null &&
        customActions!.onMessageRevoke!(message)) {
      return true;
    }
    showCommonDialog(
            context: context,
            title: S.of().chatMessageActionRevoke,
            content: S.of().chatMessageRevokeConfirm)
        .then((value) => {
              if (value ?? false)
                context
                    .read<ChatViewModel>()
                    .revokeMessage(message)
                    .then((value) {
                  if (!value.isSuccess) {
                    if (value.code == ChatMessageRepo.errorRevokeTimeout) {
                      ChatToast.toast(S.of().chatMessageRevokeOverTime);
                    } else {
                      ChatToast.toast(S.of().chatMessageRevokeFailed);
                    }
                  }
                })
            });
    return true;
  }

  bool _onMessageReadStatus(ChatMessage message) {
    var customActions = widget.popMenuAction;
    if (customActions?.onMessageReadStatus != null &&
        customActions!.onMessageReadStatus!(message)) {
      return true;
    }
    if (message.nimMessage.conversationType == NIMConversationType.team) {
      if (Platform.isIOS) {
        // TODO IOS解除屏蔽
        NavigationHelper.pushPage(context, (context) {
          return ChatMessageAckPage(
            message: message.nimMessage,
            ackInfo: null,
          );
        });
      } else {
        ChatMessageRepo.fetchTeamMessageReceiptDetail(message.nimMessage)
            .then((receiptDetail) {
          if (!mounted) {
            return;
          }
          if (receiptDetail != null) {
            message.ackCount = receiptDetail.readReceipt?.readCount;
            message.unAckCount = receiptDetail.readReceipt?.unreadCount;
          }
          NavigationHelper.pushPage(context, (context) {
            return ChatMessageAckPage(
              message: message.nimMessage,
              ackInfo: receiptDetail,
            );
          });
        });
      }
      return true;
    }
    if (message.nimMessage.conversationType == NIMConversationType.p2p) {
      final receiptTime = context.read<ChatViewModel>().receiptTime;
      final createTime = message.nimMessage.createTime ?? 0;
      final hasSeen = receiptTime >= createTime;
      final display = hasSeen
          ? S.of(context).chatMessagePopSeen('1')
          : S.of(context).chatMessagePopUnseen('1');
      ChatToast.toast(display);
      return true;
    }
    return false;
  }

  bool _onMessageTranslate(ChatMessage message) {
    if (message.nimMessage.messageType != NIMMessageType.text) {
      return false;
    }
    final viewModel = context.read<ChatViewModel>();
    void _triggerTranslate(String language) async {
      await viewModel.setConversationTranslateLanguage(language);

      await viewModel.translateMessage(message, language);
    }

    final String? language = viewModel.conversationTranslateLanguage;
    if (language == null || language.isEmpty) {
      _pickTranslateLanguage(viewModel.translateLanguageOptions, language)
          .then((value) {
        if (value != null && value.isNotEmpty) {
          _triggerTranslate(value);
        }
      });
    } else {
      _triggerTranslate(language);
    }
    return true;
  }

  bool _onMessageCancelTranslate(ChatMessage message) {
    final viewModel = context.read<ChatViewModel>();
    viewModel.cancelMessageTranslation(message);
    return true;
  }

  bool _onMessageVoiceToText(ChatMessage message) {
    final customActions = widget.popMenuAction;
    if (customActions?.onMessageVoiceToText != null &&
        customActions!.onMessageVoiceToText!(message)) {
      return true;
    }
    unawaited(_handleMessageVoiceToText(message));
    return true;
  }

  bool _onMessageCancelVoiceToText(ChatMessage message) {
    final customActions = widget.popMenuAction;
    if (customActions?.onMessageCancelVoiceToText != null &&
        customActions!.onMessageCancelVoiceToText!(message)) {
      return true;
    }
    unawaited(_updateAudioToTextLocalExtension(message, visible: false));
    return true;
  }

  Future<void> _handleMessageVoiceToText(ChatMessage message) async {
    if (message.nimMessage.messageType != NIMMessageType.audio) {
      return;
    }
    final cachedText = _getAudioToTextCache(message);
    if (cachedText != null && cachedText.isNotEmpty) {
      await _updateAudioToTextLocalExtension(message, visible: true);
      return;
    }

    final attachment = message.nimMessage.attachment;
    if (attachment is! NIMMessageAudioAttachment) {
      return;
    }

    String? voicePath = attachment.path;
    if (voicePath?.isNotEmpty == true && !File(voicePath!).existsSync()) {
      voicePath = null;
    }
    final voiceUrl = attachment.url;
    if (voicePath?.isNotEmpty != true && voiceUrl?.isNotEmpty != true) {
      ChatToast.toast(S.of(context).translateFailed);
      return;
    }

    final params = NIMVoiceToTextParams(
      voicePath: voicePath,
      voiceUrl: voiceUrl,
      mimeType: attachment.ext,
      duration: attachment.duration,
      sceneName: attachment.sceneName,
    );
    final result = await NimCore.instance.messageService.voiceToText(
      params: params,
    );
    if (!mounted) {
      return;
    }

    final text = result.data?.trim();
    if (result.isSuccess && text?.isNotEmpty == true) {
      await _updateAudioToTextLocalExtension(
        message,
        text: text,
        visible: true,
      );
      return;
    }

    final error = ErrorCode.message(
      result.code,
      locale: CommonUIDefaultLanguage.commonDefaultLanguage,
    );
    ChatToast.toast(error.isEmpty ? S.of(context).translateFailed : error);
  }

  Map<String, dynamic> _decodeLocalExtension(String? extension) {
    if (extension?.isNotEmpty != true) {
      return <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(extension!);
      if (decoded is! Map) {
        return <String, dynamic>{};
      }
      final map = <String, dynamic>{};
      decoded.forEach((key, value) {
        map[key.toString()] = value;
      });
      return map;
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  String? _getAudioToTextCache(ChatMessage message) {
    final extension = _decodeLocalExtension(message.nimMessage.localExtension);
    final data = extension[_audioToTextExtensionKey];
    if (data is! Map) {
      return null;
    }
    final text = data[_audioToTextTextKey]?.toString();
    if (text == null || text.trim().isEmpty) {
      return null;
    }
    return text.trim();
  }

  Future<void> _updateAudioToTextLocalExtension(
    ChatMessage message, {
    String? text,
    required bool visible,
  }) async {
    final extension = _decodeLocalExtension(message.nimMessage.localExtension);
    final current = extension[_audioToTextExtensionKey];
    final audioToText = <String, dynamic>{};
    if (current is Map) {
      current.forEach((key, value) {
        audioToText[key.toString()] = value;
      });
    }
    if (text != null && text.isNotEmpty) {
      audioToText[_audioToTextTextKey] = text;
    }
    audioToText[_audioToTextVisibleKey] = visible;
    extension[_audioToTextExtensionKey] = audioToText;

    final encoded = jsonEncode(extension);
    final result =
        await NimCore.instance.messageService.updateMessageLocalExtension(
      message: message.nimMessage,
      localExtension: encoded,
    );
    if (!mounted) {
      return;
    }
    if (!result.isSuccess) {
      final error = ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
      ChatToast.toast(error);
      return;
    }
    message.nimMessage.localExtension = encoded;
    setState(() {});
  }

  Future<String?> _pickTranslateLanguage(
      List<String> languages, String? selectedLanguage) async {
    return showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        final title = S.of(context).chatTranslateLanguageTitle;
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.55,
            child: Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          S.of(context).messageCancel,
                          style: const TextStyle(
                              fontSize: 16, color: Color(0xFF666666)),
                        ),
                      ),
                      Text(
                        title,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF333333)),
                      ),
                      const SizedBox(width: 64),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    itemCount: languages.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final language = languages[index];
                      final bool isSelected = language == selectedLanguage;
                      return ListTile(
                        title: Text(
                          language,
                          style: const TextStyle(
                              fontSize: 15,
                              color: Color(0xFF333333),
                              fontWeight: FontWeight.w500),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check, color: Colors.green)
                            : null,
                        onTap: () {
                          Navigator.pop(context, language);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  _findAnchorRemote(NIMMessage anchor) {
    unawaited(_loadAnchorWindowAndScroll(anchor));
  }

  Future<void> _loadAnchorWindowAndScroll(NIMMessage anchor) async {
    try {
      await context.read<ChatViewModel>().loadMessageWithAnchor(anchor);
    } finally {
      _anchorLoadInProgress = false;
    }
    if (!mounted || findAnchor == null) {
      if (mounted) {
        _anchorNavigationInProgress = false;
        _syncIncomingMessageHoldState(context.read<ChatViewModel>());
      }
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && findAnchor != null) {
        _scrollToAnchor(anchor);
      }
    });
  }

  _loadMore() async {
    // load old
    if (context.read<ChatViewModel>().messageList.isNotEmpty &&
        context.read<ChatViewModel>().hasMoreForwardMessages &&
        !context.read<ChatViewModel>().isLoading) {
      Alog.d(
          tag: 'ChatKit',
          moduleName: 'ChatKitMessageList',
          content: '_loadMore -->>');
      context.read<ChatViewModel>().fetchMoreMessage(NIMQueryDirection.desc);
    }
  }

  _loadNewer() {
    // load old
    if (context.read<ChatViewModel>().messageList.isNotEmpty &&
        context.read<ChatViewModel>().hasMoreNewerMessages &&
        !context.read<ChatViewModel>().isLoading) {
      Alog.d(
          tag: 'ChatKit',
          moduleName: 'ChatKitMessageList',
          content: '_loadNewer -->>');
      context.read<ChatViewModel>().fetchMoreMessage(NIMQueryDirection.asc);
    }
  }

  PopMenuAction getDefaultPopMenuActions(PopMenuAction? customActions) {
    PopMenuAction actions = PopMenuAction();
    actions.onMessageCopy = _onMessageCopy;
    actions.onMessageCopyData = _onMessageCopyData;
    actions.onMessageCopyText = _onMessageCopyText;
    actions.onMessageCopyMoneyAnalysis = _onMessageCopyMoneyAnalysis;
    actions.onMessageSave = _onMessageSave;
    actions.onMessageReply = _onMessageReply;
    actions.onMessageEdit = _onMessageEdit;
    actions.onMessageCollect = _onMessageCollect;
    actions.onMessageForward = _onMessageForward;
    actions.onMessagePin = _onMessagePin;
    actions.onMessageMultiSelect = _onMessageMultiSelect;
    actions.onMessageDelete = _onMessageDelete;
    actions.onMessageRevoke = _onMessageRevoke;
    actions.onVoiceSpeakerSwitch = _onVoicePlayModelChange;
    actions.onMessageReadStatus = _onMessageReadStatus;
    actions.onMessageQuickReaction = _onMessageQuickReaction;
    actions.onMessageTranslate = _onMessageTranslate;
    actions.onMessageCancelTranslate = _onMessageCancelTranslate;
    actions.onMessageVoiceToText = _onMessageVoiceToText;
    actions.onMessageCancelVoiceToText = _onMessageCancelVoiceToText;
    return actions;
  }

  @override
  void didPushNext() {
    isInCurrentPage = false;
    super.didPushNext();
  }

  @override
  void didPopNext() {
    setState(() {
      isInCurrentPage = true;
    });
    super.didPopNext();
  }

  @override
  void initState() {
    super.initState();
    _seenResetVersion = widget.resetVersion;
    _seenRebaseVersion = widget.rebaseVersion;
    findAnchor = widget.anchor;
    context.read<ChatViewModel>().updateAllowMarkReadReceipts(true);
    Future.delayed(Duration.zero, () {
      IMKitRouter.instance.routeObserver
          .subscribe(this, ModalRoute.of(context)!);
    });
    _initScrollObserver();
    _initScrollController();
    final override = widget.initialUnreadOverride;
    if (override != null) {
      _initialUnreadCount = override;
      _initialUnreadResolved = override <= 0;
    } else {
      Future.microtask(() {
        if (!mounted) {
          return;
        }
        _loadInitialUnreadCount();
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _notifyPendingNewMessageCount();
    });
  }

  @override
  void didUpdateWidget(covariant ChatKitMessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextAnchor = widget.anchor;
    final oldAnchor = oldWidget.anchor;
    final bool anchorChanged = !_isSameAnchorMessage(oldAnchor, nextAnchor);
    final bool shouldConsumeAnchor = nextAnchor != null && anchorChanged;
    if (shouldConsumeAnchor) {
      findAnchor = nextAnchor;
      _anchorLoadInProgress = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || findAnchor == null) {
          return;
        }
        _scrollToAnchor(findAnchor!);
      });
    }
    if (widget.rebaseVersion != _seenRebaseVersion) {
      _seenRebaseVersion = widget.rebaseVersion;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        rebaseUnreadBaseline();
      });
    }
  }

  bool _isSameAnchorMessage(NIMMessage? left, NIMMessage? right) {
    if (left == null && right == null) {
      return true;
    }
    if (left == null || right == null) {
      return false;
    }

    final leftClientId = left.messageClientId;
    final rightClientId = right.messageClientId;
    if (leftClientId?.isNotEmpty == true && rightClientId?.isNotEmpty == true) {
      return leftClientId == rightClientId;
    }

    final leftServerId = left.messageServerId;
    final rightServerId = right.messageServerId;
    final bool leftServerValid = leftServerId?.isNotEmpty == true &&
        leftServerId != '0' &&
        leftServerId != '-1';
    final bool rightServerValid = rightServerId?.isNotEmpty == true &&
        rightServerId != '0' &&
        rightServerId != '-1';
    if (leftServerValid && rightServerValid) {
      return leftServerId == rightServerId;
    }

    return left.createTime == right.createTime &&
        left.senderId == right.senderId;
  }

  ChatViewModel? _attachedViewModel;

  void _scheduleInitialScrollStateSync({int attempts = 0}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (!widget.scrollController.hasClients) {
        if (attempts < 12) {
          _scheduleInitialScrollStateSync(attempts: attempts + 1);
        }
        return;
      }
      final position = widget.scrollController.position;
      final atBottom = position.pixels <= _kAutoScrollThreshold;
      _onNearBottomChanged(atBottom);
    });
  }

  _initScrollController() {
    _scrollListener = () {
      if (!mounted || !widget.scrollController.hasClients) {
        return;
      }
      final position = widget.scrollController.position;
      final atBottom = position.pixels <= _kAutoScrollThreshold;
      _onNearBottomChanged(atBottom);
      if (position.pixels >= position.maxScrollExtent) {
        _logI('scrollController -->> load more');
        _loadMore();
      } else if (position.pixels <= 0) {
        _loadNewer();
      }
      _scheduleFirstUnreadVisibilityCheck();
    };
    widget.scrollController.addListener(_scrollListener!);
    _attachedViewModel = context.read<ChatViewModel>()
      ..scrollToEnd = _handleAutoScrollRequest
      ..onMessageListWillChange = _handleMessageListWillChange
      ..onPendingIncomingMessageCountChanged =
          _handleFrozenIncomingMessageCountChanged;
    _syncIncomingMessageHoldState(_attachedViewModel!);
    _scheduleInitialScrollStateSync();
  }

  @override
  void dispose() {
    if (_scrollListener != null) {
      widget.scrollController.removeListener(_scrollListener!);
    }
    _autoScrollRequestTimer?.cancel();
    _attachedViewModel?.scrollToEnd = null;
    _attachedViewModel?.onMessageListWillChange = null;
    _attachedViewModel?.onPendingIncomingMessageCountChanged = null;
    IMKitRouter.instance.routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _applyResetIfNeeded();
    if (_pendingResetJump && widget.scrollController.hasClients) {
      _pendingResetJump = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.scrollController.hasClients) {
          try {
            widget.scrollController.jumpTo(0);
          } catch (_) {}
        }
      });
    }
    if (findAnchor != null) {
      _logI('build, try scroll to anchor:${findAnchor?.text}');
      _scrollToAnchor(findAnchor!);
    }

    return Consumer<ChatViewModel>(builder: (cnt, chatViewModel, child) {
      _maybeHandleInitialUnreadScroll(chatViewModel);
      _syncLastSeenIfNeeded(chatViewModel);
      _scheduleShrinkWrapEvaluation();

      // Make a snapshot to avoid length changes during this build frame causing range errors.
      final messagesSnapshot =
          List<ChatMessage>.from(chatViewModel.messageList);

      if (messagesSnapshot.isEmpty) {
        return const SizedBox.shrink();
      }

      ///message list
      final shouldShowNewMessageIndicator = _pendingNewMessageCount > 0 &&
          !_newMessageIndicatorDismissed &&
          _firstUnreadMessageKey != null &&
          !_indicatorAwaitingFirstReceipt &&
          (!_isFirstUnreadVisible || _awaitingUserScrollBeforeClearingUnread);
      return Container(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: SizeCacheWidget(
                child: NotificationListener<UserScrollNotification>(
                  onNotification: _handleUserScrollNotification,
                  child: ListViewObserver(
                    controller: _observerController,
                    onObserve: (result) {
                      final visible = result.displayingChildModelList
                          .map((e) => e.index)
                          .toList();
                      widget.onVisibleIndicesChanged?.call(visible);
                    },
                    child: ListView.builder(
                      controller: widget.scrollController,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      addAutomaticKeepAlives: true,
                      shrinkWrap: _chatScrollObserver.isShrinkWrap,
                      reverse: true,
                      physics: _buildScrollPhysics(),
                      findChildIndexCallback: (key) {
                        if (key is ValueKey<String>) {
                          final target = key.value;
                          if (target.isNotEmpty) {
                            final index = messagesSnapshot.indexWhere(
                                (element) =>
                                    _messageKey(element.nimMessage) == target);
                            if (index >= 0) {
                              return index;
                            }
                          }
                        }
                        return null;
                      },
                      itemCount: messagesSnapshot.length,
                      itemBuilder: (context, index) {
                        try {
                          if (index < 0 || index >= messagesSnapshot.length) {
                            return const SizedBox.shrink();
                          }
                          final message = messagesSnapshot[index];
                          final lastMessage =
                              index < messagesSnapshot.length - 1
                                  ? messagesSnapshot[index + 1]
                                  : null;
                          final messageKeyValue =
                              _messageKey(message.nimMessage);
                          final isFirstUnread =
                              _firstUnreadMessageKey != null &&
                                  _firstUnreadMessageKey == messageKeyValue;
                          final showManualSeparator = _manualSeparatorActive &&
                              _manualSeparatorKey == messageKeyValue;
                          return AutoScrollTag(
                            controller: widget.scrollController,
                            index: index,
                            key: ValueKey(messageKeyValue),
                            highlightColor: Colors.transparent,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isFirstUnread)
                                  _buildUnreadSeparator(context,
                                      key: _firstUnreadSeparatorKey),
                                if (!isFirstUnread && showManualSeparator)
                                  _buildUnreadSeparator(context,
                                      key: _manualSeparatorWidgetKey),
                                ChatKitMessageItem(
                                  key: ValueKey(messageKeyValue),
                                  chatMessage: message,
                                  messageBuilder: widget.messageBuilder,
                                  lastMessage: lastMessage,
                                  popMenuAction: getDefaultPopMenuActions(
                                      widget.popMenuAction),
                                  scrollToIndex: _scrollToReplyMessage,
                                  onTapFailedMessage: _resendMessage,
                                  onTapAvatar: widget.onTapAvatar,
                                  onAvatarLongPress: widget.onAvatarLongPress,
                                  chatUIConfig: widget.chatUIConfig,
                                  teamInfo: widget.teamInfo,
                                  onMessageItemClick: widget.onMessageItemClick,
                                  onMessageItemLongClick:
                                      widget.onMessageItemLongClick,
                                  onMessageVisible: _handleMessageVisible,
                                ),
                              ],
                            ),
                          );
                        } catch (_) {
                          return const SizedBox.shrink();
                        }
                      },
                    ),
                  ),
                ),
              ),
            ),
            if (shouldShowNewMessageIndicator)
              Positioned(
                top: 16,
                right: 16,
                child: _buildNewMessageIndicator(context),
              ),
          ],
        ),
      );
    });
    // List messageList = widget.messageList;
  }
}
