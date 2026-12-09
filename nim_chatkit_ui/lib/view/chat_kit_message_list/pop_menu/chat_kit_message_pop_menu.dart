import 'package:common/common.dart';
// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:common/avatar.dart';
import 'package:common/global.dart';
import 'package:common/user_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit/message/message_helper.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/pop_menu/chat_kit_pop_actions.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:provider/provider.dart';

import '../../../chat_kit_client.dart';
import '../../../helper/chat_message_helper.dart';
import '../../../helper/image_message_caption.dart';
import '../../../helper/navigation_helper.dart';
import '../../../model/red_packet_claim_tip.dart';
import '../../../view_model/chat_view_model.dart';
import 'chat_kit_super_tooltip.dart';
import 'chat_message_preview.dart';

class ChatKitMessagePopMenu {
  static const String _kExtensionForbidRecallKey = 'yxForbidMemberRecall';
  static const String copyMessageId = 'copyMessage';
  static const String copyMessageDataId = 'copyMessageData';
  static const String copyMessageTextId = 'copyMessageText';
  static const String copyMoneyAnalysisDataId = 'copyMoneyAnalysisData';
  static const String saveMessageId = 'saveMessage';
  static const String replyMessageId = 'replyMessage';
  static const String editMessageId = 'editMessage';
  static const String collectMessageId = 'collectMessage';
  static const String forwardMessageId = 'forwardMessage';
  static const String pinMessageId = 'pinMessage';
  static const String cancelPinMessageId = 'cancelPinMessage';
  static const String multiSelectId = 'multiSelect';
  static const String deleteMessageId = 'deleteMessage';
  static const String revokeMessageId = 'revokeMessage';
  static const String speakerMessageId = 'speakerMessage';
  static const String readStatusId = 'readStatus';
  static const String translateMessageId = 'translateMessage';
  static const String cancelTranslateMessageId = 'cancelTranslateMessage';
  static const String voiceToTextMessageId = 'voiceToTextMessage';
  static const String cancelVoiceToTextMessageId = 'cancelVoiceToTextMessage';
  static const String locateMessageId = 'locateMessage';
  static const String _kAudioToTextExtensionKey = 'nimAudioToText';
  static const String _kAudioToTextVisibleKey = 'visible';

  static String heroTagForMessage(ChatMessage message) {
    final nimMessage = message.nimMessage;
    final String key = nimMessage.messageClientId ??
        nimMessage.messageServerId ??
        '${nimMessage.hashCode}';
    return 'chat_message_pop_menu_$key';
  }

  static RectTween _heroRectTween(Rect? begin, Rect? end) {
    return MaterialRectArcTween(begin: begin, end: end);
  }

  static const List<String> _kDefaultQuickReactions = [
    '❤️',
    '👍',
    '🔥',
  ];

  static const List<String> defaultQuickReactionEmojis =
      _kDefaultQuickReactions;

  static const double _kReadAvatarSize = 24;
  static const double _kReadAvatarOverlap = _kReadAvatarSize / 1.3;
  static const double _kReadMemberRowHeight = 44;
  BuildContext context;

  ChatMessage message;

  PopMenuAction? popMenuAction;

  ChatUIConfig? chatUIConfig;

  final double? desktopMenuYOffset;

  bool isVoiceFromSpeaker = true;
  Rect? _targetRect;
  TooltipDirection _popupDirection = TooltipDirection.up;
  _MessageActionRoute? _route;
  late final String heroTag = heroTagForMessage(message);

  Future<List<_ReadAvatarInfo>>? _teamReadAvatarsFuture;
  final ValueNotifier<bool> _showReadDetail = ValueNotifier<bool>(false);
  final ValueNotifier<_ReadMembersViewState> _readMembersState =
      ValueNotifier<_ReadMembersViewState>(const _ReadMembersViewState());
  bool _notifierDisposed = false;

  ChatKitMessagePopMenu(this.message, this.isVoiceFromSpeaker, this.context,
      {this.popMenuAction,
      this.chatUIConfig,
      this.desktopMenuYOffset,
      Rect? initialRect}) {
    _targetRect = initialRect ?? _calculateTargetRect(context);
    _popupDirection = _resolvePopupDirection(context, _targetRect!);
  }

  Widget _getTooltipAction(
      BuildContext context, ChatUIConfig? config, ChatMessage message) {
    final isAiMessage = ChatMessageHelper.isReceivedMessageFromAi(
      message.nimMessage,
    );
    final bool isSelfMessage =
        !isAiMessage && (message.nimMessage.isSelf == true);
    final alignment =
        isSelfMessage ? Alignment.centerRight : Alignment.centerLeft;
    const double horizontalInset = 12;
    final bool isDesktop = NavigationHelper.isDesktop;

    final quickReactionRow = _buildQuickReactionRow(context, config, message);
    final actionItems = _buildLongPressTipItem(context, config, message);
    final quickReactionSection = quickReactionRow == null
        ? null
        : Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: horizontalInset,
              vertical: 4,
            ),
            child: Align(
              alignment: alignment,
              child: quickReactionRow,
            ),
          );
    Widget? messagePreviewSection;
    if (!isDesktop) {
      messagePreviewSection = _buildMessagePreviewSection(
        context,
        config,
        message,
        alignment: alignment,
        horizontalInset: horizontalInset,
      );
    }

    final readStatusItem = _buildReadStatusItem(
      context,
      config,
      message,
      hasActions: actionItems.isNotEmpty,
    );
    final operationSection = _buildOperationSection(
      actionItems,
      message,
      readStatus: readStatusItem,
      hasQuickSection: quickReactionSection != null,
      alignment: alignment,
      horizontalInset: horizontalInset,
    );

    final children = <Widget>[];

    if (quickReactionSection != null) {
      children.add(quickReactionSection);
      children.add(const SizedBox(height: 12));
    }

    if (messagePreviewSection != null) {
      children.add(messagePreviewSection);
    }

    if (operationSection != null) {
      if (children.isNotEmpty && children.last is! SizedBox) {
        children.add(const SizedBox(height: 12));
      }
      children.add(operationSection);
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Rect _calculateTargetRect(BuildContext context) {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return Rect.zero;
    }
    final offset = renderBox.localToGlobal(Offset.zero);
    return Rect.fromLTWH(
        offset.dx, offset.dy, renderBox.size.width, renderBox.size.height);
  }

  TooltipDirection _resolvePopupDirection(
      BuildContext context, Rect targetRect) {
    final mediaQuery = MediaQuery.of(context);
    final double availableAbove = targetRect.top - mediaQuery.padding.top;
    final double availableBelow =
        mediaQuery.size.height - mediaQuery.padding.bottom - targetRect.bottom;
    if (availableBelow >= availableAbove) {
      return TooltipDirection.down;
    }
    return TooltipDirection.up;
  }

  Widget? _buildOperationSection(List<Widget> actionItems, ChatMessage message,
      {Widget? readStatus,
      bool hasQuickSection = false,
      required Alignment alignment,
      required double horizontalInset}) {
    if (actionItems.isEmpty && readStatus == null) {
      return null;
    }
    Widget wrap(Widget child) {
      return Align(
        alignment: alignment,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 200),
          child: child,
        ),
      );
    }

    return ValueListenableBuilder<bool>(
      valueListenable: _showReadDetail,
      builder: (context, showDetail, _) {
        if (showDetail && readStatus != null) {
          return wrap(
            _buildCardWrapper(
              padding: const EdgeInsets.all(12),
              child: _buildReadDetailSection(message),
            ),
          );
        }
        return wrap(
          _buildCardWrapper(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalInset,
              vertical: hasQuickSection ? 10 : 12,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (actionItems.isNotEmpty)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < actionItems.length; i++) ...[
                        if (i != 0)
                          Container(
                            height: 1,
                            color: '#F0F1F5'.toColor(),
                          ),
                        actionItems[i],
                      ],
                    ],
                  ),
                if (readStatus != null) ...[
                  if (actionItems.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Container(
                        height: 1,
                        color: '#E7E9EE'.toColor(),
                      ),
                    ),
                  readStatus,
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCardWrapper({required Widget child, EdgeInsets? padding}) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          )
        ],
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(12),
        child: child,
      ),
    );
  }

  Widget _buildMessagePreviewSection(
      BuildContext context, ChatUIConfig? config, ChatMessage message,
      {required Alignment alignment, required double horizontalInset}) {
    const double maxPopupWidth = 300.0;
    final double maxWidth = maxPopupWidth - horizontalInset * 2;
    final double screenHeight = MediaQuery.of(context).size.height;
    final double maxHeight =
        math.max(180.0, math.min(screenHeight * 0.4, 360.0));

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalInset),
      child: Align(
        alignment: alignment,
        child: IgnorePointer(
          child: Hero(
            tag: heroTag,
            createRectTween: _heroRectTween,
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: maxWidth,
                  maxHeight: maxHeight,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.zero,
                    child: ChatMessageHeroPreview(
                      message: message,
                      chatUIConfig: config,
                      maxWidth: maxWidth,
                      enableReedit: false,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _buildQuickReactionRow(
      BuildContext context, ChatUIConfig? config, ChatMessage message) {
    if (!_showQuickReaction(config, message)) {
      return null;
    }
    final emojis =
        (chatUIConfig?.quickReactionEmojis ?? _kDefaultQuickReactions)
            .where((element) => element.trim().isNotEmpty)
            .toList();
    if (emojis.isEmpty) {
      return null;
    }
    final chatViewModel = Provider.of<ChatViewModel?>(context, listen: false);
    if (chatViewModel == null) {
      return null;
    }
    final quickCommentGroups =
        chatViewModel.quickCommentGroupsForMessage(message.nimMessage);
    final accountId = getIt<IMLoginService>().userInfo?.accountId;
    final reactionWidgets = <Widget>[];
    for (var i = 0; i < emojis.length; i++) {
      final emoji = emojis[i];
      final reactions = quickCommentGroups[i + 1];
      final hasReacted = accountId != null &&
          reactions?.any((c) => c.operatorId == accountId) == true;
      reactionWidgets.add(
        GestureDetector(
          onTap: () => _onQuickReactionTap(message, emoji),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: hasReacted ? '#F5F6FA'.toColor() : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              emoji,
              style: const TextStyle(fontSize: 20),
            ),
          ),
        ),
      );
      if (i != emojis.length - 1) {
        reactionWidgets.add(const SizedBox(width: 10));
      }
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          )
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: reactionWidgets,
          ),
        ),
      ),
    );
  }

  Widget? _buildReadStatusItem(
    BuildContext context,
    ChatUIConfig? config,
    ChatMessage message, {
    required bool hasActions,
  }) {
    if (!_shouldShowReadStatus(config, message)) {
      return null;
    }
    final conversationType = message.nimMessage.conversationType;

    // 单聊不展示已读状态（根据需求隐藏）
    if (conversationType == NIMConversationType.p2p) {
      return null;
    }

    if (getIt<IMLoginService>().userInfo?.gender != CustomUserType.admin &&
        getIt<IMLoginService>().userInfo?.gender != CustomUserType.system) {
      return null;
    }

    if (conversationType == NIMConversationType.team ||
        conversationType == NIMConversationType.superTeam) {
      if (message.ackCount == 0) {
        return null;
      }

      _teamReadAvatarsFuture ??= _loadTeamReadAvatarInfos(message, limit: 3);
      final fallbackHasRead = (message.ackCount ?? 0) > 0;
      return _buildReadStatusContent(
        context,
        message,
        _teamReadAvatarsFuture!,
        fallbackHasRead: fallbackHasRead,
        showDivider: false,
      );
    }

    return null;
  }

  bool _showQuickReaction(ChatUIConfig? config, ChatMessage message) {
    if (_isMoneyRelatedMessage(message)) {
      return false;
    }
    if (config?.popMenuConfig?.enableQuickReaction == false) {
      return false;
    }
    if (_isTargetedMessage(message.nimMessage)) {
      return false;
    }
    final emojis = chatUIConfig?.quickReactionEmojis ?? _kDefaultQuickReactions;
    return emojis.where((e) => e.trim().isNotEmpty).isNotEmpty;
  }

  bool _isTargetedMessage(NIMMessage message) {
    try {
      final dynamic dynamicMessage = message;
      final dynamic targetConfig = dynamicMessage.targetConfig;
      final dynamic receivers = targetConfig?.receiverIds;
      if (receivers is Iterable) {
        for (final receiver in receivers) {
          if (receiver is String && receiver.trim().isNotEmpty) {
            return true;
          }
        }
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  Widget _buildReadStatusContent(
    BuildContext context,
    ChatMessage message,
    Future<List<_ReadAvatarInfo>> future, {
    bool fallbackHasRead = false,
    bool showDivider = false,
  }) {
    return FutureBuilder<List<_ReadAvatarInfo>>(
      future: future,
      builder: (context, snapshot) {
        Widget? content;

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          if (!fallbackHasRead) {
            return const SizedBox.shrink();
          }
          content = Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  S.of(context).messageReadLoading,
                  style: const TextStyle(
                    decoration: TextDecoration.none,
                    fontSize: 14,
                    color: Color(0xff333333),
                  ),
                ),
              ),
            ],
          );
        } else if (snapshot.hasError) {
          if (!fallbackHasRead) {
            return const SizedBox.shrink();
          }
          content = Align(
            alignment: Alignment.centerLeft,
            child: Text(
              S.of(context).messageReadLoadFailed,
              style: TextStyle(
                decoration: TextDecoration.none,
                fontSize: 14,
                color: Color(0xff333333),
              ),
            ),
          );
        } else {
          final avatarInfos = snapshot.data ?? const <_ReadAvatarInfo>[];
          final readCount =
              _calculateReadCount(message, avatarInfos, fallbackHasRead);
          if (readCount <= 0) {
            return const SizedBox.shrink();
          }
          final iconPath =
              readCount > 0 ? 'images/ic_read.svg' : 'images/ic_unread.svg';
          content = Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CommonSvgPicture.asset(
                iconPath,
                package: kPackage,
                width: 18,
                height: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  S.of(context).messageReadWithNumber(readCount.toString()),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    decoration: TextDecoration.none,
                    fontSize: 14,
                    color: '#333333'.toColor(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildReadAvatarStrip(avatarInfos, maxCount: 3),
            ],
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 34,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _toggleReadDetail(message, true),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: content,
                  ),
                ),
              ),
            ),
            if (showDivider)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Container(
                  height: 1,
                  color: '#E7E9EE'.toColor(),
                ),
              ),
          ],
        );
      },
    );
  }

  int _calculateReadCount(ChatMessage message, List<_ReadAvatarInfo> avatars,
      bool fallbackHasRead) {
    final type = message.nimMessage.conversationType;
    if (type == NIMConversationType.p2p) {
      return fallbackHasRead ? 1 : 0;
    }
    final ackCount = message.ackCount;
    if (ackCount != null && ackCount > 0) {
      return ackCount;
    }
    if (avatars.isNotEmpty) {
      return avatars.length;
    }
    return fallbackHasRead ? 1 : 0;
  }

  void _toggleReadDetail(ChatMessage message, bool showDetail) {
    if (_showReadDetail.value == showDetail) {
      return;
    }
    if (showDetail) {
      _ensureReadMembersLoaded(message);
    }
    _showReadDetail.value = showDetail;
  }

  Future<void> _ensureReadMembersLoaded(ChatMessage message) async {
    final state = _readMembersState.value;
    if (state.loading || state.members.isNotEmpty) {
      return;
    }
    _readMembersState.value = const _ReadMembersViewState(loading: true);
    try {
      final members = await _fetchAllReadMembers(message);
      _readMembersState.value =
          _ReadMembersViewState(members: members, loading: false);
    } catch (_) {
      _readMembersState.value = _ReadMembersViewState(
        loading: false,
        error: S.of(context).messageReadLoadFailed,
      );
    }
  }

  Future<List<_ReadAvatarInfo>> _fetchAllReadMembers(
      ChatMessage message) async {
    final type = message.nimMessage.conversationType;
    if (type == NIMConversationType.p2p) {
      return _loadP2PReadAvatarInfos(message);
    }
    if (type == NIMConversationType.team ||
        type == NIMConversationType.superTeam) {
      return _loadTeamReadAvatarInfos(message);
    }
    return const <_ReadAvatarInfo>[];
  }

  Widget _buildReadDetailSection(ChatMessage message) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => _toggleReadDetail(message, false),
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.arrow_back_ios_new,
                    size: 16,
                    color: '#337EFF'.toColor(),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      S.of(context).messageReadDetailBack,
                      style: TextStyle(
                        decoration: TextDecoration.none,
                        fontSize: 14,
                        color: '#337EFF'.toColor(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<_ReadMembersViewState>(
          valueListenable: _readMembersState,
          builder: (context, state, _) {
            if (state.loading) {
              return const SizedBox(
                height: 60,
                child: Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            if (state.error != null) {
              return Text(
                state.error!,
                style: TextStyle(
                  decoration: TextDecoration.none,
                  fontSize: 14,
                  color: '#333333'.toColor(),
                ),
              );
            }
            if (state.members.isEmpty) {
              return Text(
                S.of(context).messageAllUnread,
                style: TextStyle(
                  decoration: TextDecoration.none,
                  fontSize: 14,
                  color: '#333333'.toColor(),
                ),
              );
            }
            const maxVisibleRows = 5;
            final rowCount = state.members.length;
            final maxHeight = _kReadMemberRowHeight * maxVisibleRows;
            final estimatedHeight =
                (rowCount == 0 ? 1 : rowCount) * _kReadMemberRowHeight;
            final containerHeight =
                estimatedHeight > maxHeight ? maxHeight : estimatedHeight;
            return SizedBox(
              width: double.infinity,
              height: containerHeight,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: state.members.map(_buildReadMemberRow).toList(),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildReadMemberRow(_ReadAvatarInfo info) {
    const double avatarSize = 32;
    final displayName =
        (info.name?.isNotEmpty == true) ? info.name! : info.accountId;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomAvatar(
            width: avatarSize,
            height: avatarSize,
            avatar: info.avatar,
            name: displayName,
            bgCode: CustomAvatarColor.avatarColor(content: info.accountId),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: Text(
                DisplayNameHelper.resolve(
                  displayName: displayName,
                  accountId: info.accountId,
                ),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  decoration: TextDecoration.none,
                  fontSize: 14,
                  color: '#333333'.toColor(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<List<_ReadAvatarInfo>> _loadP2PReadAvatarInfos(ChatMessage message) {
    final targetId = _resolveP2PTargetAccount(message);
    if (targetId == null || targetId.isEmpty) {
      return Future.value(const <_ReadAvatarInfo>[]);
    }
    return _fetchAvatarInfos([targetId]);
  }

  Future<List<_ReadAvatarInfo>> _loadTeamReadAvatarInfos(ChatMessage message,
      {int? limit}) async {
    if ((message.ackCount ?? 0) <= 0 && message.unAckCount != null) {
      return const <_ReadAvatarInfo>[];
    }
    try {
      NIMTeamMessageReadReceiptDetail? detail;
      if (Platform.isIOS) {
        // TODO IOS解除屏蔽
        detail = null;
      } else {
        detail = await ChatMessageRepo.fetchTeamMessageReceiptDetail(
            message.nimMessage);
      }
      final accounts = detail?.readAccountList ?? const <String>[];
      final filtered = <String>[];
      final effectiveLimit =
          limit != null && limit > 0 ? limit : accounts.length;
      for (final accId in accounts) {
        if (accId.trim().isEmpty) {
          continue;
        }
        if (!filtered.contains(accId)) {
          filtered.add(accId);
        }
        if (filtered.length == effectiveLimit) {
          break;
        }
      }
      return _fetchAvatarInfos(filtered);
    } catch (_) {
      return const <_ReadAvatarInfo>[];
    }
  }

  Future<List<_ReadAvatarInfo>> _fetchAvatarInfos(List<String> accountIds) {
    if (accountIds.isEmpty) {
      return Future.value(const <_ReadAvatarInfo>[]);
    }
    final contactProvider = getIt<ContactProvider>();
    final futures = accountIds.map((accId) async {
      try {
        final contact = await contactProvider.getContact(accId);
        return _ReadAvatarInfo(
          accountId: accId,
          avatar: contact?.user.avatar,
          name: contact?.getName() ?? accId,
        );
      } catch (_) {
        return _ReadAvatarInfo(accountId: accId);
      }
    }).toList();
    return Future.wait(futures);
  }

  String? _resolveP2PTargetAccount(ChatMessage message) {
    final conversationId = message.nimMessage.conversationId;
    if (conversationId?.isNotEmpty == true) {
      try {
        return ChatKitUtils.getConversationTargetId(conversationId!);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Widget _buildReadAvatarStrip(List<_ReadAvatarInfo> avatars,
      {int maxCount = 15}) {
    final limit = maxCount <= 0 ? 15 : maxCount;
    final count = avatars.length > limit ? limit : avatars.length;
    final width = count <= 1
        ? _kReadAvatarSize
        : _kReadAvatarSize + (count - 1) * _kReadAvatarOverlap;
    return SizedBox(
      width: width,
      height: _kReadAvatarSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < count; i++)
            Positioned(
              left: i * _kReadAvatarOverlap,
              child: _buildReadAvatarChip(avatars[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildReadAvatarChip(_ReadAvatarInfo info) {
    return Container(
      width: _kReadAvatarSize,
      height: _kReadAvatarSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: CustomAvatar(
        width: _kReadAvatarSize,
        height: _kReadAvatarSize,
        avatar: info.avatar,
        name: info.name,
        bgCode: CustomAvatarColor.avatarColor(content: info.accountId),
      ),
    );
  }

  bool _shouldShowReadStatus(ChatUIConfig? config, ChatMessage message) {
    if (_isMoneyRelatedMessage(message)) {
      return false;
    }
    if (config?.popMenuConfig?.enableReadStatus == false) {
      return false;
    }
    if (!_isSelf(message.nimMessage)) {
      return false;
    }
    if (message.nimMessage.messageConfig?.readReceiptEnabled != true) {
      return false;
    }
    final type = message.nimMessage.conversationType;
    return type == NIMConversationType.p2p ||
        type == NIMConversationType.team ||
        type == NIMConversationType.superTeam;
  }

  bool _isMoneyRelatedMessage(ChatMessage message) {
    final nimMessage = message.nimMessage;
    if (nimMessage.messageType != NIMMessageType.custom) {
      return false;
    }
    if (RedPacketClaimTipData.fromMessage(nimMessage) != null) {
      return true;
    }
    String? raw;
    try {
      raw = nimMessage.attachment?.raw;
    } catch (_) {
      raw = null;
    }
    return ChatMoneyMessage.fromAttachment(
          customMessageKey: nimMessage.text,
          raw: raw,
          fallbackSenderId: nimMessage.senderId,
          fallbackCreateTime: nimMessage.createTime,
        ) !=
        null;
  }

  bool _messageHavePined(ChatMessage message) {
    return message.getPinAccId() != null;
  }

  bool _showCopy(ChatUIConfig? config, ChatMessage message) {
    if (config?.popMenuConfig?.enableCopy == false) {
      return false;
    }
    if (message.nimMessage.messageType == NIMMessageType.text) {
      return true;
    }
    var multiLineMap = MessageHelper.parseMultiLineMessage(message.nimMessage);
    if (multiLineMap != null &&
        multiLineMap[ChatMessage.keyMultiLineBody]?.isNotEmpty == true) {
      return true;
    }
    return _supportsImageCopy(message);
  }

  bool _supportsImageCopy(ChatMessage message) {
    if (!NavigationHelper.isDesktop) {
      return false;
    }
    return message.nimMessage.messageType == NIMMessageType.image;
  }

  bool _showCopyData(ChatUIConfig? config, ChatMessage message) {
    if (config?.popMenuConfig?.enableCopy == false) {
      return false;
    }
    return _supportsImageCopy(message);
  }

  bool _showCopyText(ChatUIConfig? config, ChatMessage message) {
    if (config?.popMenuConfig?.enableCopy == false) {
      return false;
    }
    if (message.nimMessage.messageType != NIMMessageType.image) {
      return false;
    }
    return imageMessageCaption(message.nimMessage)?.isNotEmpty == true;
  }

  bool _showCopyMoneyAnalysis(ChatMessage message) {
    if (!NavigationHelper.isDesktop) {
      return false;
    }
    return _isMoneyRelatedMessage(message);
  }

  bool _showSave(ChatUIConfig? config, ChatMessage message) {
    if (config?.popMenuConfig?.enableSave == false) {
      return false;
    }
    final type = message.nimMessage.messageType;
    return type == NIMMessageType.image || type == NIMMessageType.video;
  }

  bool _showForward(ChatUIConfig? config, ChatMessage message) {
    if (config?.popMenuConfig?.enableForward != false &&
        _enableStatus(message)) {
      if (message.nimMessage.messageType != NIMMessageType.call) {
        return true;
      }
    }
    return false;
  }

  bool _showTranslate(ChatMessage message) {
    if (!Global.enableTranslate) {
      return false;
    }
    if (message.nimMessage.messageType != NIMMessageType.text) {
      return false;
    }
    if (ChatMessageHelper.isReceivedMessageFromAi(message.nimMessage)) {
      return false;
    }
    return true;
  }

  bool _showVoiceToText(ChatMessage message) {
    if (!Global.enableVoiceToText) {
      return false;
    }
    if (message.nimMessage.messageType != NIMMessageType.audio) {
      return false;
    }
    return _enableStatus(message);
  }

  Map<String, dynamic>? _localExtensionMap(ChatMessage message) {
    final localExtension = message.nimMessage.localExtension;
    if (localExtension?.isNotEmpty != true) {
      return null;
    }
    try {
      final decoded = jsonDecode(localExtension!);
      if (decoded is! Map) {
        return null;
      }
      final map = <String, dynamic>{};
      decoded.forEach((key, value) {
        map[key.toString()] = value;
      });
      return map;
    } catch (_) {
      return null;
    }
  }

  bool _isVoiceToTextVisible(ChatMessage message) {
    final localExtension = _localExtensionMap(message);
    final audioToText = localExtension?[_kAudioToTextExtensionKey];
    if (audioToText is! Map) {
      return false;
    }
    final visible = audioToText[_kAudioToTextVisibleKey];
    return visible == true;
  }

  bool _showLocate(ChatMessage message) {
    return popMenuAction?.onMessageLocate != null && _enableStatus(message);
  }

  bool _isMessageTranslated(ChatMessage message) {
    final chatViewModel = Provider.of<ChatViewModel?>(context, listen: false);
    if (chatViewModel == null) {
      return false;
    }
    final translation = chatViewModel.translationForMessage(message.nimMessage);
    return translation != null && translation.isNotEmpty;
  }

  bool _enableStatus(ChatMessage message) {
    return message.nimMessage.sendingState != NIMMessageSendingState.sending &&
        message.nimMessage.sendingState != NIMMessageSendingState.failed;
  }

  /// 是否展示回复
  bool _showReply(ChatUIConfig? config, ChatMessage message) {
    if (message.nimMessage.messageType == NIMMessageType.call) {
      return false;
    }
    return config?.popMenuConfig?.enableReply != false &&
        _enableStatus(message);
  }

  bool _isTextEditable(ChatMessage message) {
    if (message.nimMessage.messageType == NIMMessageType.text) {
      return true;
    }
    final multiLineMap =
        MessageHelper.parseMultiLineMessage(message.nimMessage);
    return multiLineMap != null &&
        multiLineMap[ChatMessage.keyMultiLineBody]?.isNotEmpty == true;
  }

  bool _showEdit(ChatUIConfig? config, ChatMessage message) {
    if (!NavigationHelper.isDesktop) {
      return false;
    }
    final loginUser = getIt<IMLoginService>().userInfo;
    if (loginUser?.gender != CustomUserType.admin) {
      return false;
    }
    if (!_isTextEditable(message) || !_enableStatus(message)) {
      return false;
    }
    return _canEditMessage(message);
  }

  bool _canEditMessage(ChatMessage message) {
    if (ChatMessageHelper.isReceivedMessageFromAi(message.nimMessage)) {
      return false;
    }
    final nimMessage = message.nimMessage;
    if (_isSelf(nimMessage)) {
      return true;
    }
    final conversationType = nimMessage.conversationType;
    if (conversationType == NIMConversationType.team ||
        conversationType == NIMConversationType.superTeam) {
      return NIMChatCache.instance.myTeamRole() ==
          NIMTeamMemberRole.memberRoleOwner;
    }
    return false;
  }

  /// 是否展示pin
  bool _showPin(ChatUIConfig? config, ChatMessage message) {
    if (message.nimMessage.messageType == NIMMessageType.call) {
      return false;
    }
    final enabled =
        config?.popMenuConfig?.enablePin != false && _enableStatus(message);
    if (!enabled) {
      return false;
    }

    final type = message.nimMessage.conversationType;
    if (type == NIMConversationType.team ||
        type == NIMConversationType.superTeam) {
      // 群聊仅群主/管理员可见
      return !_isRecallLimitedForRole();
    }

    // 单聊保持原逻辑
    return true;
  }

  bool _showDelete(ChatUIConfig? config, ChatMessage message) {
    if (!Global.enableNormalRevoke) {
      final userInfo = getIt<IMLoginService>().userInfo;
      final normalUser =
          (userInfo?.gender ?? CustomUserType.normal) == CustomUserType.normal;
      if (normalUser) {
        return false;
      }
    }
    return config?.popMenuConfig?.enableDelete != false &&
        _enableStatus(message);
  }

  ///是否展示撤回
  bool _showRevoke(ChatUIConfig? config, ChatMessage message) {
    if (!Global.enableNormalRevoke) {
      final userInfo = getIt<IMLoginService>().userInfo;
      final normalUser =
          (userInfo?.gender ?? CustomUserType.normal) == CustomUserType.normal;
      if (normalUser) {
        return false;
      }
    }
    if (message.nimMessage.messageType == NIMMessageType.call) {
      return false;
    }
    if (config?.popMenuConfig?.enableRevoke == false) {
      return false;
    }
    if (!_enableStatus(message) || _isRecallForbiddenForMessage(message)) {
      return false;
    }
    if (_isSelf(message.nimMessage)) {
      return true;
    }
    return _canRevokeAsPrivilegedMember(message);
  }

  bool _isSelf(NIMMessage message) {
    if (ChatMessageHelper.isReceivedMessageFromAi(message)) {
      return false;
    }
    return message.isSelf == true;
  }

  bool _isRecallForbiddenForMessage(ChatMessage message) {
    if (NIMChatCache.instance.currentChatSession?.conversationType !=
        NIMConversationType.team) {
      return false;
    }
    final team = NIMChatCache.instance.teamInfo;
    final extension = team?.serverExtension;
    if (extension == null || extension.isEmpty) {
      return false;
    }
    try {
      final decoded = json.decode(extension);
      if (decoded is Map) {
        final value = decoded[_kExtensionForbidRecallKey];
        if (value is bool) {
          if (!value) {
            return false;
          }
          return _isRecallLimitedForRole();
        }
        if (value is num) {
          if (value == 0) {
            return false;
          }
          return _isRecallLimitedForRole();
        }
        if (value is String) {
          final normalized = value.toLowerCase();
          if (normalized == 'true' || normalized == '1') {
            return _isRecallLimitedForRole();
          }
          return false;
        }
      }
    } catch (_) {
      // ignore invalid extension
    }
    return false;
  }

  bool _isRecallLimitedForRole() {
    final role = NIMChatCache.instance.myTeamRole();
    return role != NIMTeamMemberRole.memberRoleOwner &&
        role != NIMTeamMemberRole.memberRoleManager;
  }

  bool _canRevokeAsPrivilegedMember(ChatMessage message) {
    final conversationType = message.nimMessage.conversationType;
    if (conversationType != NIMConversationType.team &&
        conversationType != NIMConversationType.superTeam) {
      return false;
    }
    final currentRole = NIMChatCache.instance.myTeamRole();
    if (currentRole != NIMTeamMemberRole.memberRoleOwner &&
        currentRole != NIMTeamMemberRole.memberRoleManager) {
      return false;
    }
    final senderId = message.nimMessage.senderId;
    if (senderId == null || senderId.isEmpty) {
      return false;
    }
    final teamId = _resolveTeamId(message.nimMessage);
    if (teamId == null || teamId.isEmpty) {
      return false;
    }
    final member = NIMChatCache.instance.getTeamMember(senderId, teamId);
    final senderRole =
        member?.teamInfo.memberRole ?? NIMTeamMemberRole.memberRoleNormal;
    if (currentRole == NIMTeamMemberRole.memberRoleOwner) {
      return senderRole != NIMTeamMemberRole.memberRoleOwner;
    }
    if (currentRole == NIMTeamMemberRole.memberRoleManager) {
      return senderRole == NIMTeamMemberRole.memberRoleNormal;
    }
    return false;
  }

  String? _resolveTeamId(NIMMessage message) {
    final conversationId = message.conversationId;
    if (conversationId?.isNotEmpty == true) {
      try {
        return ChatKitUtils.getConversationTargetId(conversationId!);
      } catch (_) {
        return null;
      }
    }
    return NIMChatCache.instance.teamInfo?.teamId;
  }

  List<Widget> _buildLongPressTipItem(
      BuildContext context, ChatUIConfig? config, ChatMessage message) {
    // 红包 / 转账相关消息：菜单仅保留「回复」「删除」
    final List<Map<String, String>> firstRowList;
    if (_isMoneyRelatedMessage(message)) {
      firstRowList = [
        if (_showReply(config, message))
          {
            "label": S.of(context).chatMessageActionReply,
            "id": replyMessageId,
            "icon": "images/ic_chat_reply.svg"
          },
        if (_showCopyMoneyAnalysis(message))
          {
            "label": S.of(context).chatMessageActionCopyMoneyAnalysis,
            "id": copyMoneyAnalysisDataId,
            "icon": "images/ic_chat_copy.svg"
          },
        if (config?.popMenuConfig?.enableDelete != false)
          {
            "label": S.of(context).chatMessageActionDelete,
            "id": deleteMessageId,
            "icon": "images/ic_chat_delete.svg"
          },
      ];
    } else {
      firstRowList = [
        // if (isTextMessage)
        //   {
        //     "label": MaterialLocalizations.of(context).selectAllButtonLabel,
        //     "id": 'selectAllMessage',
        //     "icon": "images/ic_chat_copy.svg"
        //   },
        if (_showCopy(config, message))
          {
            "label": S.of(context).chatMessageActionCopy,
            "id": copyMessageId,
            "icon": "images/ic_chat_copy.svg"
          },
        if (_showCopyData(config, message))
          {
            "label": S.of(context).chatMessageActionCopyData,
            "id": copyMessageDataId,
            "icon": "images/ic_chat_copy.svg"
          },
        if (_showCopyText(config, message))
          {
            "label": S.of(context).chatMessageActionCopyText,
            "id": copyMessageTextId,
            "icon": "images/ic_chat_copy.svg"
          },
        if (_showSave(config, message))
          {
            "label": S.of(context).chatMessageActionSave,
            "id": saveMessageId,
            "icon": "images/ic_download.svg"
          },
        if (_showReply(config, message))
          {
            "label": S.of(context).chatMessageActionReply,
            "id": replyMessageId,
            "icon": "images/ic_chat_reply.svg"
          },
        if (_showEdit(config, message))
          {
            "label": S.of(context).chatMessageActionEdit,
            "id": editMessageId,
            "icon": "images/ic_chat_edit.svg"
          },
        if (_showTranslate(message))
          {
            "label": _isMessageTranslated(message)
                ? S.of(context).chatMessageCancelTranslate
                : S.of(context).chatMessageMoreTranslate,
            "id": _isMessageTranslated(message)
                ? cancelTranslateMessageId
                : translateMessageId,
            "icon": "images/ic_translate.svg"
          },
        if (_showVoiceToText(message))
          {
            "label": _isVoiceToTextVisible(message)
                ? S.of(context).chatMessageCancelVoiceToText
                : S.of(context).chatMessageVoiceToText,
            "id": _isVoiceToTextVisible(message)
                ? cancelVoiceToTextMessageId
                : voiceToTextMessageId,
            "icon": "images/ic_translate.svg"
          },
        if (_showForward(config, message))
          {
            "label": S.of(context).chatMessageActionForward,
            "id": forwardMessageId,
            "icon": "images/ic_chat_forward.svg"
          },
        if (_showLocate(message))
          {
            "label": S.of(context).chatSearchLocateMessage,
            "id": locateMessageId,
            "icon": "images/ic_chat_forward.svg"
          },
        if (_showPin(config, message))
          {
            "label": _messageHavePined(message)
                ? S.of(context).chatMessageActionUnPin
                : S.of(context).chatMessageActionPin,
            "id":
                _messageHavePined(message) ? cancelPinMessageId : pinMessageId,
            "icon": "images/ic_chat_pin.svg"
          },
        if (config?.popMenuConfig?.enableCollect != false &&
            _enableStatus(message))
          {
            "label": S.of(context).chatMessageActionCollect,
            "id": collectMessageId,
            "icon": "images/ic_chat_collect.svg"
          },
        if (config?.popMenuConfig?.enableDelete != false)
          {
            "label": S.of(context).chatMessageActionDelete,
            "id": deleteMessageId,
            "icon": "images/ic_chat_delete.svg"
          },
        if (config?.popMenuConfig?.enableMultiSelect != false)
          {
            "label": S.of(context).chatMessageActionMultiSelect,
            "id": multiSelectId,
            "icon": "images/ic_chat_select.svg"
          },
        if (_showRevoke(config, message))
          {
            "label": S.of(context).chatMessageActionRevoke,
            "id": revokeMessageId,
            "icon": "images/ic_chat_revoke.svg"
          }
      ];
    }
    return firstRowList
        .map(
          (item) => itemInkWell(
            onTap: () {
              _onTap(message, item['id']!);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item["label"]!,
                      style: TextStyle(
                        decoration: TextDecoration.none,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: '#1F2329'.toColor(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  CommonSvgPicture.asset(
                    item["icon"]!,
                    package: kPackage,
                    width: 20,
                    height: 20,
                  ),
                ],
              ),
            ),
          ),
        )
        .toList();
  }

  void close() {
    final route = _route;
    if (route != null && route.isActive) {
      route.dismiss();
    }
    if (!_notifierDisposed) {
      _showReadDetail.value = false;
    }
  }

  void clean() {
    close();
    if (!_notifierDisposed) {
      _showReadDetail.dispose();
      _readMembersState.dispose();
      _notifierDisposed = true;
    }
  }

  void show() {
    if (_route != null) {
      return;
    }
    if (context is Element && !(context as Element).mounted) {
      return;
    }
    if (_targetRect == null || _targetRect == Rect.zero) {
      _targetRect = _calculateTargetRect(context);
    }
    final navigator = Navigator.of(context);
    final chatViewModel = Provider.of<ChatViewModel?>(context, listen: false);
    HapticFeedback.lightImpact();
    final sheet = _ChatMessageActionSheet(
      controller: this,
      targetRect: _targetRect!,
      direction: _popupDirection,
      desktopYOffset: desktopMenuYOffset,
    );
    final capturedPage = InheritedTheme.captureAll(
      context,
      chatViewModel == null
          ? sheet
          : ChangeNotifierProvider<ChatViewModel>.value(
              value: chatViewModel,
              child: sheet,
            ),
    );
    final route = _MessageActionRoute(
      builder: (routeContext) => capturedPage,
    );
    _route = route;
    navigator.push(route).whenComplete(() {
      _route = null;
      if (!_notifierDisposed) {
        _showReadDetail.value = false;
      }
    });
  }

  void _onTap(ChatMessage message, String actionId) {
    close();
    if (popMenuAction == null) {
      return;
    }
    switch (actionId) {
      case copyMessageId:
        if (popMenuAction?.onMessageCopy != null) {
          popMenuAction?.onMessageCopy!(message);
        }
        break;
      case copyMessageDataId:
        if (popMenuAction?.onMessageCopyData != null) {
          popMenuAction?.onMessageCopyData!(message);
        }
        break;
      case copyMessageTextId:
        if (popMenuAction?.onMessageCopyText != null) {
          popMenuAction?.onMessageCopyText!(message);
        }
        break;
      case copyMoneyAnalysisDataId:
        if (popMenuAction?.onMessageCopyMoneyAnalysis != null) {
          popMenuAction?.onMessageCopyMoneyAnalysis!(message);
        }
        break;
      case saveMessageId:
        if (popMenuAction?.onMessageSave != null) {
          popMenuAction?.onMessageSave!(message);
        }
        break;
      case replyMessageId:
        if (popMenuAction?.onMessageReply != null) {
          popMenuAction?.onMessageReply!(message);
        }
        break;
      case editMessageId:
        if (popMenuAction?.onMessageEdit != null) {
          popMenuAction?.onMessageEdit!(message);
        }
        break;
      case revokeMessageId:
        if (popMenuAction?.onMessageRevoke != null) {
          popMenuAction?.onMessageRevoke!(message);
        }
        break;
      case forwardMessageId:
        if (popMenuAction?.onMessageForward != null) {
          popMenuAction?.onMessageForward!(message);
        }
        break;
      case locateMessageId:
        if (popMenuAction?.onMessageLocate != null) {
          popMenuAction?.onMessageLocate!(message);
        }
        break;
      case pinMessageId:
        if (popMenuAction?.onMessagePin != null) {
          popMenuAction?.onMessagePin!(message, false);
        }
        break;
      case cancelPinMessageId:
        if (popMenuAction?.onMessagePin != null) {
          popMenuAction?.onMessagePin!(message, true);
        }
        break;
      case collectMessageId:
        if (popMenuAction?.onMessageCollect != null) {
          popMenuAction?.onMessageCollect!(message);
        }
        break;
      case deleteMessageId:
        if (popMenuAction?.onMessageDelete != null) {
          popMenuAction?.onMessageDelete!(message);
        }
        break;
      case multiSelectId:
        if (popMenuAction?.onMessageMultiSelect != null) {
          popMenuAction?.onMessageMultiSelect!(message);
        }
        break;
      case readStatusId:
        if (popMenuAction?.onMessageReadStatus != null) {
          popMenuAction?.onMessageReadStatus!(message);
        }
        break;
      case translateMessageId:
        if (popMenuAction?.onMessageTranslate != null) {
          popMenuAction?.onMessageTranslate!(message);
        }
        break;
      case cancelTranslateMessageId:
        if (popMenuAction?.onMessageCancelTranslate != null) {
          popMenuAction?.onMessageCancelTranslate!(message);
        }
        break;
      case voiceToTextMessageId:
        if (popMenuAction?.onMessageVoiceToText != null) {
          popMenuAction?.onMessageVoiceToText!(message);
        }
        break;
      case cancelVoiceToTextMessageId:
        if (popMenuAction?.onMessageCancelVoiceToText != null) {
          popMenuAction?.onMessageCancelVoiceToText!(message);
        }
        break;
      case speakerMessageId:
        if (popMenuAction?.onVoiceSpeakerSwitch != null) {
          popMenuAction?.onVoiceSpeakerSwitch!.call(!isVoiceFromSpeaker);
        }
        break;
    }
  }

  void _onQuickReactionTap(ChatMessage message, String emoji) {
    if (popMenuAction?.onMessageQuickReaction != null) {
      close();
      popMenuAction?.onMessageQuickReaction!(message, emoji);
    }
  }

  Widget itemInkWell({
    required Widget child,
    GestureTapCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 38,
          width: double.infinity,
          child: child,
        ),
      ),
    );
  }
}

void _selectAllText(ChatMessage message) {
  if (message.nimMessage.messageType != NIMMessageType.text) {
    return;
  }
}

class _ReadAvatarInfo {
  const _ReadAvatarInfo({required this.accountId, this.avatar, this.name});

  final String accountId;
  final String? avatar;
  final String? name;
}

class _ReadMembersViewState {
  const _ReadMembersViewState({
    this.loading = false,
    this.members = const <_ReadAvatarInfo>[],
    this.error,
  });

  final bool loading;
  final List<_ReadAvatarInfo> members;
  final String? error;
}

class _MessageActionRoute extends PageRoute<void> {
  _MessageActionRoute({required this.builder});

  final WidgetBuilder builder;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 220);

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => true;

  @override
  Color get barrierColor => Colors.transparent;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool get fullscreenDialog => false;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    return builder(context);
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    return child;
  }

  void dismiss() {
    if (isCurrent) {
      navigator?.pop();
    } else if (isActive) {
      navigator?.removeRoute(this);
    }
  }
}

class _ChatMessageActionSheet extends StatefulWidget {
  const _ChatMessageActionSheet({
    required this.controller,
    required this.targetRect,
    required this.direction,
    this.desktopYOffset,
  });

  final ChatKitMessagePopMenu controller;
  final Rect targetRect;
  final TooltipDirection direction;
  final double? desktopYOffset;

  @override
  State<_ChatMessageActionSheet> createState() =>
      _ChatMessageActionSheetState();
}

class _ChatMessageActionSheetState extends State<_ChatMessageActionSheet> {
  Animation<double>? _routeAnimation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attachRouteAnimation(ModalRoute.of(context)?.animation);
  }

  @override
  void dispose() {
    _attachRouteAnimation(null);
    super.dispose();
  }

  void _attachRouteAnimation(Animation<double>? animation) {
    if (_routeAnimation == animation) {
      return;
    }
    _routeAnimation?.removeListener(_handleRouteAnimationTick);
    _routeAnimation = animation;
    _routeAnimation?.addListener(_handleRouteAnimationTick);
  }

  void _handleRouteAnimationTick() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final animationValue = _routeAnimation?.value ?? 1.0;
    final easedValue = Curves.easeOut.transform(animationValue.clamp(0.0, 1.0));
    final blurSigma = ui.lerpDouble(0, 20, easedValue) ?? 0;
    final overlayColor = Color.lerp(
          Colors.transparent,
          Colors.black.withValues(alpha: 0.25),
          easedValue,
        ) ??
        Colors.black.withValues(alpha: 0.25);
    final panelOpacity = easedValue;
    final initialOffset =
        widget.direction == TooltipDirection.up ? 12.0 : -12.0;
    final verticalOffset = ui.lerpDouble(initialOffset, 0, easedValue) ?? 0;
    final bool isDesktop = NavigationHelper.isDesktop;
    final viewPadding = MediaQuery.of(context).viewPadding;

    final panel = Opacity(
      opacity: panelOpacity,
      child: Transform.translate(
        offset: Offset(0, verticalOffset),
        child: widget.controller._getTooltipAction(
          context,
          widget.controller.chatUIConfig,
          widget.controller.message,
        ),
      ),
    );

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: widget.controller.close,
              onSecondaryTap: widget.controller.close,
              behavior: HitTestBehavior.opaque,
              child: isDesktop
                  ? const SizedBox.expand()
                  : ClipRect(
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(
                          sigmaX: blurSigma,
                          sigmaY: blurSigma,
                        ),
                        child: Container(color: overlayColor),
                      ),
                    ),
            ),
          ),
          Positioned.fill(
            child: isDesktop
                ? CustomSingleChildLayout(
                    delegate: _MenuPositionDelegate(
                      targetRect: widget.targetRect,
                      direction: widget.direction,
                      viewPadding: viewPadding,
                      extraYOffset: widget.desktopYOffset ??
                          _MenuPositionDelegate.defaultExtraOffset,
                    ),
                    child: panel,
                  )
                : Align(
                    alignment: const Alignment(0, 0.5),
                    child: panel,
                  ),
          ),
        ],
      ),
    );
  }
}

class _MenuPositionDelegate extends SingleChildLayoutDelegate {
  _MenuPositionDelegate({
    required this.targetRect,
    required this.direction,
    required this.viewPadding,
    required this.extraYOffset,
  });

  final Rect targetRect;
  final TooltipDirection direction;
  final EdgeInsets viewPadding;
  final double extraYOffset;

  static const double _edgeInset = 12;
  static const double _verticalGap = 8;
  static const double defaultExtraOffset = 200;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return BoxConstraints.loose(constraints.biggest);
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final double minX = _edgeInset + viewPadding.left;
    final double maxX =
        size.width - childSize.width - (_edgeInset + viewPadding.right);
    double dx = targetRect.center.dx - childSize.width / 2;
    dx = dx.clamp(minX, maxX).toDouble();

    final double minY = _edgeInset + viewPadding.top;
    final double maxY =
        size.height - childSize.height - (_edgeInset + viewPadding.bottom);

    double dy;
    if (direction == TooltipDirection.down) {
      dy = targetRect.bottom + _verticalGap;
    } else {
      dy = targetRect.top - childSize.height - _verticalGap;
    }
    dy = dy.clamp(minY, maxY).toDouble();

    return Offset(dx, dy + extraYOffset);
  }

  @override
  bool shouldRelayout(_MenuPositionDelegate oldDelegate) {
    return targetRect != oldDelegate.targetRect ||
        direction != oldDelegate.direction ||
        viewPadding != oldDelegate.viewPadding ||
        extraYOffset != oldDelegate.extraYOffset;
  }
}
