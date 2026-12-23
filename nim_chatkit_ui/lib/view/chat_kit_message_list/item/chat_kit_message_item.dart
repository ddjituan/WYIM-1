// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:common/global.dart';
import 'package:common/other_settings_settings.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';

import 'package:intl/intl.dart' as Intl;
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/ui/progress_ring.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/string_utils.dart';
import 'package:netease_common_ui/widgets/radio_button.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/repo/config_repo.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/services/team/team_provider.dart';
import 'package:netease_plugin_core_kit/netease_plugin_core_kit.dart';
import 'package:nim_chatkit/extension.dart';
import 'package:nim_chatkit/manager/ai_user_manager.dart';
import 'package:nim_chatkit/message/message_helper.dart';
import 'package:nim_chatkit/message/message_reply_info.dart';
import 'package:nim_chatkit/message/message_revoke_info.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/repo/chat_service_observer_repo.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/desktop_layout_preferences.dart';
import 'package:nim_chatkit_ui/helper/team_member_helper.dart';
import 'package:nim_teamkit_ui/helper/team_member_message_helper.dart';
import 'package:nim_chatkit_ui/helper/desktop_sender_label_preferences.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/model/red_packet_claim_tip.dart';
import 'package:nim_chatkit_ui/model/revoke_custom_message.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_audio_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_file_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_image_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_merged_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_nonsupport_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/pop_menu/chat_kit_message_pop_menu.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_notify_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_tips_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_video_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/pop_menu/chat_kit_pop_actions.dart';
import 'package:nim_chatkit_ui/view/page/chat_message_ack_page.dart';
import 'package:nim_chatkit_ui/view/page/chat_search_page.dart';
import 'package:nim_chatkit_ui/view/input/emoji/emoji_text.dart';
import 'package:nim_chatkit_ui/view_model/chat_view_model.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:provider/provider.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:netease_common_ui/base/default_language.dart';

import '../../../helper/merge_message_helper.dart';
import 'chat_kit_message_avChat_item.dart';
import 'chat_kit_message_multi_line_text_item.dart';
import 'chat_kit_message_text_item.dart';
import 'chat_kit_message_sticker_item.dart';
import 'chat_kit_message_money_item.dart';
import 'package:nim_chatkit_ui/model/sticker_attachment.dart';
import 'package:nim_chatkit_ui/model/user_card_attachment.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_user_card_item.dart';

typedef ChatMessageItemBuilder = Widget Function(NIMMessage message);

class ChatKitMessageBuilder {
  ChatMessageItemBuilder? textMessageBuilder;
  ChatMessageItemBuilder? audioMessageBuilder;
  ChatMessageItemBuilder? imageMessageBuilder;
  ChatMessageItemBuilder? videoMessageBuilder;
  ChatMessageItemBuilder? notifyMessageBuilder;
  ChatMessageItemBuilder? tipsMessageBuilder;
  ChatMessageItemBuilder? fileMessageBuilder;
  ChatMessageItemBuilder? avChatMessageBuilder;
  ChatMessageItemBuilder? locationMessageBuilder;
  ChatMessageItemBuilder? mergedMessageBuilder;
  Map<NIMMessageType, ChatMessageItemBuilder?>? extendBuilder;
}

class _AutoTranslatePreference {
  static final ValueNotifier<bool?> notifier = ValueNotifier<bool?>(null);
  static bool _loading = false;
  static bool _listeningStore = false;

  static void _ensureStoreListener() {
    if (_listeningStore) {
      return;
    }
    _listeningStore = true;
    OtherSettingsStore.autoTranslateNotifier.addListener(() {
      final value = OtherSettingsStore.autoTranslateNotifier.value;
      if (notifier.value != value) {
        notifier.value = value;
      }
    });
  }

  static Future<void> refresh() async {
    if (_loading) return;
    _ensureStoreListener();
    _loading = true;
    try {
      final config = await OtherSettingsStore.load();
      final value = config.autoTranslate;
      if (notifier.value != value) {
        notifier.value = value;
      }
    } finally {
      _loading = false;
    }
  }
}

class ChatKitMessageItem extends StatefulWidget {
  final ChatMessage chatMessage;

  final ChatMessage? lastMessage;

  final NIMTeam? teamInfo;

  final ChatKitMessageBuilder? messageBuilder;

  final bool Function(ChatMessage message)? onMessageItemClick;

  final bool Function(ChatMessage message)? onMessageItemLongClick;

  final bool Function(String? userID, {bool isSelf})? onTapAvatar;

  final bool Function(String? userID, {bool isSelf})? onAvatarLongPress;

  final void Function(ChatMessage message)? onTapFailedMessage;

  final void Function(NIMMessageRefer messageRefer) scrollToIndex;

  final PopMenuAction? popMenuAction;

  final bool showReadAck;

  final ChatUIConfig? chatUIConfig;
  final void Function(ChatMessage message)? onMessageVisible;

  ChatKitMessageItem(
      {Key? key,
      required this.chatMessage,
      required this.lastMessage,
      this.messageBuilder,
      this.showReadAck = true,
      this.onTapAvatar,
      this.popMenuAction,
      this.onTapFailedMessage,
      required this.scrollToIndex,
      this.teamInfo,
      this.chatUIConfig,
      this.onMessageItemClick,
      this.onAvatarLongPress,
      this.onMessageItemLongClick,
      this.onMessageVisible})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => ChatKitMessageItemState();
}

class _SenderInfo {
  const _SenderInfo(
      {required this.avatarInfo,
      this.roleLabel,
      this.nameColor,
      this.enterpriseAccount,
      this.accountTypeLabel,
      this.deviceId,
      this.deviceInfoCopyText,
      this.userLevel,
      this.displayName});

  final UserAvatarInfo avatarInfo;
  final String? roleLabel;
  final Color? nameColor;
  final EnterpriseAccount? enterpriseAccount;
  final String? accountTypeLabel;
  final String? deviceId;
  final String? deviceInfoCopyText;
  final int? userLevel;
  final String? displayName;
}

class _SenderMeta {
  const _SenderMeta({
    this.mobile,
    this.gender,
    this.deviceName,
    this.deviceId,
    this.deviceInfoCopyText,
  });

  final dynamic mobile;
  final int? gender;
  // Keep for hot-reload compatibility with previous class shape.
  final String? deviceName;
  final String? deviceId;
  final String? deviceInfoCopyText;
}

enum _AvatarMenuAction {
  at,
  mute,
  viewHistory,
  viewCloudHistory,
  revokeMessages,
  remove,
}

class _AvatarMenuPermissions {
  const _AvatarMenuPermissions({
    required this.teamId,
    required this.canMute,
    required this.canRemove,
    required this.isMuted,
  });

  final String teamId;
  final bool canMute;
  final bool canRemove;
  final bool isMuted;
}

class _AvatarMenuTargetState {
  const _AvatarMenuTargetState({required this.role, required this.isMuted});

  final NIMTeamMemberRole? role;
  final bool isMuted;
}

class ChatKitMessageItemState extends State<ChatKitMessageItem>
    with AutomaticKeepAliveClientMixin<ChatKitMessageItem> {
  static final RegExp _replyEmojiRegExp = RegExp(r'\[[^\[]{1,10}\]');

  int showTimeInterval = ChatKitClient.instance.chatUIConfig.showTimeInterval;

  static const maxReceiptNum = 100;

  static const errorCodeAIRegenNone = 107404;

  // Require most of the bubble to be visible before sending read receipts.
  static const double _minVisibleFractionForRead = 0.75;
  static const String _audioToTextExtensionKey = 'nimAudioToText';
  static const String _audioToTextTextKey = 'text';
  static const String _audioToTextVisibleKey = 'visible';

  final subscriptions = <StreamSubscription>[];

  late UserAvatarInfo _userAvatarInfo = widget.chatMessage.nimMessage.senderId!
      .getCacheAvatar(widget.chatMessage.nimMessage.senderId!);

  MessageItemConfig _getMessageItemConfig(NIMMessage message) {
    if (message.messageType == NIMMessageType.image ||
        message.messageType == NIMMessageType.video ||
        message.messageType == NIMMessageType.location) {
      return MessageItemConfig(showMsgCommonBg: false);
    } else if (message.messageType == NIMMessageType.file) {
      return MessageItemConfig(
          showMsgCommonBg: false, showMsgLoadingState: true);
    }
    if (message.messageType == NIMMessageType.custom) {
      final money = _parseMoneyMessage(message);
      if (money != null) {
        return MessageItemConfig(showMsgCommonBg: false);
      }
    }
    return MessageItemConfig();
  }

  ChatMoneyMessage? _parseMoneyMessage(NIMMessage message) {
    final attachment = message.attachment;
    String? raw;
    try {
      raw = attachment?.raw;
    } catch (_) {
      raw = null;
    }
    return ChatMoneyMessage.fromAttachment(
      customMessageKey: message.text,
      raw: raw,
      fallbackSenderId: message.senderId,
      fallbackCreateTime: message.createTime,
    );
  }

  bool isSelf() {
    if (ChatMessageHelper.isReceivedMessageFromAi(
        widget.chatMessage.nimMessage)) {
      return false;
    }
    return widget.chatMessage.nimMessage.isSelf == true;
  }

  ChatKitMessagePopMenu? _popMenu;

  final bool _isDesktopPlatform =
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;
  final bool _isWindowsOrMacDesktop = Platform.isWindows || Platform.isMacOS;
  final DesktopLayoutPreferences _desktopLayoutPreferences =
      DesktopLayoutPreferences.instance;
  bool _desktopQuickPanelExpanded =
      DesktopLayoutPreferences.instance.quickAccountPanelExpanded;
  bool _reportedVisible = false;
  bool _childKeepAlive = false;
  bool _autoTranslateEnabled = false;
  bool _autoTranslateScheduled = false;
  bool _isDisposed = false;
  bool _desktopShowAccountType = DesktopSenderLabelPreferences.showAccountType;
  bool _desktopShowDeviceInfo = DesktopSenderLabelPreferences.showDeviceInfo;
  late final VoidCallback _autoTranslateListener;
  late final VoidCallback _desktopAccountTypeListener;
  late final VoidCallback _desktopDeviceInfoListener;

  void _handleInlineVideoKeepAlive(bool keepAlive) {
    if (_childKeepAlive == keepAlive) {
      return;
    }
    if (!mounted) {
      return;
    }
    _childKeepAlive = keepAlive;
    updateKeepAlive();
  }

  bool isTeam() {
    final type = widget.chatMessage.nimMessage.conversationType;
    return type == NIMConversationType.team ||
        type == NIMConversationType.superTeam;
  }

  bool _showMsgAck(ChatMessage message) {
    if (message.nimMessage.conversationType == NIMConversationType.p2p &&
        widget.chatUIConfig?.showP2pMessageStatus == false) {
      return false;
    }
    if (message.nimMessage.conversationType == NIMConversationType.team &&
        widget.chatUIConfig?.showTeamMessageStatus == false) {
      return false;
    }
    return message.nimMessage.messageConfig?.readReceiptEnabled == true &&
        (widget.teamInfo?.memberCount ?? 0) < maxReceiptNum;
  }

  int _getProcess(ChatMessage message) {
    if (widget.chatMessage.nimMessage.conversationType ==
        NIMConversationType.p2p) {
      int receiptTime = context.watch<ChatViewModel>().receiptTime;
      if (receiptTime >= message.nimMessage.createTime!) {
        return 1;
      } else {
        return 0;
      }
    }
    if (message.ackCount != null) {
      return message.ackCount! >= 1 ? 1 : 0;
    }
    return 0;
  }

  int _getAllAck(ChatMessage message) {
    if (message.nimMessage.conversationType == NIMConversationType.p2p) {
      return 1;
    }
    if (message.ackCount != null && message.unAckCount != null) {
      return 1;
      // return message.ackCount! + message.unAckCount!;
    }
    return 0;
  }

  double getMaxWidth(bool isSelect, {double? availableWidth}) {
    final mediaWidth = MediaQuery.of(context).size.width;
    final double baseWidth;
    if (_isDesktopPlatform) {
      final double widthFactor = _desktopQuickPanelExpanded ? 0.45 : 0.65;
      // 使用桌面基准宽度做上限，避免超宽窗口下消息继续变长。
      final desktopCapWidth =
          DesktopLayoutPreferences.splitContentBaseWidth * widthFactor;
      if (availableWidth != null &&
          availableWidth.isFinite &&
          availableWidth > 0) {
        baseWidth = math.min(availableWidth, desktopCapWidth);
      } else {
        baseWidth = desktopCapWidth;
      }
    } else {
      // 移动端保持原始逻辑：按整屏宽度计算。
      baseWidth = mediaWidth;
    }
    final double deduction = (isSelect ? 135 : 110) +
        (ChatMessageHelper.isReceivedMessageFromAi(
                widget.chatMessage.nimMessage)
            ? 7
            : 0);
    final double width = baseWidth - deduction;
    if (width <= 0) {
      return baseWidth;
    }
    return math.min(width, baseWidth);
  }

  bool showNickname() {
    return isTeam() && !isSelf();
  }

  _onLongPress(BuildContext context, {Offset? triggerPosition}) async {
    //如果是正在流式消息，Stream 或者PlaceHolder 长按无反应
    if (ChatMessageHelper.isReceivedMessageFromAi(
            widget.chatMessage.nimMessage) &&
        (widget.chatMessage.nimMessage.aiConfig?.aiStreamStatus ==
                V2NIMMessageAIStreamStatus
                    .V2NIM_MESSAGE_AI_STREAM_STATUS_STREAMING ||
            widget.chatMessage.nimMessage.aiConfig?.aiStreamStatus ==
                V2NIMMessageAIStreamStatus
                    .V2NIM_MESSAGE_AI_STREAM_STATUS_PLACEHOLDER)) {
      return;
    }
    _popMenu?.clean();
    _popMenu = null;
    int v = await ConfigRepo.getAudioPlayModel();
    bool voiceFromSpeaker = v == ConfigRepo.audioPlayOutside;
    Rect? anchorRect;
    if (NavigationHelper.isDesktop && triggerPosition != null) {
      anchorRect =
          Rect.fromCenter(center: triggerPosition, width: 2, height: 2);
    }
    _popMenu = ChatKitMessagePopMenu(
      widget.chatMessage,
      voiceFromSpeaker,
      context,
      popMenuAction: widget.popMenuAction,
      chatUIConfig: widget.chatUIConfig,
      desktopMenuYOffset: NavigationHelper.isDesktop ? 0 : null,
      initialRect: anchorRect,
    );
    _popMenu!.show();
  }

  bool _showReeditText(RevokedMessageInfo? revokedMessageInfo) {
    return revokedMessageInfo != null;
  }

  Widget _buildRevokedMessage(ChatMessage message) {
    RevokedMessageInfo? revokedMessageInfo;
    Map<String, dynamic>? localExtension;
    if (message.nimMessage.localExtension?.isNotEmpty == true) {
      final decoded = jsonDecode(message.nimMessage.localExtension!);
      if (decoded is Map) {
        localExtension = <String, dynamic>{};
        decoded.forEach((key, value) {
          localExtension![key.toString()] = value;
        });
      }
    }
    Map<String, dynamic>? revokeContent;
    if ((localExtension?[ChatMessage.keyRevokeMsgContent] is Map) &&
        (localExtension?[ChatMessage.keyRevokeMsgContent] as Map?)
                ?.isNotEmpty ==
            true) {
      final rawRevokeContent =
          (localExtension![ChatMessage.keyRevokeMsgContent] as Map);
      revokeContent = <String, dynamic>{};
      rawRevokeContent.forEach((key, value) {
        revokeContent![key.toString()] = value;
      });
      revokedMessageInfo =
          RevokedMessageInfo.fromMap(revokeContent.cast<String, dynamic>());
    }
    final displayText = message.nimMessage.text?.isNotEmpty == true
        ? message.nimMessage.text!
        : S.of().chatMessageHaveBeenRevoked;
    final canReedit = _showReeditText(revokedMessageInfo);
    final baseStyle = TextStyle(fontSize: 12, color: '#999999'.toColor());
    final children = <Widget>[
      Text(displayText, style: baseStyle),
    ];
    if (canReedit) {
      children.add(GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          context.read<ChatViewModel>().reeditMessage = revokedMessageInfo;
        },
        child: Text(S.of().chatMessageReedit,
            style: baseStyle.copyWith(color: '#1861DF'.toColor())),
      ));
    }
    return Align(
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.only(left: 16, top: 12, right: 16, bottom: 8),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: children,
        ),
      ),
    );
  }

  NIMMessageRefer? _getReplyMessageRefer(ChatMessage message) {
    if (message.nimMessage.threadReply != null &&
        message.nimMessage.threadReply?.messageClientId?.isNotEmpty == true) {
      return message.nimMessage.threadReply;
    }
    var remoteExtension = null;
    if (message.nimMessage.serverExtension?.isNotEmpty == true) {
      remoteExtension = jsonDecode(message.nimMessage.serverExtension!);
    }
    var replyMessageInfoMap =
        remoteExtension?[ChatMessage.keyReplyMsgKey] as Map?;
    if (replyMessageInfoMap != null) {
      final info =
          ReplyMessageInfo.fromMap(replyMessageInfoMap.cast<String, dynamic>());

      return NIMMessageRefer(
          senderId: info.from,
          conversationId: info.to,
          receiverId: info.receiverId,
          messageClientId: info.idClient,
          messageServerId: info.idServer,
          conversationType: ConversationTypeEx.getTypeFromValue(info.scene),
          createTime: info.time);
    }
    return null;
  }

  bool _showReplyMessage(ChatMessage message) {
    return _getReplyMessageRefer(message)?.messageClientId?.isNotEmpty == true;
  }

  Widget _buildMessageReply(ChatMessage message) {
    NIMMessageRefer? messageRefer = _getReplyMessageRefer(message);
    return Container(
        padding: const EdgeInsets.only(left: 16, top: 12, right: 16),
        child: GestureDetector(
          child: FutureBuilder<String>(
            future: ChatMessageHelper.getReplayMessageText(
                context, messageRefer!, message.nimMessage.conversationId!),
            builder: (context, snapshot) {
              return Text.rich(
                TextSpan(
                  children: _buildReplyPreviewSpans(
                    '| ${snapshot.data ?? ''}',
                    TextStyle(fontSize: 13, color: '#929299'.toColor()),
                  ),
                ),
                textWidthBasis: TextWidthBasis.parent,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              );
            },
          ),
          onTap: () {
            widget.scrollToIndex(messageRefer);
          },
        ));
  }

  List<InlineSpan> _buildReplyPreviewSpans(String text, TextStyle style) {
    final spans = <InlineSpan>[];
    final matches = _replyEmojiRegExp.allMatches(text);
    if (matches.isEmpty) {
      return [TextSpan(text: text, style: style)];
    }

    var start = 0;
    for (final match in matches) {
      if (match.start > start) {
        spans.add(TextSpan(
          text: text.substring(start, match.start),
          style: style,
        ));
      }
      final tag = match.group(0);
      final emojiSpan = _buildReplyEmojiSpan(tag, style);
      if (emojiSpan != null) {
        spans.add(emojiSpan);
      } else if (tag != null && tag.isNotEmpty) {
        spans.add(TextSpan(text: tag, style: style));
      }
      start = match.end;
    }

    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: style));
    }
    return spans;
  }

  WidgetSpan? _buildReplyEmojiSpan(String? tag, TextStyle style) {
    final emoji = EmojiUtil.instance.emojiMap[tag ?? ''];
    if (emoji == null) {
      return null;
    }
    final fontSize = style.fontSize ?? 13;
    final size = (fontSize * 1.2).clamp(14.0, 18.0).toDouble();
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: CommonImage.asset(
        emoji.source,
        package: kPackage,
        width: size,
        height: size,
      ),
    );
  }

  Widget _buildMessage(ChatMessage message) {
    var messageItemBuilder = widget.messageBuilder;
    switch (message.nimMessage.messageType) {
      case NIMMessageType.text:
        if (messageItemBuilder?.textMessageBuilder != null) {
          return messageItemBuilder!.textMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageTextItem(
          message: message.nimMessage,
          chatUIConfig: widget.chatUIConfig,
          onSecondaryTap: NavigationHelper.isDesktop
              ? (position) => _onMessageMenuRequest(context, position)
              : null,
        );
      case NIMMessageType.audio:
        if (messageItemBuilder?.audioMessageBuilder != null) {
          return messageItemBuilder!.audioMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageAudioItem(
          message: message.nimMessage,
          onSecondaryTap: NavigationHelper.isDesktop
              ? (position) => _onMessageMenuRequest(context, position)
              : null,
        );
      case NIMMessageType.image:
        if (messageItemBuilder?.imageMessageBuilder != null) {
          return messageItemBuilder!.imageMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageImageItem(
          message: message.nimMessage,
          chatUIConfig: widget.chatUIConfig,
          onSecondaryTap: NavigationHelper.isDesktop
              ? (position) => _onMessageMenuRequest(context, position)
              : null,
        );
      case NIMMessageType.video:
        if (messageItemBuilder?.videoMessageBuilder != null) {
          return messageItemBuilder!.videoMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageVideoItem(
          message: message.nimMessage,
          keepAliveChanged: _handleInlineVideoKeepAlive,
        );
      case NIMMessageType.notification:
        if (NotifyHelper.shouldPurgeNotification(message.nimMessage)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            NotifyHelper.purgeNotificationLocally(message.nimMessage);
          });
          return Container();
        }
        //如果被过滤，则返回空Widget
        if (!_filterNotification(message.nimMessage)) {
          return Container();
        }
        if (messageItemBuilder?.notifyMessageBuilder != null) {
          return messageItemBuilder!.notifyMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageNotificationItem(message: message.nimMessage);
      case NIMMessageType.tip:
        if (messageItemBuilder?.tipsMessageBuilder != null) {
          return messageItemBuilder!.tipsMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageTipsItem(message: message.nimMessage);
      case NIMMessageType.file:
        if (messageItemBuilder?.fileMessageBuilder != null) {
          return messageItemBuilder!.fileMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageFileItem(message: message.nimMessage);

      case NIMMessageType.call:
        if (messageItemBuilder?.avChatMessageBuilder != null) {
          return messageItemBuilder!.avChatMessageBuilder!
              .call(message.nimMessage);
        }
        return ChatKitMessageAvChatItem(message: message.nimMessage);

      case NIMMessageType.location:
      default:
        if (message.nimMessage.messageType == NIMMessageType.location &&
            messageItemBuilder?.locationMessageBuilder != null) {
          return messageItemBuilder!.locationMessageBuilder!
              .call(message.nimMessage);
        }
        if (message.nimMessage.messageType == NIMMessageType.custom) {
          final claimTip =
              RedPacketClaimTipData.fromMessage(message.nimMessage);
          if (claimTip != null) {
            return ChatKitMessageTipsItem(message: message.nimMessage);
          }
          final revokeMessage =
              RevokeCustomMessageData.fromMessage(message.nimMessage);
          if (revokeMessage != null) {
            return ChatKitMessageTipsItem(message: message.nimMessage);
          }
          final money = _parseMoneyMessage(message.nimMessage);
          if (money != null) {
            return ChatKitMessageMoneyItem(
              money: money,
              isSelf: isSelf(),
              senderDisplayName: _userAvatarInfo.name.isNotEmpty
                  ? _userAvatarInfo.name
                  : message.nimMessage.senderId,
              onRedPacketGrab: () =>
                  _handleRedPacketGrab(message.nimMessage, money),
              onActionTap: () =>
                  _handleMoneyMessageTap(message.nimMessage, money),
              onRejectTap: money.canRejectTransfer(IMKitClient.account() ?? '')
                  ? () => _handleMoneyMessageReject(message.nimMessage, money)
                  : null,
              onRemindTap: money.isTransfer && money.isPending && isSelf()
                  ? () async {
                      context.read<ChatViewModel>().sendTextMessage(
                            S.of().moneyTransferRemindMessage,
                          );
                    }
                  : null,
            );
          }
          final userCard = UserCardAttachment.fromMessage(message.nimMessage);
          if (userCard != null) {
            return ChatKitMessageUserCardItem(
                message: message.nimMessage, userCard: userCard);
          }
          final sticker = StickerAttachment.fromMessage(message.nimMessage);
          if (sticker != null) {
            return ChatKitMessageStickerItem(
                message: message.nimMessage, sticker: sticker);
          }
          var mergedMessage =
              MergeMessageHelper.parseMergeMessage(message.nimMessage);
          var multiLineMap =
              MessageHelper.parseMultiLineMessage(message.nimMessage);
          var multiLineTitle = multiLineMap?[ChatMessage.keyMultiLineTitle];
          var multiLineBody = multiLineMap?[ChatMessage.keyMultiLineBody];
          if (mergedMessage != null) {
            if (messageItemBuilder?.mergedMessageBuilder != null) {
              return messageItemBuilder!.mergedMessageBuilder!
                  .call(message.nimMessage);
            }
            return ChatKitMessageMergedItem(
                message: message.nimMessage,
                mergedMessage: mergedMessage,
                chatUIConfig: widget.chatUIConfig);
          } else if (multiLineTitle != null) {
            return ChatKitMessageMultiLineItem(
              message: message.nimMessage,
              chatUIConfig: widget.chatUIConfig,
              title: multiLineTitle,
              body: multiLineBody,
            );
          }
        }

        ///插件消息
        Widget? pluginBuilder = NimPluginCoreKit()
            .messageBuilderPool
            .buildMessageContent(context, message.nimMessage);
        if (pluginBuilder != null) {
          return pluginBuilder;
        }
        if (messageItemBuilder?.extendBuilder != null) {
          if (messageItemBuilder
                  ?.extendBuilder![message.nimMessage.messageType] !=
              null) {
            return messageItemBuilder!.extendBuilder![
                message.nimMessage.messageType]!(message.nimMessage);
          }
        }
        return ChatKitMessageNonsupportItem();
    }
  }

  String? _resolveTradeNo(NIMMessage nimMessage, ChatMoneyMessage money) {
    final tradeNo = money.tradeNo ?? MoneyApiService.resolveTradeNo(nimMessage);
    if (tradeNo == null || tradeNo.isEmpty) {
      return null;
    }
    return tradeNo;
  }

  Future<bool> _toastRedPacketGrabBlocked(
    ChatMoneyMessage money,
    String accountId,
  ) async {
    if (!money.isRedPacket) {
      return false;
    }
    if (money.isRedPacketExpiredForDisplay(accountId)) {
      ChatToast.toast(S.of().moneyRedPacketExpiredOver24Hours);
      return true;
    }
    final state = money.effectiveRedPacketState;
    if (state != null && await state.hasClaimedUser(accountId)) {
      ChatToast.toast(S.of().moneyBubbleClaimed);
      return true;
    }
    if (state != null) {
      final remain = double.tryParse(state.remainAmount) ?? 0;
      if (state.remainNum <= 0 || remain <= 0) {
        ChatToast.toast(S.of().moneyToastEmpty);
        return true;
      }
    }
    if (!money.isPending) {
      ChatToast.toast(S.of().moneyToastEmpty);
      return true;
    }
    return false;
  }

  Future<String?> _handleRedPacketGrab(
      NIMMessage nimMessage, ChatMoneyMessage money) async {
    final currentAccount = IMKitClient.account();
    if (currentAccount == null || currentAccount.isEmpty) {
      return null;
    }
    if (!await money.canTakeActionAsync(currentAccount)) {
      if (money.isTransfer) {
        if (money.isTransferExpired) {
          ChatToast.toast(
            MoneyApiService.receiveTransferMessageForCode(20004),
          );
        }
      } else {
        await _toastRedPacketGrabBlocked(money, currentAccount);
      }
      return null;
    }

    final tradeNo = _resolveTradeNo(nimMessage, money);
    if (tradeNo == null) {
      ChatToast.toast('消息无效，请稍后重试');
      return null;
    }

    int code;
    try {
      code = await MoneyApiService.grabRedPacket(tradeNo);
    } catch (error, stackTrace) {
      if (mounted) {
        ChatToast.toast('抢红包失败，请稍后重试');
      }
      return null;
    }
    if (!mounted) {
      return null;
    }
    if (code != MoneyApiService.success) {
      if (code == 20003) {
        money.markExpiredByAction();
        unawaited(MoneyPendingStore.instance.clearByTradeNo(tradeNo));
      }
      final message = MoneyApiService.grabRedPacketMessageForCode(code);
      ChatToast.toast(message);
      return null;
    }
    unawaited(MoneyPendingStore.instance.clearByTradeNo(tradeNo));
    if (mounted) {
      final senderName = _userAvatarInfo.name.isNotEmpty
          ? _userAvatarInfo.name
          : (nimMessage.senderId ?? money.senderId);
      unawaited(
        context.read<ChatViewModel>().sendRedPacketClaimTip(
              packetSenderId: money.senderId,
              packetSenderName: senderName,
            ),
      );
    }
    final amount = await _waitForRedPacketClaimAmountAfterGrab(
      nimMessage,
      currentAccount,
    );
    // 抢包接口已成功：等待消息更新后进入详情页，金额缺失时也视为成功。
    return amount ?? '';
  }

  Future<String?> _waitForRedPacketClaimAmountAfterGrab(
    NIMMessage nimMessage,
    String accountId,
  ) async {
    final clientId = nimMessage.messageClientId;

    Future<String?> resolveClaimedAmount(NIMMessage message) async {
      final money = _parseMoneyMessage(message);
      if (money == null) {
        return null;
      }
      if (!await money.hasUserClaimedRedPacket(accountId)) {
        return null;
      }
      return money.resolveClaimedBonusForUser(accountId);
    }

    if (await _hasRedPacketClaimInMessage(nimMessage, accountId)) {
      return resolveClaimedAmount(nimMessage);
    }
    if (clientId == null || clientId.isEmpty) {
      return null;
    }

    const timeout = Duration(seconds: 15);
    final completer = Completer<String?>();
    late StreamSubscription<List<NIMMessage>> subscription;
    Timer? timeoutTimer;

    void finish(String? amount) {
      if (completer.isCompleted) {
        return;
      }
      timeoutTimer?.cancel();
      unawaited(subscription.cancel());
      completer.complete(amount);
    }

    subscription =
        ChatServiceObserverRepo.observeModifyMessage().listen((msgList) {
      for (final message in msgList) {
        if (message.messageClientId != clientId) {
          continue;
        }
        unawaited(() async {
          if (!await _hasRedPacketClaimInMessage(message, accountId)) {
            return;
          }
          finish(await resolveClaimedAmount(message));
        }());
        return;
      }
    });

    timeoutTimer = Timer(timeout, () async {
      final result = await NimCore.instance.messageService.getMessageListByIds(
        messageClientIds: [clientId],
      );
      if (!result.isSuccess || result.data == null || result.data!.isEmpty) {
        finish('');
        return;
      }
      final latest = result.data!.first;
      if (await _hasRedPacketClaimInMessage(latest, accountId)) {
        finish(await resolveClaimedAmount(latest));
        return;
      }
      finish('');
    });

    return completer.future;
  }

  Future<bool> _hasRedPacketClaimInMessage(
    NIMMessage nimMessage,
    String accountId,
  ) async {
    final money = _parseMoneyMessage(nimMessage);
    if (money == null) {
      return false;
    }
    return money.hasUserClaimedRedPacket(accountId);
  }

  Future<bool?> _handleMoneyMessageTap(
      NIMMessage nimMessage, ChatMoneyMessage money) async {
    final currentAccount = IMKitClient.account();
    if (currentAccount == null || currentAccount.isEmpty) {
      return null;
    }
    if (!money.canTakeAction(currentAccount)) {
      if (money.isTransfer && money.isTransferExpired) {
        ChatToast.toast(
          MoneyApiService.receiveTransferMessageForCode(20004),
        );
      }
      return null;
    }

    final tradeNo = _resolveTradeNo(nimMessage, money);
    if (tradeNo == null) {
      ChatToast.toast('消息无效，请稍后重试');
      return null;
    }

    if (money.isRedPacket) {
      final amount = await _handleRedPacketGrab(nimMessage, money);
      return amount != null && amount.isNotEmpty;
    }

    final code = await MoneyApiService.receiveTransfer(tradeNo);
    if (!mounted) {
      return null;
    }
    if (code == MoneyApiService.success) {
      unawaited(MoneyPendingStore.instance.clearByTradeNo(tradeNo));
      ChatToast.toast(
        MoneyApiService.receiveTransferMessageForCode(code),
      );
      return true;
    }
    if (code == 20004) {
      money.markExpiredByAction();
      unawaited(MoneyPendingStore.instance.clearByTradeNo(tradeNo));
    }
    ChatToast.toast(
      MoneyApiService.receiveTransferMessageForCode(code),
    );
    return false;
  }

  Future<bool?> _handleMoneyMessageReject(
      NIMMessage nimMessage, ChatMoneyMessage money) async {
    final currentAccount = IMKitClient.account();
    if (currentAccount == null || currentAccount.isEmpty) {
      return null;
    }
    if (!money.canRejectTransfer(currentAccount)) {
      return null;
    }

    final tradeNo = _resolveTradeNo(nimMessage, money);
    if (tradeNo == null) {
      ChatToast.toast('消息无效，请稍后重试');
      return null;
    }

    final code = await MoneyApiService.rejectTransfer(tradeNo);
    if (!mounted) {
      return null;
    }
    if (code == MoneyApiService.success) {
      unawaited(MoneyPendingStore.instance.clearByTradeNo(tradeNo));
      ChatToast.toast(
        MoneyApiService.rejectTransferMessageForCode(code),
      );
      return true;
    }
    if (code == 20004) {
      money.markExpiredByAction();
      unawaited(MoneyPendingStore.instance.clearByTradeNo(tradeNo));
    }
    ChatToast.toast(
      MoneyApiService.rejectTransferMessageForCode(code),
    );
    return false;
  }

  ///过滤消息
  ///返回结果为是否展示
  bool _filterNotification(NIMMessage message) {
    if (NotifyHelper.shouldPurgeNotification(message)) {
      return false;
    }
    if (message.attachment is NIMMessageNotificationAttachment) {
      NIMMessageNotificationAttachment attachment =
          message.attachment as NIMMessageNotificationAttachment;
      if (attachment.type == NIMMessageNotificationType.teamOwnerTransfer &&
          getIt<TeamProvider>().isGroupTeam(widget.teamInfo)) {
        return false;
      }
    }
    return true;
  }

  bool _showMessageStatus(ChatMessage message) {
    return message.nimMessage.sendingState == NIMMessageSendingState.sending ||
        message.nimMessage.sendingState == NIMMessageSendingState.failed ||
        message.nimMessage.conversationType == NIMConversationType.p2p ||
        message.nimMessage.messageConfig?.unreadEnabled == true;
  }

  String? _messageAckTooltip(ChatMessage message) {
    final type = message.nimMessage.conversationType;
    final isTeamConversation = type == NIMConversationType.team ||
        type == NIMConversationType.superTeam;
    if (!isTeamConversation) {
      return null;
    }

    final ackCount = message.ackCount ?? 0;
    final unAckCount = message.unAckCount;
    final strings = S.of(context);

    if (unAckCount != null) {
      if (ackCount <= 0 && unAckCount > 0) {
        return strings.chatMessageAckAllUnread;
      }
      if (unAckCount == 0 && ackCount > 0) {
        return strings.chatMessageAckAllRead;
      }
    }

    if (ackCount <= 0) {
      return strings.chatMessageAckAllUnread;
    }

    return strings.chatMessageAckReadCount(ackCount);
  }

  Widget _wrapMessageAckTooltip(ChatMessage message, Widget child) {
    final tooltip = _messageAckTooltip(message);
    if (tooltip == null || tooltip.isEmpty) {
      return child;
    }
    return Tooltip(
      message: tooltip,
      preferBelow: false,
      child: child,
    );
  }

  bool _shouldUseMessageHero(ChatMessage message) {
    final type = message.nimMessage.messageType;
    if (type == NIMMessageType.image || type == NIMMessageType.video) {
      return false;
    }
    if (_parseMoneyMessage(message.nimMessage) != null) {
      return false;
    }
    return true;
  }

  Widget _buildMessageBubble(bool isMultiSelected, {double? maxWidth}) {
    final Widget bubbleContent = Material(
      color: Colors.transparent,
      child: Container(
        decoration: _getMessageDecoration(),
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? getMaxWidth(isMultiSelected),
        ),
        child: Builder(
          builder: (context) {
            return GestureDetector(
              child: IgnorePointer(
                ignoring: isMultiSelected,
                child: Container(
                  color: Colors.transparent,
                  child: widget.chatMessage.isRevoke
                      ? _buildRevokedMessage(widget.chatMessage)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_showReplyMessage(widget.chatMessage))
                              _buildMessageReply(widget.chatMessage),
                            _buildMessage(widget.chatMessage)
                          ],
                        ),
                ),
              ),
              onTap: widget.onMessageItemClick != null
                  ? () {
                      widget.onMessageItemClick?.call(widget.chatMessage);
                    }
                  : null,
              onLongPressStart: (details) {
                _lastMenuTriggerPosition = details.globalPosition;
              },
              onLongPress: () =>
                  _onMessageMenuRequest(context, _lastMenuTriggerPosition),
              onSecondaryTapDown: NavigationHelper.isDesktop
                  ? (details) {
                      _lastMenuTriggerPosition = details.globalPosition;
                    }
                  : null,
              onSecondaryTap: NavigationHelper.isDesktop
                  ? () =>
                      _onMessageMenuRequest(context, _lastMenuTriggerPosition)
                  : null,
            );
          },
        ),
      ),
    );

    if (_shouldUseMessageHero(widget.chatMessage)) {
      return Hero(
        tag: ChatKitMessagePopMenu.heroTagForMessage(widget.chatMessage),
        createRectTween: (begin, end) =>
            MaterialRectArcTween(begin: begin, end: end),
        child: bubbleContent,
      );
    }

    return bubbleContent;
  }

  void _onVisibleChange(VisibilityInfo info) {
    //可见并且未发送回执的时候发送回执
    if (info.visibleFraction >= _minVisibleFractionForRead &&
        widget.chatMessage.nimMessage.isSelf != true) {
      final chatViewModel = context.read<ChatViewModel>();
      if (!chatViewModel.allowMarkReadReceipts) {
        return;
      }
      if (widget.chatMessage.nimMessage.conversationType ==
              NIMConversationType.team &&
          widget.chatMessage.nimMessage.messageConfig?.readReceiptEnabled ==
              true &&
          widget.chatMessage.nimMessage.messageStatus?.readReceiptSent !=
              true) {
        chatViewModel.sendTeamMessageReceipt(widget.chatMessage);
      } else if (widget.chatMessage.nimMessage.conversationType ==
          NIMConversationType.p2p) {
        chatViewModel.sendMessageP2PReceipt(widget.chatMessage.nimMessage);
      }
      if (!_reportedVisible && widget.onMessageVisible != null) {
        _reportedVisible = true;
        widget.onMessageVisible!(widget.chatMessage);
      }
    }
  }

  Widget _getMessageStatus(ChatMessage message) {
    if (message.nimMessage.sendingState == NIMMessageSendingState.sending &&
        _getMessageItemConfig(message.nimMessage).showMsgLoadingState) {
      return SizedBox(
        child: CircularProgressIndicator(
          backgroundColor: Colors.grey[200],
          valueColor: const AlwaysStoppedAnimation(Colors.blue),
          strokeWidth: 2,
        ),
        width: 16,
        height: 16,
      );
    } else if (message.nimMessage.sendingState ==
        NIMMessageSendingState.failed) {
      return GestureDetector(
        onTap: () {
          if (widget.onTapFailedMessage != null) {
            widget.onTapFailedMessage!(message);
          }
        },
        child: CommonSvgPicture.asset('images/ic_failed.svg',
            package: kPackage, width: 16, height: 16),
      );
    } else if (_showMsgAck(message)) {
      bool isNormalAccount =
          (getIt<IMLoginService>().userInfo?.gender ?? CustomUserType.normal) ==
              CustomUserType.normal;
      if (isNormalAccount) {
        return Container();
      }
      return InkWell(
        onTap: () async {
          ///多选模式下不可点击
          if (context.read<ChatViewModel>().isMultiSelected) {
            return;
          }
          if (message.nimMessage.conversationType == NIMConversationType.team &&
              message.unAckCount != null &&
              message.unAckCount! > 0) {
            NIMTeamMessageReadReceiptDetail? receiptDetail;
            if (Platform.isIOS) {
              // TODO IOS解除屏蔽
              receiptDetail = null;
            } else {
              receiptDetail =
                  await ChatMessageRepo.fetchTeamMessageReceiptDetail(
                      widget.chatMessage.nimMessage);
            }
            if (receiptDetail != null) {
              widget.chatMessage.ackCount =
                  receiptDetail.readReceipt?.readCount;
              widget.chatMessage.unAckCount =
                  receiptDetail.readReceipt?.unreadCount;
            }
            if (!mounted) {
              return;
            }
            await _openMessageAckPage(message, receiptDetail);
          }
        },
        child: _wrapMessageAckTooltip(
          message,
          ProgressRing(
            size: 16,
            progress: _getProcess(message),
            max: _getAllAck(message),
            startImage: CommonSvgPicture.asset('images/ic_unread.svg',
                package: kPackage),
            finishImage:
                CommonSvgPicture.asset('images/ic_read.svg', package: kPackage),
          ),
        ),
      );
    } else {
      return Container();
    }
  }

  Color? _getBgColor() {
    if (widget.chatMessage.getPinAccId() != null) {
      return widget.chatUIConfig?.signalBgColor ?? '#FFFBEA'.toColor();
    }
    return null;
  }

  //PIN消息时候展示
  Future<String> _getUserName(String accId) async {
    if (accId == getIt<IMLoginService>().userInfo!.accountId) {
      return S.of(context).chatMessageYou;
    }
    if (widget.chatMessage.nimMessage.conversationType ==
        NIMConversationType.team) {
      var teamId = await _getTeamIdByConversationId();
      return getUserNickInTeam(teamId, accId);
    } else {
      return accId.getUserName();
    }
  }

  void _refreshSenderAvatarInfo() {
    final senderId = widget.chatMessage.nimMessage.senderId;
    if (senderId?.isNotEmpty != true) {
      return;
    }
    _userAvatarInfo = senderId!.getCacheAvatar(senderId);
  }

  // 根据ConversationID 获取TeamId
  Future<String> _getTeamIdByConversationId() async {
    var teamId = widget.teamInfo?.teamId;
    if (teamId == null) {
      teamId = (await NimCore.instance.conversationIdUtil.conversationTargetId(
              widget.chatMessage.nimMessage.conversationId!))
          .data;
    }
    return teamId!;
  }

  Future<_SenderInfo> _getSenderInfo(NIMMessage message) async {
    if (ChatMessageHelper.isReceivedMessageFromAi(message)) {
      final aiAccount = message.aiConfig?.accountId;
      final aiUser = aiAccount == null
          ? null
          : AIUserManager.instance.getAIUserById(aiAccount);
      final name = aiUser?.name ?? aiUser?.accountId ?? '';
      _userAvatarInfo =
          UserAvatarInfo(name, avatar: aiUser?.avatar, avatarName: name);
      return _SenderInfo(avatarInfo: _userAvatarInfo);
    }

    final accId = message.senderId;
    if (accId == null || accId.isEmpty) {
      return _SenderInfo(avatarInfo: _userAvatarInfo);
    }

    final selfAccount = getIt<IMLoginService>().userInfo?.accountId;
    String? teamId;
    if (isTeam()) {
      teamId = await _getTeamIdByConversationId();
    }
    String displayName;
    if (accId == selfAccount) {
      displayName =
          mounted ? S.of(context).chatMessageYou : (selfAccount ?? '');
    } else if (teamId != null) {
      displayName = await getUserNickInTeam(teamId, accId);
    } else {
      displayName = await accId.getUserName();
    }

    final avatar = await accId.getAvatar();
    final enterpriseAccount = await accId.getEnterpriseAccount();
    final avatarName = await accId.getUserName(needAlias: false);
    _userAvatarInfo =
        UserAvatarInfo(displayName, avatar: avatar, avatarName: avatarName);

    final senderMeta =
        await _extractSenderMetaFromMessage(message, accId, teamId: teamId);
    final int? userLevel = _parseUserLevelFromMobile(senderMeta.mobile);
    final String? accountTypeLabel = _accountTypeLabelByGender(
      senderMeta.gender,
      isSelfMessage: accId == selfAccount,
    );
    final String? deviceId = senderMeta.deviceId;
    final String? deviceInfoCopyText = senderMeta.deviceInfoCopyText;

    final roleLabel =
        await _resolveTeamRoleLabel(message, accId, teamId: teamId);
    Color? nameColor;
    if (roleLabel != null) {
      nameColor = '#FF4D4F'.toColor();
    }
    return _SenderInfo(
        avatarInfo: _userAvatarInfo,
        roleLabel: roleLabel,
        nameColor: nameColor,
        enterpriseAccount: enterpriseAccount,
        accountTypeLabel: accountTypeLabel,
        deviceId: deviceId,
        deviceInfoCopyText: deviceInfoCopyText,
        userLevel: userLevel,
        displayName: displayName);
  }

  Future<_SenderMeta> _extractSenderMetaFromMessage(
      NIMMessage message, String accId,
      {String? teamId}) async {
    try {
      UserInfoWithTeam? teamMember;
      if (teamId != null && teamId.isNotEmpty) {
        teamMember = NIMChatCache.instance.getTeamMember(accId, teamId);
        if (teamMember == null) {
          await getTeamMemberListByIdsDedup(
              teamId, _currentTeamType(), [accId]);
          teamMember = NIMChatCache.instance.getTeamMember(accId, teamId);
        }
      }

      final contact =
          await getIt<ContactProvider>().getContact(accId, needFriend: false);
      dynamic mobile = contact?.user.mobile;
      int? gender = contact?.user.gender;
      mobile ??= teamMember?.userInfo?.mobile;
      gender ??= teamMember?.userInfo?.gender;
      if ((mobile == null || (mobile is String && mobile.trim().isEmpty)) ||
          gender == null) {
        final messageMeta = _extractSenderMetaFromServerExtension(message);
        mobile ??= messageMeta.mobile;
        gender ??= messageMeta.gender;
        return _SenderMeta(
          mobile: mobile,
          gender: gender,
          deviceId: messageMeta.deviceId,
          deviceInfoCopyText: messageMeta.deviceInfoCopyText,
        );
      }
      final messageMeta = _extractSenderMetaFromServerExtension(message);
      return _SenderMeta(
        mobile: mobile,
        gender: gender,
        deviceId: messageMeta.deviceId,
        deviceInfoCopyText: messageMeta.deviceInfoCopyText,
      );
    } catch (_) {
      return _extractSenderMetaFromServerExtension(message);
    }
  }

  _SenderMeta _extractSenderMetaFromServerExtension(NIMMessage message) {
    final extension = message.serverExtension;
    if (extension == null || extension.isEmpty) {
      return const _SenderMeta();
    }
    try {
      final decoded = jsonDecode(extension);
      if (decoded is! Map) {
        return const _SenderMeta();
      }
      final dynamic rawMobile = decoded['mobile'];
      final dynamic rawGender = decoded['gender'] ?? decoded['userType'];
      final dynamic rawDevice = decoded['d'];

      int? gender;
      if (rawGender is int) {
        gender = rawGender;
      } else if (rawGender is num) {
        gender = rawGender.toInt();
      } else if (rawGender is String) {
        gender = int.tryParse(rawGender.trim());
      }
      return _SenderMeta(
        mobile: rawMobile,
        gender: gender,
        deviceId: _buildDeviceId(rawDevice),
        deviceInfoCopyText: _buildDeviceInfoCopyText(rawDevice),
      );
    } catch (_) {
      return const _SenderMeta();
    }
  }

  String? _buildDeviceId(dynamic rawDevice) {
    if (rawDevice is! Map) {
      return null;
    }
    final dynamic rawClientId = rawDevice['clientId'];
    if (rawClientId == null) {
      return null;
    }
    final deviceId = rawClientId.toString().trim();
    if (deviceId.isEmpty) {
      return null;
    }
    return deviceId;
  }

  String? _buildDeviceInfoCopyText(dynamic rawDevice) {
    if (rawDevice is! Map) {
      return null;
    }
    final deviceName = rawDevice['type']?.toString().trim() ?? '';
    final deviceId = rawDevice['clientId']?.toString().trim() ?? '';
    final os = rawDevice['os']?.toString().trim() ?? '';
    final clientIp = rawDevice['clientIp']?.toString().trim() ?? '';

    final parts = <String>[];
    if (deviceName.isNotEmpty) {
      parts.add('deviceName: $deviceName');
    }
    if (deviceId.isNotEmpty) {
      parts.add('deviceId: $deviceId');
    }
    if (os.isNotEmpty) {
      parts.add('os: $os');
    }
    if (clientIp.isNotEmpty) {
      parts.add('clientIp: $clientIp');
    }
    if (parts.isEmpty) {
      return null;
    }
    return parts.join(', ');
  }

  int? _parseUserLevelFromMobile(dynamic mobile) {
    return MemberLevel.parse(mobile);
  }

  String? _accountTypeLabelByGender(int? gender,
      {required bool isSelfMessage}) {
    if (isSelfMessage || gender == null || gender == CustomUserType.system) {
      return null;
    }
    if (gender == CustomUserType.admin) {
      return S.of(context).chatAccountTypeInternal;
    }
    if (gender == CustomUserType.normal) {
      return S.of(context).chatAccountTypeNormal;
    }
    return null;
  }

  Widget _buildDesktopSenderName(
      String name, _SenderInfo senderInfo, Color fallbackColor) {
    final displayName = senderInfo.displayName ?? name;
    return MemberLevelName(
      name: displayName,
      accountId: widget.chatMessage.nimMessage.senderId,
      level: senderInfo.userLevel,
      forceRedColor: senderInfo.roleLabel != null,
    );
  }

  Future<String?> _resolveTeamRoleLabel(NIMMessage message, String senderId,
      {String? teamId}) async {
    try {
      if (!isTeam()) {
        return null;
      }

      final resolvedTeamId = teamId ?? await _getTeamIdByConversationId();
      if (resolvedTeamId.isEmpty) {
        return null;
      }

      NIMTeamMemberRole? role;
      final cachedMember =
          NIMChatCache.instance.getTeamMember(senderId, resolvedTeamId);
      role = cachedMember?.teamInfo.memberRole;

      if (role == null) {
        final teamType = widget.teamInfo?.teamType ??
            (widget.chatMessage.nimMessage.conversationType ==
                    NIMConversationType.superTeam
                ? NIMTeamType.typeSuper
                : NIMTeamType.typeNormal);
        final memberResult = await getTeamMemberListByIdsDedup(
            resolvedTeamId, teamType, [senderId]);
        if (memberResult.isSuccess && memberResult.data?.isNotEmpty == true) {
          role = memberResult.data!.first.memberRole;
        }
      }

      if (!mounted) {
        return null;
      }
      return _roleLabel(role);
    } catch (e, st) {
      LogUtils.instance.e('teamService', "${e.toString()} $st");
      return null;
    }
  }

  String? _roleLabel(NIMTeamMemberRole? role) {
    if (role == NIMTeamMemberRole.memberRoleOwner) {
      return S.of().chatSearchRoleOwner;
    }
    if (role == NIMTeamMemberRole.memberRoleManager) {
      return S.of().chatSearchRoleManager;
    }
    return null;
  }

  Widget _wrapAvatarWithMenu({required Widget child, String? accountId}) {
    if (!_shouldEnableAvatarContextMenu(accountId)) {
      return child;
    }
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTapDown: (details) {
        if (accountId != null) {
          _showAvatarContextMenu(details.globalPosition, accountId);
        }
      },
      child: child,
    );
  }

  bool _shouldEnableAvatarContextMenu(String? accountId) {
    if (!NavigationHelper.isDesktop || !isTeam()) {
      return false;
    }
    if (accountId == null || accountId.isEmpty) {
      return false;
    }
    if (ChatMessageHelper.isReceivedMessageFromAi(
        widget.chatMessage.nimMessage)) {
      return false;
    }
    return accountId != IMKitClient.account();
  }

  Future<void> _showAvatarContextMenu(Offset position, String accountId) async {
    if (!_shouldEnableAvatarContextMenu(accountId)) {
      return;
    }
    final permissions = await _resolveAvatarMenuPermissions(accountId);
    if (permissions == null) {
      return;
    }
    final strings = S.of(context);
    final menuItems = <PopupMenuEntry<_AvatarMenuAction>>[];
    menuItems.add(PopupMenuItem<_AvatarMenuAction>(
      value: _AvatarMenuAction.at,
      child: Text(strings.chatAvatarAt),
    ));
    if (permissions.canMute) {
      final muteLabel = permissions.isMuted
          ? strings.chatAvatarUnmuteMember
          : strings.chatAvatarMuteMember;
      menuItems.add(PopupMenuItem<_AvatarMenuAction>(
        value: _AvatarMenuAction.mute,
        child: Text(muteLabel),
      ));
    }
    menuItems.add(PopupMenuItem<_AvatarMenuAction>(
      value: _AvatarMenuAction.viewHistory,
      child: Text(strings.chatAvatarViewHistory),
    ));
    if (getIt<IMLoginService>().userInfo?.gender == CustomUserType.admin) {
      menuItems.add(PopupMenuItem<_AvatarMenuAction>(
        value: _AvatarMenuAction.viewCloudHistory,
        child: Text(strings.chatAvatarViewCloudHistory),
      ));
    }
    if (permissions.canRemove) {
      menuItems.add(PopupMenuItem<_AvatarMenuAction>(
        value: _AvatarMenuAction.revokeMessages,
        child: Text(strings.chatAvatarRevokeAllMessages),
      ));
      menuItems.add(PopupMenuItem<_AvatarMenuAction>(
        value: _AvatarMenuAction.remove,
        child: Text(strings.chatAvatarRemoveMember),
      ));
    }
    if (menuItems.isEmpty) {
      return;
    }
    final overlay = Overlay.of(context);
    final renderBox = overlay.context.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return;
    }
    final selection = await showMenu<_AvatarMenuAction>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        renderBox.size.width - position.dx,
        renderBox.size.height - position.dy,
      ),
      items: menuItems,
    );
    if (selection == null) {
      return;
    }
    switch (selection) {
      case _AvatarMenuAction.at:
        context
            .read<ChatViewModel>()
            .sendInputAction('at', {'accId': accountId});
        break;
      case _AvatarMenuAction.mute:
        await _handleMuteMember(
          permissions.teamId,
          accountId,
          mute: !permissions.isMuted,
        );
        break;
      case _AvatarMenuAction.viewHistory:
        await _handleViewMemberHistory(permissions.teamId, accountId,
            searchInCloud: false);
        break;
      case _AvatarMenuAction.viewCloudHistory:
        await _handleViewMemberHistory(permissions.teamId, accountId,
            searchInCloud: true);
        break;
      case _AvatarMenuAction.revokeMessages:
        await _handlePurgeMemberMessages(permissions.teamId, accountId);
        break;
      case _AvatarMenuAction.remove:
        await _handleRemoveMember(permissions.teamId, accountId);
        break;
    }
  }

  Future<_AvatarMenuPermissions?> _resolveAvatarMenuPermissions(
      String accountId) async {
    try {
      ChatViewModel? chatViewModel;
      try {
        chatViewModel = context.read<ChatViewModel>();
      } catch (_) {}
      final myRole =
          chatViewModel?.myTeamRole ?? NIMChatCache.instance.myTeamRole();
      // if (myRole != NIMTeamMemberRole.memberRoleOwner &&
      //     myRole != NIMTeamMemberRole.memberRoleManager) {
      //   return null;
      // }
      final teamId = await _getTeamIdByConversationId();
      final targetState = await _fetchAvatarMenuTargetState(teamId, accountId);
      if (targetState == null) {
        return null;
      }
      final canMute = _canMuteTarget(myRole, targetState.role);
      final canRemove = _canRemoveTarget(myRole, targetState.role);
      // if (!canMute && !canRemove) {
      //   return null;
      // }
      return _AvatarMenuPermissions(
        teamId: teamId,
        canMute: canMute,
        canRemove: canRemove,
        isMuted: targetState.isMuted,
      );
    } catch (_) {
      return null;
    }
  }

  Future<_AvatarMenuTargetState?> _fetchAvatarMenuTargetState(
      String teamId, String accountId) async {
    final cached = NIMChatCache.instance.getTeamMember(accountId, teamId);
    if (cached != null) {
      return _AvatarMenuTargetState(
        role: cached.teamInfo.memberRole,
        isMuted: cached.teamInfo.chatBanned == true,
      );
    }
    try {
      final result = await getTeamMemberListByIdsDedup(
          teamId, _currentTeamType(), [accountId]);
      if (result.isSuccess && result.data?.isNotEmpty == true) {
        final member = result.data!.first;
        return _AvatarMenuTargetState(
          role: member.memberRole,
          isMuted: false,
        );
      }
    } catch (e, st) {
      LogUtils.instance.e('teamService', "${e.toString()} $st");
    }
    return null;
  }

  NIMTeamType _currentTeamType() {
    return widget.teamInfo?.teamType ??
        (widget.chatMessage.nimMessage.conversationType ==
                NIMConversationType.superTeam
            ? NIMTeamType.typeSuper
            : NIMTeamType.typeNormal);
  }

  bool _canMuteTarget(
      NIMTeamMemberRole? myRole, NIMTeamMemberRole? targetRole) {
    if (myRole == null || targetRole == null) {
      return false;
    }
    if (targetRole == NIMTeamMemberRole.memberRoleOwner) {
      return false;
    }
    if (myRole == NIMTeamMemberRole.memberRoleOwner) {
      return true;
    }
    if (myRole == NIMTeamMemberRole.memberRoleManager) {
      return targetRole == NIMTeamMemberRole.memberRoleNormal;
    }
    return false;
  }

  bool _canRemoveTarget(
      NIMTeamMemberRole? myRole, NIMTeamMemberRole? targetRole) {
    return _canMuteTarget(myRole, targetRole);
  }

  Future<void> _handleMuteMember(String teamId, String accountId,
      {required bool mute}) async {
    final result =
        await NimCore.instance.teamService.setTeamMemberChatBannedStatus(
      teamId,
      _currentTeamType(),
      accountId,
      mute,
    );
    if (!result.isSuccess) {
      ChatToast.toast(ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      ));
    } else {
      final strings = S.of(context);
      ChatToast.toast(
          mute ? strings.chatAvatarMuteMember : strings.chatAvatarUnmuteMember);
    }
  }

  Future<void> _handleViewMemberHistory(String teamId, String accountId,
      {bool searchInCloud = true}) async {
    if (!mounted) {
      return;
    }
    await NavigationHelper.pushPage(
      context,
      (_) => TeamMemberMessageSearchPage(
        teamId: teamId,
        memberAccountId: accountId,
        searchInCloud: searchInCloud,
      ),
    );
  }

  Future<void> _handlePurgeMemberMessages(
      String teamId, String accountId) async {
    if (!mounted) {
      return;
    }
    final strings = S.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(strings.chatAvatarRevokeAllMessages),
          content: Text(strings.chatAvatarRevokeAllMessagesConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(strings.messageCancel),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(strings.messageSure),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }

    BuildContext? progressContext;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        progressContext = dialogContext;
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 12),
                  Text(S.of(dialogContext).chatAvatarMemberMessagesProcessing),
                ],
              ),
            ),
          ),
        );
      },
    );
    while (progressContext == null && mounted) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }

    TeamMemberMessagePurgeResult result;
    ChatViewModel? chatViewModel;
    try {
      chatViewModel = context.read<ChatViewModel>();
    } catch (_) {}
    try {
      result = await TeamMemberMessageHelper.purgeSenderMessages(
        teamId: teamId,
        teamType: _currentTeamType(),
        senderAccountId: accountId,
        maxCount: TeamMemberMessageHelper.recentRevokeCount,
        revokeOnly: true,
        revokeMessage: (message) async {
          final viewModel = chatViewModel;
          if (viewModel == null) {
            return false;
          }
          final value = await viewModel.revokeMessage(ChatMessage(message));
          return value.isSuccess;
        },
      );
    } catch (_) {
      result = const TeamMemberMessagePurgeResult(
        found: 0,
        deleted: 0,
        revoked: 0,
        failed: 0,
        searchFailed: true,
      );
    } finally {
      final dialogContext = progressContext;
      if (dialogContext != null && dialogContext.mounted) {
        Navigator.of(dialogContext).pop();
      }
    }
    if (!mounted) {
      return;
    }
    ChatToast.toast(_purgeResultMessage(S.of(context), result));
  }

  String _purgeResultMessage(
    dynamic strings,
    TeamMemberMessagePurgeResult result,
  ) {
    if (result.found == 0) {
      if (result.searchFailed) {
        return strings.chatAvatarRevokeMessagesFailed;
      }
      return strings.chatAvatarMemberMessagesEmpty;
    }
    if (result.failed == 0) {
      return strings.chatAvatarRevokeMessagesSuccess;
    }
    if (result.hasHandled) {
      return strings.chatAvatarRevokeMessagesPartial;
    }
    return strings.chatAvatarRevokeMessagesFailed;
  }

  Future<void> _handleRemoveMember(String teamId, String accountId) async {
    bool deleteMessages = false;
    final bool? confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(S.of(dialogContext).chatAvatarRemoveMember),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.of(dialogContext).chatAvatarRemoveConfirm),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () {
                      setState(() {
                        deleteMessages = !deleteMessages;
                      });
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: deleteMessages,
                          onChanged: (value) {
                            setState(() {
                              deleteMessages = value ?? false;
                            });
                          },
                        ),
                        Flexible(
                          child: Text(
                            S.of(dialogContext).chatAvatarRevokeAllMessages,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(S.of(dialogContext).messageCancel),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(S.of(dialogContext).chatAvatarRemoveMember),
                ),
              ],
            );
          },
        );
      },
    );
    if (confirm != true || !mounted) {
      return;
    }
    ChatViewModel? chatViewModel;
    try {
      chatViewModel = context.read<ChatViewModel>();
    } catch (_) {}

    BuildContext? progressContext;
    if (deleteMessages) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          progressContext = dialogContext;
          return Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(
                        S.of(dialogContext).chatAvatarMemberMessagesProcessing),
                  ],
                ),
              ),
            ),
          );
        },
      );
      while (progressContext == null && mounted) {
        await Future<void>.delayed(const Duration(milliseconds: 16));
      }
    }

    final NIMResult<void> result;
    try {
      result = await TeamMemberHelper.removeTeamMembersAndDeleteMessages(
        teamId: teamId,
        teamType: _currentTeamType(),
        memberAccountIds: [accountId],
        deleteMessages: deleteMessages,
        revokeMessage: deleteMessages
            ? (message) async {
                final viewModel = chatViewModel;
                if (viewModel == null) {
                  return false;
                }
                final value =
                    await viewModel.revokeMessage(ChatMessage(message));
                return value.isSuccess;
              }
            : null,
      );
    } finally {
      final dialogContext = progressContext;
      if (dialogContext != null && dialogContext.mounted) {
        Navigator.of(dialogContext).pop();
      }
    }
    if (!mounted) {
      return;
    }
    if (!result.isSuccess) {
      ChatToast.toast(ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      ));
    } else {
      ChatToast.toast(S.of(context).chatAvatarRemoveMember);
    }
  }

  Widget _buildEnterpriseAccount(EnterpriseAccount enterpriseAccount) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        '@${enterpriseAccount.enterprise}',
        style: TextStyle(
          fontSize: 13,
          color: const Color(0xfff29b4d),
        ),
      ),
    );
  }

  Widget _buildRoleBadge(String roleLabel) {
    return Container(
      margin: const EdgeInsets.only(left: 4, right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0x14337EFF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        roleLabel,
        style: const TextStyle(
          fontSize: 12,
          color: CommonColors.color_337eff,
        ),
      ),
    );
  }

  Widget _buildDesktopDeviceInfoBadge(
      String deviceId, String? deviceInfoCopyText) {
    final displayDeviceId = _ellipsizeMiddle(deviceId);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () async {
        final text = deviceInfoCopyText ?? 'deviceId: $deviceId';
        await Clipboard.setData(ClipboardData(text: text));
        if (mounted) {
          ChatToast.toast(S.of(context).chatDeviceInfoCopied);
        }
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 110),
        child: Container(
          margin: const EdgeInsets.only(left: 4, right: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0x1400A870),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            displayDeviceId,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF00A870),
            ),
          ),
        ),
      ),
    );
  }

  String _ellipsizeMiddle(String value, {int head = 4, int tail = 4}) {
    if (value.length <= head + tail + 1) {
      return value;
    }
    final prefix = value.substring(0, head);
    final suffix = value.substring(value.length - tail);
    return '$prefix...$suffix';
  }

  bool _showTime(ChatMessage currentMessage, ChatMessage? lastMessage) {
    if (lastMessage == null) {
      return true;
    }
    if (currentMessage.nimMessage.attachment
        is NIMMessageNotificationAttachment) {
      NIMMessageNotificationAttachment attachment = currentMessage
          .nimMessage.attachment as NIMMessageNotificationAttachment;
      if (attachment.type == NIMMessageNotificationType.teamUpdateTInfo) {
        if (attachment.updatedTeamInfo?.serverExtension?.isNotEmpty == true) {
          return false;
        }
      }
    }
    var currentTime = currentMessage.nimMessage.createTime! == 0
        ? DateTime.now().millisecondsSinceEpoch
        : currentMessage.nimMessage.createTime!;
    if (currentTime - lastMessage.nimMessage.createTime! > showTimeInterval) {
      return true;
    }
    return false;
  }

  //是否展示流式停止按钮
  //展示流式停止按钮的时候不能被多选
  bool _showStreamStop(NIMMessage message) {
    return message.aiConfig?.aiStreamStatus ==
            V2NIMMessageAIStreamStatus
                .V2NIM_MESSAGE_AI_STREAM_STATUS_STREAMING ||
        message.aiConfig?.aiStreamStatus ==
            V2NIMMessageAIStreamStatus
                .V2NIM_MESSAGE_AI_STREAM_STATUS_PLACEHOLDER;
  }

  bool _hideAvatarMessage(ChatMessage message) {
    if (message.isRevoke) {
      return true;
    }
    var configShowAvatar =
        widget.chatUIConfig?.isShowAvatar?.call(message.nimMessage);
    if (configShowAvatar != null) {
      return !configShowAvatar;
    }
    return message.nimMessage.messageType == NIMMessageType.notification ||
        message.nimMessage.messageType == NIMMessageType.tip ||
        RedPacketClaimTipData.fromMessage(message.nimMessage) != null ||
        RevokeCustomMessageData.fromMessage(message.nimMessage) != null;
  }

  String _timeFormat(int milliSecond) {
    final nowTime = DateTime.now();
    final messageTime = DateTime.fromMillisecondsSinceEpoch(milliSecond);
    final isSameDay = nowTime.year == messageTime.year &&
        nowTime.month == messageTime.month &&
        nowTime.day == messageTime.day;
    if (isSameDay) {
      return Intl.DateFormat('HH:mm:ss').format(messageTime);
    }
    return Intl.DateFormat('MM-dd HH:mm:ss').format(messageTime);
  }

  BoxDecoration _getMessageDecoration() {
    if (_parseMoneyMessage(widget.chatMessage.nimMessage) != null) {
      return const BoxDecoration(color: Colors.transparent);
    }
    if (isSelf() && widget.chatUIConfig?.selfMessageBg != null) {
      return widget.chatUIConfig!.selfMessageBg!;
    } else if (!isSelf() && widget.chatUIConfig?.receiveMessageBg != null) {
      return widget.chatUIConfig!.receiveMessageBg!;
    } else {
      Color color = isSelf() ? '#D6E5F6'.toColor() : '#E8EAED'.toColor();
      return BoxDecoration(
        color: !_getMessageItemConfig(widget.chatMessage.nimMessage)
                .showMsgCommonBg
            ? Colors.transparent
            : color,
        borderRadius: isSelf()
            ? const BorderRadius.only(
                topLeft: Radius.circular(12),
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12))
            : const BorderRadius.only(
                topRight: Radius.circular(12),
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12)),
      );
    }
  }

  _checkMessageAttachment() async {
    if (widget.chatMessage.nimMessage.messageType !=
        NIMMessageNotificationType.teamBannedTeamMember) {
      return;
    }

    NIMMessageNotificationAttachment attachment = widget
        .chatMessage.nimMessage.attachment as NIMMessageNotificationAttachment;
    final userInfo = getIt<IMLoginService>().userInfo;
    if (!(attachment.targetIds?.contains(userInfo?.accountId) ?? false)) {
      if ((userInfo?.gender ?? CustomUserType.normal) ==
          CustomUserType.normal) {
        setState(() {
          showContent = false;
        });
      }
    }
  }

  bool showContent = true;

  @override
  void initState() {
    super.initState();
    _checkMessageAttachment();
    _autoTranslateListener = () {
      if (!mounted) {
        return;
      }
      final enabled = _AutoTranslatePreference.notifier.value ?? false;
      if (_autoTranslateEnabled != enabled) {
        setState(() {
          _autoTranslateEnabled = enabled;
        });
      }
    };
    _desktopAccountTypeListener = () {
      if (!mounted || _isDisposed) {
        return;
      }
      final next = DesktopSenderLabelPreferences.showAccountTypeNotifier.value;
      if (_desktopShowAccountType == next) {
        return;
      }
      setState(() {
        _desktopShowAccountType = next;
      });
    };
    _desktopDeviceInfoListener = () {
      if (!mounted || _isDisposed) {
        return;
      }
      final next = DesktopSenderLabelPreferences.showDeviceInfoNotifier.value;
      if (_desktopShowDeviceInfo == next) {
        return;
      }
      setState(() {
        _desktopShowDeviceInfo = next;
      });
    };
    _AutoTranslatePreference.notifier.addListener(_autoTranslateListener);
    DesktopSenderLabelPreferences.showAccountTypeNotifier
        .addListener(_desktopAccountTypeListener);
    DesktopSenderLabelPreferences.showDeviceInfoNotifier
        .addListener(_desktopDeviceInfoListener);
    _autoTranslateEnabled = _AutoTranslatePreference.notifier.value ?? false;
    _AutoTranslatePreference.refresh();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryAutoTranslate());
    if (_isDesktopPlatform) {
      _desktopLayoutPreferences.addListener(_handleDesktopLayoutChanged);
    }
    if (widget.chatMessage.nimMessage.conversationType ==
            NIMConversationType.team &&
        widget.chatMessage.nimMessage.senderId == IMKitClient.account()) {
      if (Platform.isIOS) {
        // TODO IOS解除屏蔽
      } else {
        ChatMessageRepo.fetchTeamMessageReceiptDetail(
                widget.chatMessage.nimMessage)
            .then((result) {
          if (result != null) {
            widget.chatMessage.unAckCount = result.readReceipt?.unreadCount;
            widget.chatMessage.ackCount = result.readReceipt?.readCount;
            if (mounted) {
              setState(() {});
            }
          }
        });
      }
    }
    subscriptions
        .add(NIMChatCache.instance.teamMembersNotifier.listen((members) {
      for (var member in members) {
        if (member.teamInfo.accountId ==
            widget.chatMessage.nimMessage.senderId) {
          if (mounted) {
            _refreshSenderAvatarInfo();
            setState(() {});
          }
        }
      }
    }));
    var userInfoUpdated = getIt<ContactProvider>().onContactInfoUpdated;
    if (userInfoUpdated != null) {
      subscriptions.add(userInfoUpdated.listen((event) {
        if (event.user.accountId == widget.chatMessage.nimMessage.senderId) {
          if (mounted) {
            _refreshSenderAvatarInfo();
            setState(() {});
          }
        }
      }));
    }
  }

  Widget _getSingleMiddleEllipsisText(String? data,
      {TextStyle? style, String? userName, double? maxWidth}) {
    String info = data ?? "";
    bool isMultiSelect = context.watch<ChatViewModel>().isMultiSelected;
    final TextPainter textPainter = TextPainter(
        text: TextSpan(text: info, style: style),
        maxLines: 1,
        textDirection: TextDirection.ltr)
      ..layout(minWidth: 0, maxWidth: double.infinity);
    //超出的宽度,多计算上头像占位
    final exceedWidth = (textPainter.size.width -
            ((maxWidth ?? getMaxWidth(isMultiSelect)) - 50))
        .toInt();
    if (exceedWidth > 0 && userName?.isNotEmpty == true) {
      //每一个字符的宽度
      final pre = textPainter.width / info.length;
      //多余出来的字符个数
      final exceedLength = exceedWidth ~/ pre;
      final nameLen = userName!.length;
      final index = nameLen - exceedLength - 1;
      if (index > 0) {
        info =
            "${info.subStringWithoutEmoji(0, index)}...${info.subStringWithoutEmoji(nameLen)}";
      }
    }
    return Text(
      info,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }

  Widget _getPinText(String content, {TextStyle? style, String? userName}) {
    return _getSingleMiddleEllipsisText(content,
        style: style, userName: userName);
  }

  String _getPintContent(String? userName) {
    return isTeam()
        ? S.of(context).chatMessagePinMessageForTeam(
              userName ?? '',
            )
        : S.of(context).chatMessagePinMessage(
              userName ?? '',
            );
  }

  Widget _getSelectWidget(bool isSelectModel, ChatViewModel chatViewModel) {
    if (isSelectModel) {
      if (!widget.chatMessage.isRevoke &&
          !_showStreamStop(widget.chatMessage.nimMessage)) {
        return Container(
          width: 18,
          margin: const EdgeInsets.only(right: 8, top: 10),
          child: CheckBoxButton(
            isChecked:
                chatViewModel.isSelectedMessage(widget.chatMessage.nimMessage),
            onChanged: (value) {
              if (value) {
                chatViewModel.addSelectedMessage(widget.chatMessage.nimMessage);
              } else {
                chatViewModel
                    .removeSelectedMessage(widget.chatMessage.nimMessage);
              }
            },
          ),
        );
      } else {
        return Container(width: 25);
      }
    }
    return Container();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _popMenu?.clean();
    _popMenu = null;
    _AutoTranslatePreference.notifier.removeListener(_autoTranslateListener);
    DesktopSenderLabelPreferences.showAccountTypeNotifier
        .removeListener(_desktopAccountTypeListener);
    DesktopSenderLabelPreferences.showDeviceInfoNotifier
        .removeListener(_desktopDeviceInfoListener);
    if (_isDesktopPlatform) {
      _desktopLayoutPreferences.removeListener(_handleDesktopLayoutChanged);
    }
    for (var sub in subscriptions) {
      sub.cancel();
    }
    subscriptions.clear();
    super.dispose();
  }

  void _handleDesktopLayoutChanged() {
    if (!mounted) {
      return;
    }
    final bool next = _desktopLayoutPreferences.quickAccountPanelExpanded;
    if (_desktopQuickPanelExpanded == next) {
      return;
    }
    setState(() {
      _desktopQuickPanelExpanded = next;
    });
  }

  void _onMessageMenuRequest(BuildContext context, [Offset? triggerPosition]) {
    if (widget.chatUIConfig?.enableMessageLongPress != true) {
      return;
    }
    final handled =
        widget.onMessageItemLongClick?.call(widget.chatMessage) == true;
    if (handled) {
      return;
    }
    if (widget.chatMessage.isRevoke) {
      return;
    }
    _onLongPress(context, triggerPosition: triggerPosition);
  }

  Future<void> _openMessageAckPage(
      ChatMessage message, NIMTeamMessageReadReceiptDetail? receiptDetail) {
    final page = ChatMessageAckPage(
      message: message.nimMessage,
      ackInfo: receiptDetail,
    );
    return NavigationHelper.pushPage(context, (_) => page);
  }

  //是否展示重新生成数字人消息或者停止按钮
  //只有发起者才能操作
  bool _showStopOrRegenMessage(NIMMessage message) {
    if (message.conversationType == NIMConversationType.p2p &&
        AIUserManager.instance.isAIUser(message.senderId)) {
      return true;
    }
    return ChatMessageHelper.isReceivedMessageFromAi(message) &&
        message.threadReply?.senderId == IMKitClient.account();
  }

  final avatarSize = 43.0;
  final Set<int> _pendingQuickReactionIndices = <int>{};
  static const double _quickReactionAvatarSize = 20;
  static const double _quickReactionAvatarOverlap =
      _quickReactionAvatarSize / 1.6;
  static const int _quickReactionAvatarDisplayLimit = 3;
  Offset? _lastMenuTriggerPosition;

  Widget? _buildQuickReactionSection(
      ChatViewModel chatViewModel, double maxWidth) {
    final groups = chatViewModel
        .quickCommentGroupsForMessage(widget.chatMessage.nimMessage);
    if (groups.isEmpty) {
      return null;
    }
    final emojis = _quickReactionEmojis();
    if (emojis.isEmpty) {
      return null;
    }
    final accountId = getIt<IMLoginService>().userInfo?.accountId;
    final entries =
        groups.entries.where((element) => element.value.isNotEmpty).toList()
          ..sort((a, b) {
            final timeA = a.value.first.createTime ?? 0;
            final timeB = b.value.first.createTime ?? 0;
            final diff = timeA.compareTo(timeB);
            if (diff != 0) {
              return diff;
            }
            return a.key.compareTo(b.key);
          });

    final chips = <Widget>[];
    for (final entry in entries) {
      final emoji = _emojiForQuickCommentIndex(entry.key, emojis);
      if (emoji == null) {
        continue;
      }
      final totalCount = entry.value.length;
      if (totalCount <= 0) {
        continue;
      }
      final avatars = _collectQuickReactionAvatars(entry.value, chatViewModel);
      final selfReacted = accountId != null &&
          entry.value.any((comment) => comment.operatorId == accountId);
      chips.add(_buildQuickReactionChip(
          context: context,
          emoji: emoji,
          avatars: avatars,
          totalCount: totalCount,
          selfReacted: selfReacted,
          onTap: () {
            _handleQuickReactionTap(
                quickCommentIndex: entry.key, selfReacted: selfReacted);
          }));
    }

    if (chips.isEmpty) {
      return null;
    }

    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      margin: const EdgeInsets.only(top: 6),
      child: Align(
        alignment: isSelf() ? Alignment.centerRight : Alignment.centerLeft,
        child: Wrap(
          alignment: isSelf() ? WrapAlignment.end : WrapAlignment.start,
          runAlignment: isSelf() ? WrapAlignment.end : WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: chips,
        ),
      ),
    );
  }

  List<QuickReactionAvatarInfo> _collectQuickReactionAvatars(
      List<NIMMessageQuickComment> comments, ChatViewModel chatViewModel) {
    if (comments.isEmpty) {
      return const <QuickReactionAvatarInfo>[];
    }
    final result = <QuickReactionAvatarInfo>[];
    final seen = <String>{};
    for (final comment in comments) {
      final accountId = comment.operatorId;
      if (accountId == null || accountId.isEmpty) {
        continue;
      }
      if (!seen.add(accountId)) {
        continue;
      }
      final info = chatViewModel.quickReactionAvatar(accountId);
      result.add(info ??
          QuickReactionAvatarInfo(
              accountId: accountId, displayName: accountId));
    }
    return result;
  }

  List<String> _quickReactionEmojis() {
    final override = widget.chatUIConfig?.quickReactionEmojis;
    final global = ChatKitClient.instance.chatUIConfig.quickReactionEmojis;
    final source =
        override ?? global ?? ChatKitMessagePopMenu.defaultQuickReactionEmojis;
    return source
        .where((element) => element.trim().isNotEmpty)
        .toList(growable: false);
  }

  String? _emojiForQuickCommentIndex(int index, List<String> emojis) {
    if (index <= 0) {
      return null;
    }
    if (index <= emojis.length) {
      return emojis[index - 1];
    }
    if (index <= ChatKitMessagePopMenu.defaultQuickReactionEmojis.length) {
      return ChatKitMessagePopMenu.defaultQuickReactionEmojis[index - 1];
    }
    return null;
  }

  Widget _buildQuickReactionChip({
    required BuildContext context,
    required String emoji,
    required List<QuickReactionAvatarInfo> avatars,
    required int totalCount,
    required bool selfReacted,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final avatarStrip = _buildQuickReactionAvatarStrip(avatars, totalCount);
    final children = <Widget>[
      Text(
        emoji,
        style: TextStyle(
          fontSize: 16,
          color: selfReacted ? Colors.white : null,
        ),
      )
    ];
    if (avatarStrip != null) {
      children.add(const SizedBox(width: 6));
      children.add(avatarStrip);
    }
    if (totalCount > 1) {
      if (avatarStrip != null) {
        children.add(const SizedBox(width: 4));
      } else {
        children.add(const SizedBox(width: 6));
      }
      children.add(Text(
        totalCount.toString(),
        style: TextStyle(
          fontSize: 13,
          color: selfReacted ? Colors.white : '#4A4B52'.toColor(),
        ),
      ));
    }

    final backgroundColor =
        selfReacted ? theme.primaryColor : '#F5F6FA'.toColor();

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: children,
        ),
      ),
    );
  }

  Future<void> _handleQuickReactionTap({
    required int quickCommentIndex,
    required bool selfReacted,
  }) async {
    if (!mounted) {
      return;
    }
    final chatViewModel = context.read<ChatViewModel>();
    if (chatViewModel.isMultiSelected) {
      return;
    }
    if (_pendingQuickReactionIndices.contains(quickCommentIndex)) {
      return;
    }
    final accountId = getIt<IMLoginService>().userInfo?.accountId;
    if (accountId == null || accountId.isEmpty) {
      return;
    }
    final message = widget.chatMessage.nimMessage;
    _pendingQuickReactionIndices.add(quickCommentIndex);
    try {
      if (selfReacted) {
        final refer = NIMMessageRefer(
          senderId: message.senderId,
          receiverId: message.receiverId,
          messageClientId: message.messageClientId,
          messageServerId: message.messageServerId,
          conversationType: message.conversationType,
          conversationId: message.conversationId,
          createTime: message.createTime,
        );
        final result = await NimCore.instance.messageService
            .removeQuickComment(messageRefer: refer, index: quickCommentIndex);
        if (!result.isSuccess) {
          final error = ErrorCode.message(
            result.code,
            locale: CommonUIDefaultLanguage.commonDefaultLanguage,
          );
          ChatToast.toast(error);
        }
      } else {
        final result = await NimCore.instance.messageService
            .addQuickComment(message: message, index: quickCommentIndex);
        if (!result.isSuccess) {
          final error = ErrorCode.message(
            result.code,
            locale: CommonUIDefaultLanguage.commonDefaultLanguage,
          );
          ChatToast.toast(error);
        }
      }
    } catch (error) {
      ChatToast.toast(error.toString());
    } finally {
      _pendingQuickReactionIndices.remove(quickCommentIndex);
    }
  }

  Widget? _buildQuickReactionAvatarStrip(
      List<QuickReactionAvatarInfo> avatars, int totalCount) {
    if (avatars.isEmpty) {
      return null;
    }
    final display = avatars.take(_quickReactionAvatarDisplayLimit).toList();
    if (display.isEmpty) {
      return null;
    }
    final slots = display.length;
    final width = slots <= 1
        ? _quickReactionAvatarSize
        : _quickReactionAvatarSize + (slots - 1) * _quickReactionAvatarOverlap;
    return SizedBox(
      width: width,
      height: _quickReactionAvatarSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < display.length; i++)
            Positioned(
              left: i * _quickReactionAvatarOverlap,
              child: _buildQuickReactionAvatar(display[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickReactionAvatar(QuickReactionAvatarInfo info) {
    return Container(
      width: _quickReactionAvatarSize,
      height: _quickReactionAvatarSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: CustomAvatar(
        width: _quickReactionAvatarSize,
        height: _quickReactionAvatarSize,
        avatar: info.avatar,
        name: info.displayName,
        bgCode: CustomAvatarColor.avatarColor(content: info.accountId),
      ),
    );
  }

  Widget _buildTranslationBubble(ChatViewModel chatViewModel, double maxWidth) {
    if (!Global.enableTranslate) {
      return const SizedBox.shrink();
    }
    if (widget.chatMessage.nimMessage.messageType != NIMMessageType.text) {
      return const SizedBox.shrink();
    }

    final translation =
        chatViewModel.translationForMessage(widget.chatMessage.nimMessage);
    final isTranslating =
        chatViewModel.isMessageTranslating(widget.chatMessage.nimMessage);
    final errorCode =
        chatViewModel.translationErrorCode(widget.chatMessage.nimMessage);

    if (translation == null && !isTranslating && errorCode == null) {
      return const SizedBox.shrink();
    }

    final bool isSelfMessage = isSelf();

    final Color bubbleColor =
        isSelfMessage ? '#D6E5F6'.toColor() : '#E8EAED'.toColor();
    Widget translationContent;
    if (isTranslating) {
      translationContent = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          Text(
            S.of(context).chatTranslating,
            style: const TextStyle(fontSize: 12, color: Color(0xFF8A93A3)),
          ),
        ],
      );
    } else if (translation != null) {
      final translationTextWidget = _isDesktopPlatform
          ? Listener(
              onPointerDown: (event) {
                if (event.kind == PointerDeviceKind.mouse &&
                    event.buttons == kSecondaryMouseButton) {
                  _showTranslationContextMenu(event.position, chatViewModel);
                }
              },
              child: SelectableText(
                translation,
                style: TextStyle(
                  fontSize: 14,
                  color: isSelfMessage
                      ? const Color(0xFF1A1A1A)
                      : const Color(0xFF333333),
                  height: 1.4,
                ),
                contextMenuBuilder: (context, editableTextState) =>
                    const SizedBox.shrink(),
              ),
            )
          : Text(
              translation,
              style: TextStyle(
                fontSize: 14,
                color: isSelfMessage
                    ? const Color(0xFF1A1A1A)
                    : const Color(0xFF333333),
                height: 1.4,
              ),
            );

      translationContent = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                S.of(context).chatTranslateSure,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF8A93A3),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          translationTextWidget,
        ],
      );
    } else {
      final codeText = errorCode == null ? '' : ' ($errorCode)';
      translationContent = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline,
            size: 14,
            color: Color(0xFFB3261E),
          ),
          const SizedBox(width: 6),
          Text(
            '${S.of(context).translateFailed}$codeText',
            style: const TextStyle(fontSize: 12, color: Color(0xFFB3261E)),
          ),
        ],
      );
    }

    final translationBubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: translation != null
          ? const EdgeInsets.all(12)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: errorCode != null ? const Color(0xFFFFF3F3) : bubbleColor,
        borderRadius: BorderRadius.circular(12),
        border: errorCode != null
            ? Border.all(color: const Color(0xFFFFD6D6), width: 1)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: translationContent,
    );

    final bubbleWithMenu = _isDesktopPlatform
        ? GestureDetector(
            onSecondaryTapDown: (details) {
              _showTranslationContextMenu(
                  details.globalPosition, chatViewModel);
            },
            child: translationBubble,
          )
        : translationBubble;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: bubbleWithMenu,
    );
  }

  Map<String, dynamic>? _localExtensionMap() {
    final localExtension = widget.chatMessage.nimMessage.localExtension;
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

  Future<void> _hideAudioToTextBubble() async {
    final cancelAction = widget.popMenuAction?.onMessageCancelVoiceToText;
    if (cancelAction != null) {
      cancelAction(widget.chatMessage);
      return;
    }

    final extension = _localExtensionMap() ?? <String, dynamic>{};
    final current = extension[_audioToTextExtensionKey];
    if (current is! Map) {
      return;
    }
    final audioToText = <String, dynamic>{};
    current.forEach((key, value) {
      audioToText[key.toString()] = value;
    });
    audioToText[_audioToTextVisibleKey] = false;
    extension[_audioToTextExtensionKey] = audioToText;

    final encoded = jsonEncode(extension);
    final result =
        await NimCore.instance.messageService.updateMessageLocalExtension(
      message: widget.chatMessage.nimMessage,
      localExtension: encoded,
    );
    if (!mounted || !result.isSuccess) {
      return;
    }
    widget.chatMessage.nimMessage.localExtension = encoded;
    setState(() {});
  }

  Future<void> _showAudioToTextContextMenu(
      {required String text, Offset? globalPosition}) async {
    if (!mounted) {
      return;
    }

    final overlay = Overlay.of(context);
    final renderBox = overlay.context.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return;
    }

    final anchor = globalPosition ??
        (renderBox.localToGlobal(Offset.zero) +
            Offset(renderBox.size.width / 2, renderBox.size.height / 2));

    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        anchor.dx,
        anchor.dy,
        renderBox.size.width - anchor.dx,
        renderBox.size.height - anchor.dy,
      ),
      items: [
        PopupMenuItem<String>(
          value: 'copy',
          child: Text(S.of(context).chatMessageActionCopy),
        ),
        PopupMenuItem<String>(
          value: 'cancelVoiceToText',
          child: Text(S.of(context).chatMessageCancelVoiceToText),
        ),
      ],
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );

    if (!mounted || selected == null) {
      return;
    }

    if (selected == 'copy') {
      await Clipboard.setData(ClipboardData(text: text));
      ChatToast.show(S.of().chatMessageCopySuccess);
      return;
    }
    if (selected == 'cancelVoiceToText') {
      await _hideAudioToTextBubble();
    }
  }

  Widget _buildAudioToTextBubble(double maxWidth) {
    if (!Global.enableVoiceToText) {
      return const SizedBox.shrink();
    }
    if (widget.chatMessage.nimMessage.messageType != NIMMessageType.audio) {
      return const SizedBox.shrink();
    }

    final localExtension = _localExtensionMap();
    final audioToText = localExtension?[_audioToTextExtensionKey];
    if (audioToText is! Map) {
      return const SizedBox.shrink();
    }
    final visible = audioToText[_audioToTextVisibleKey] == true;
    final text = audioToText[_audioToTextTextKey]?.toString().trim() ?? '';
    if (!visible || text.isEmpty) {
      return const SizedBox.shrink();
    }

    final bool isSelfMessage = isSelf();
    final Color bubbleColor =
        isSelfMessage ? '#D6E5F6'.toColor() : '#E8EAED'.toColor();

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPressStart: (details) {
          _showAudioToTextContextMenu(
            text: text,
            globalPosition: details.globalPosition,
          );
        },
        onSecondaryTapDown: (details) {
          _showAudioToTextContextMenu(
            text: text,
            globalPosition: details.globalPosition,
          );
        },
        child: Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              color: isSelfMessage
                  ? const Color(0xFF1A1A1A)
                  : const Color(0xFF333333),
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }

  ({int? modifyTime, String? modifyAccountId}) _getEditedMetadata() {
    final message = widget.chatMessage.nimMessage;
    var modifyTime = message.modifyTime;
    var modifyAccountId = message.modifyAccountId;
    final needsFallback = (modifyTime == null || modifyTime <= 0) ||
        (modifyAccountId?.isNotEmpty != true);
    if (needsFallback && message.serverExtension?.isNotEmpty == true) {
      try {
        final decoded = jsonDecode(message.serverExtension!);
        if (decoded is Map) {
          modifyTime ??= (decoded['mt'] is num)
              ? (decoded['mt'] as num).toInt()
              : int.tryParse(decoded['mt']?.toString() ?? '');
          modifyAccountId ??= decoded['ma']?.toString();
        }
      } catch (_) {}
    }
    return (modifyTime: modifyTime, modifyAccountId: modifyAccountId);
  }

  bool _shouldShowEditedHint() {
    if (_parseMoneyMessage(widget.chatMessage.nimMessage) != null) {
      return false;
    }
    final message = widget.chatMessage.nimMessage;
    final editedMeta = _getEditedMetadata();
    if (editedMeta.modifyTime == null || editedMeta.modifyTime! <= 0) {
      return false;
    }
    if (editedMeta.modifyAccountId?.isNotEmpty != true) {
      return false;
    }
    final currentAccountId = getIt<IMLoginService>().userInfo?.accountId;
    if (currentAccountId?.isNotEmpty != true) {
      return false;
    }
    if (message.conversationType == NIMConversationType.team ||
        message.conversationType == NIMConversationType.superTeam) {
      final ownerAccountId = widget.teamInfo?.ownerAccountId ??
          context.read<ChatViewModel>().teamInfo?.ownerAccountId;
      return currentAccountId == message.senderId ||
          currentAccountId == ownerAccountId;
    }
    return currentAccountId == message.senderId;
  }

  Future<String> _resolveEditedHintDisplayName() async {
    final message = widget.chatMessage.nimMessage;
    final modifyAccountId = _getEditedMetadata().modifyAccountId;
    if (modifyAccountId == null || modifyAccountId.isEmpty) {
      return '';
    }
    final currentAccountId = getIt<IMLoginService>().userInfo?.accountId;
    if (currentAccountId == modifyAccountId) {
      return S.of().chatMessageYou;
    }
    final teamId = widget.teamInfo?.teamId;
    if (teamId != null && teamId.isNotEmpty) {
      final teamType = widget.teamInfo?.teamType ??
          (message.conversationType == NIMConversationType.superTeam
              ? NIMTeamType.typeSuper
              : NIMTeamType.typeNormal);
      return getEditedMessageDisplayName(
        teamId,
        modifyAccountId,
        teamType: teamType,
      );
    }
    final contact = await getIt<ContactProvider>().getContact(
      modifyAccountId,
      needFriend: false,
    );
    if (contact?.friend?.alias?.isNotEmpty == true) {
      return contact!.friend!.alias!;
    }
    if (contact?.user.name?.isNotEmpty == true) {
      return contact!.user.name!;
    }
    return modifyAccountId;
  }

  Widget _buildEditedHint() {
    if (!_shouldShowEditedHint()) {
      return const SizedBox.shrink();
    }
    final modifyTime = _getEditedMetadata().modifyTime;
    if (modifyTime == null || modifyTime <= 0) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: FutureBuilder<String>(
        future: _resolveEditedHintDisplayName(),
        builder: (context, snapshot) {
          final displayName = snapshot.data;
          if (displayName == null || displayName.isEmpty) {
            return const SizedBox.shrink();
          }
          return Text(
            S.of(context).chatMessageEditedHint(
                  displayName,
                  _timeFormat(modifyTime),
                ),
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF8A93A3),
              height: 1.2,
            ),
          );
        },
      ),
    );
  }

  Future<void> _showTranslationContextMenu(
      Offset position, ChatViewModel chatViewModel) async {
    final overlay = Overlay.of(context);
    final renderBox = overlay.context.findRenderObject() as RenderBox?;
    if (renderBox == null) {
      return;
    }

    final languages = chatViewModel.translateLanguageOptions;
    final currentLanguage = chatViewModel.conversationTranslateLanguage;

    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        renderBox.size.width - position.dx,
        renderBox.size.height - position.dy,
      ),
      items: [
        PopupMenuItem<String>(
          enabled: false,
          height: 40,
          child: Text(
            S.of(context).chatTranslateChangeLanguage,
            style: TextStyle(
              fontSize: 13,
              color: '#999999'.toColor(),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const PopupMenuDivider(height: 1),
        ...languages.map((language) {
          final bool isSelected = language == currentLanguage;
          return PopupMenuItem<String>(
            value: language,
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    language,
                    style: TextStyle(
                      fontSize: 15,
                      color: isSelected
                          ? const Color(0xFF337EFF)
                          : const Color(0xFF333333),
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                if (isSelected)
                  const Icon(
                    Icons.check,
                    size: 20,
                    color: Color(0xFF337EFF),
                  ),
              ],
            ),
          );
        }),
      ],
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );

    if (selected != null && selected != currentLanguage) {
      await chatViewModel.setConversationTranslateLanguage(selected);
      await chatViewModel.translateMessage(widget.chatMessage, selected);
    }
  }

  void _maybeAutoTranslate(ChatViewModel chatViewModel) {
    if (!_autoTranslateEnabled) {
      return;
    }
    if (_autoTranslateScheduled) {
      return;
    }
    _autoTranslateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _autoTranslateScheduled = false;
      await _tryAutoTranslate();
    });
  }

  Future<void> _tryAutoTranslate() async {
    if (!Global.enableTranslate) {
      return;
    }
    if (Platform.isAndroid || Platform.isIOS) {
      return;
    }
    if (!_autoTranslateEnabled) {
      return;
    }
    final chatViewModel = context.read<ChatViewModel>();
    final language = chatViewModel.conversationTranslateLanguage;
    if (language == null || language.isEmpty) {
      return;
    }

    final message = widget.chatMessage;
    if (message.nimMessage.messageType != NIMMessageType.text) {
      return;
    }
    if (ChatMessageHelper.isReceivedMessageFromAi(message.nimMessage)) {
      return;
    }

    final translation = chatViewModel.translationForMessage(message.nimMessage);
    final isTranslating =
        chatViewModel.isMessageTranslating(message.nimMessage);
    final errorCode = chatViewModel.translationErrorCode(message.nimMessage);

    if (translation != null && translation.isNotEmpty) {
      return;
    }
    if (isTranslating) {
      return;
    }
    if (errorCode != null) {
      return;
    }

    await chatViewModel.translateMessage(message, language);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    var pinTextStyle = TextStyle(color: '#3EAF96'.toColor(), fontSize: 11);

    var chatViewModel = context.watch<ChatViewModel>();
    _maybeAutoTranslate(chatViewModel);
    return LayoutBuilder(
      builder: (context, constraints) {
        final messageMaxWidth = getMaxWidth(
          chatViewModel.isMultiSelected,
          availableWidth: _isDesktopPlatform ? constraints.maxWidth : null,
        );
        final quickReactionSection =
            _buildQuickReactionSection(chatViewModel, messageMaxWidth);
        return VisibilityDetector(
          key: widget.key!,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (_showTime(widget.chatMessage, widget.lastMessage) &&
                  showContent)
                Text(
                  _timeFormat(widget.chatMessage.nimMessage.createTime!),
                  style: TextStyle(
                      fontSize: widget.chatUIConfig?.timeTextSize ?? 12,
                      color: widget.chatUIConfig?.timeTextColor ??
                          '#B3B7BC'.toColor()),
                ),
              _hideAvatarMessage(widget.chatMessage)
                  ? (widget.chatMessage.isRevoke
                      ? _buildRevokedMessage(widget.chatMessage)
                      : _buildMessage(widget.chatMessage))
                  : Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      margin: const EdgeInsets.only(bottom: 10),
                      color: _getBgColor(),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _getSelectWidget(
                              chatViewModel.isMultiSelected, chatViewModel),
                          FutureBuilder<_SenderInfo>(
                            future:
                                _getSenderInfo(widget.chatMessage.nimMessage),
                            builder: (context, snapshot) {
                              final senderInfo = snapshot.data;
                              final avatarInfo =
                                  senderInfo?.avatarInfo ?? _userAvatarInfo;
                              final roleLabel = senderInfo?.roleLabel;
                              final nameColor = senderInfo?.nameColor ??
                                  widget.chatUIConfig?.userNickColor ??
                                  CommonColors.color_333333;
                              final enterpriseAccount =
                                  senderInfo?.enterpriseAccount;
                              final deviceId = _desktopShowDeviceInfo
                                  ? senderInfo?.deviceId
                                  : null;
                              final deviceInfoCopyText =
                                  senderInfo?.deviceInfoCopyText;
                              final accountTypeLabel = _desktopShowAccountType
                                  ? senderInfo?.accountTypeLabel
                                  : null;
                              return Expanded(
                                  child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: isSelf()
                                    ? MainAxisAlignment.end
                                    : MainAxisAlignment.start,
                                children: [
                                  //对方头像
                                  if (!isSelf())
                                    _wrapAvatarWithMenu(
                                      accountId: widget
                                          .chatMessage.nimMessage.senderId,
                                      child: InkWell(
                                        onTap: () {
                                          if (widget.onTapAvatar != null) {
                                            if (ChatMessageHelper
                                                .isReceivedMessageFromAi(widget
                                                    .chatMessage.nimMessage)) {
                                              widget.onTapAvatar!(widget
                                                  .chatMessage
                                                  .nimMessage
                                                  .aiConfig
                                                  ?.accountId);
                                            } else {
                                              widget.onTapAvatar!(widget
                                                  .chatMessage
                                                  .nimMessage
                                                  .senderId);
                                            }
                                          }
                                        },
                                        onLongPress: () {
                                          if (widget.onAvatarLongPress !=
                                              null) {
                                            if (ChatMessageHelper
                                                .isReceivedMessageFromAi(widget
                                                    .chatMessage.nimMessage)) {
                                              widget.onAvatarLongPress!.call(
                                                  widget.chatMessage.nimMessage
                                                      .aiConfig?.accountId);
                                            } else {
                                              widget.onAvatarLongPress!.call(
                                                  widget.chatMessage.nimMessage
                                                      .senderId,
                                                  isSelf: isSelf());
                                            }
                                          }
                                        },
                                        child: CustomAvatar(
                                          width: avatarSize,
                                          height: avatarSize,
                                          avatar: avatarInfo.avatar,
                                          name: avatarInfo.name,
                                          nameColor: widget
                                              .chatUIConfig?.userNickColor,
                                          fontSize: widget
                                              .chatUIConfig?.userNickTextSize,
                                          radius: widget
                                              .chatUIConfig?.avatarCornerRadius,
                                          bgCode: CustomAvatarColor.avatarColor(
                                              content: widget.chatMessage
                                                  .nimMessage.senderId),
                                        ),
                                      ),
                                    ),
                                  //消息
                                  Flexible(
                                    child: Container(
                                      margin: isSelf()
                                          ? const EdgeInsets.only(right: 8)
                                          : const EdgeInsets.only(left: 8),
                                      child: Column(
                                        crossAxisAlignment: isSelf()
                                            ? CrossAxisAlignment.end
                                            : CrossAxisAlignment.start,
                                        children: [
                                          if (showNickname())
                                            Container(
                                              margin: const EdgeInsets.only(
                                                  bottom: 4),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  if (accountTypeLabel != null)
                                                    _buildRoleBadge(
                                                        accountTypeLabel),
                                                  Flexible(
                                                    child:
                                                        _buildDesktopSenderName(
                                                            avatarInfo.name,
                                                            senderInfo ??
                                                                _SenderInfo(
                                                                  avatarInfo:
                                                                      avatarInfo,
                                                                  displayName:
                                                                      avatarInfo
                                                                          .name,
                                                                ),
                                                            nameColor),
                                                  ),
                                                  if (enterpriseAccount != null)
                                                    _buildEnterpriseAccount(
                                                        enterpriseAccount),
                                                  if (roleLabel != null)
                                                    _buildRoleBadge(roleLabel),
                                                ],
                                              ),
                                            ),
                                          Row(
                                            mainAxisAlignment: isSelf()
                                                ? MainAxisAlignment.end
                                                : MainAxisAlignment.start,
                                            children: [
                                              if (isSelf() &&
                                                  !widget
                                                      .chatMessage.isRevoke &&
                                                  _showMessageStatus(
                                                      widget.chatMessage))
                                                _getMessageStatus(
                                                    widget.chatMessage),
                                              Container(
                                                margin: EdgeInsets.only(
                                                    left: isSelf() ? 8 : 0),
                                                child: _buildMessageBubble(
                                                    chatViewModel
                                                        .isMultiSelected,
                                                    maxWidth: messageMaxWidth),
                                              ),
                                              if (!chatViewModel
                                                      .isMultiSelected &&
                                                  _showStopOrRegenMessage(widget
                                                      .chatMessage.nimMessage))
                                                Padding(
                                                  padding:
                                                      EdgeInsets.only(left: 7),
                                                  child: InkWell(
                                                    onTap: () {
                                                      if (chatViewModel
                                                          .isMultiSelected) {
                                                        return;
                                                      }
                                                      if (_showStreamStop(widget
                                                          .chatMessage
                                                          .nimMessage)) {
                                                        //正在输出流式布局.可以停止输出
                                                        NIMMessageAIStreamStopParams
                                                            params =
                                                            NIMMessageAIStreamStopParams(
                                                                operationType:
                                                                    V2NIMMessageAIStreamStopOpType
                                                                        .V2NIM_MESSAGE_AI_STREAM_STOP_OP_DEFAULT);
                                                        ChatMessageRepo
                                                            .stopAIStreamMessage(
                                                                widget
                                                                    .chatMessage
                                                                    .nimMessage,
                                                                params);
                                                      } else {
                                                        //其他，可以重新生成
                                                        NIMMessageAIRegenParams
                                                            params =
                                                            NIMMessageAIRegenParams(
                                                                operationType:
                                                                    V2NIMMessageAIRegenOpType
                                                                        .V2NIM_MESSAGE_AI_REGEN_OP_NEW);
                                                        ChatMessageRepo.regenAIMessage(
                                                                widget
                                                                    .chatMessage
                                                                    .nimMessage,
                                                                params)
                                                            .then((result) {
                                                          if (!result
                                                              .isSuccess) {
                                                            if (result.code ==
                                                                errorCodeAIRegenNone) {
                                                              ChatToast.toast(S
                                                                  .of(context)
                                                                  .chatMessageRemovedTip);
                                                            } else {
                                                              ChatToast.toast(S
                                                                  .of(context)
                                                                  .chatAiSearchError);
                                                            }
                                                          }
                                                        });
                                                      }
                                                    },
                                                    child: _showStreamStop(
                                                            widget.chatMessage
                                                                .nimMessage)
                                                        ? CommonSvgPicture
                                                            .asset(
                                                            'images/ic_ai_stream_stop.svg',
                                                            package: kPackage,
                                                            width: 24,
                                                            height: 24,
                                                          )
                                                        : CommonSvgPicture.asset(
                                                            'images/ic_ai_stream_regen.svg',
                                                            package: kPackage,
                                                            width: 24,
                                                            height: 24),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          _buildEditedHint(),
                                          if (deviceId != null)
                                            Container(
                                              margin:
                                                  const EdgeInsets.only(top: 4),
                                              child:
                                                  _buildDesktopDeviceInfoBadge(
                                                      deviceId,
                                                      deviceInfoCopyText),
                                            ),
                                          if (quickReactionSection != null)
                                            quickReactionSection,
                                          _buildAudioToTextBubble(
                                              messageMaxWidth),
                                          _buildTranslationBubble(
                                              chatViewModel, messageMaxWidth),
                                          if (widget.chatMessage
                                                  .getPinAccId() !=
                                              null)
                                            FutureBuilder<String>(
                                                future: _getUserName(widget
                                                    .chatMessage
                                                    .getPinAccId()!),
                                                builder: (context, snapshot) {
                                                  return Container(
                                                      constraints: BoxConstraints(
                                                          maxWidth:
                                                              messageMaxWidth),
                                                      child: Row(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .center,
                                                        mainAxisAlignment: isSelf()
                                                            ? MainAxisAlignment
                                                                .end
                                                            : MainAxisAlignment
                                                                .start,
                                                        children: [
                                                          CommonSvgPicture.asset(
                                                              'images/ic_message_pin.svg',
                                                              package:
                                                                  kPackage),
                                                          _getPinText(
                                                              _getPintContent(
                                                                  snapshot
                                                                      .data),
                                                              style:
                                                                  pinTextStyle,
                                                              userName:
                                                                  snapshot.data)
                                                        ],
                                                      ));
                                                })
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (isSelf())
                                    InkWell(
                                      onTap: () {
                                        if (widget.onTapAvatar != null) {
                                          widget.onTapAvatar!(null,
                                              isSelf: true);
                                        }
                                      },
                                      child: CustomAvatar(
                                        width: avatarSize,
                                        height: avatarSize,
                                        avatar: getIt<IMLoginService>()
                                            .userInfo!
                                            .avatar,
                                        name: getIt<IMLoginService>()
                                            .userInfo!
                                            .name
                                            .or(getIt<IMLoginService>()
                                                .userInfo!
                                                .accountId),
                                        nameColor:
                                            widget.chatUIConfig?.userNickColor,
                                        fontSize: widget
                                            .chatUIConfig?.userNickTextSize,
                                        radius: widget
                                            .chatUIConfig?.avatarCornerRadius,
                                        bgCode: CustomAvatarColor.avatarColor(
                                          content: getIt<IMLoginService>()
                                              .userInfo!
                                              .accountId,
                                        ),
                                      ),
                                    )
                                ],
                              ));
                            },
                          )
                        ],
                      ),
                    )
            ],
          ),
          onVisibilityChanged: _onVisibleChange,
        );
      },
    );
  }

  @override
  bool get wantKeepAlive => _childKeepAlive;
}

class _DesktopRainbowText extends StatefulWidget {
  const _DesktopRainbowText(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_DesktopRainbowText> createState() => _DesktopRainbowTextState();
}

class _DesktopRainbowTextState extends State<_DesktopRainbowText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return ShaderMask(
          shaderCallback: (Rect bounds) {
            return LinearGradient(
              begin: Alignment(-1.0 + 2.0 * t, 0.0),
              end: Alignment(1.0 + 2.0 * t, 0.0),
              colors: const <Color>[
                Colors.red,
                Colors.orange,
                Colors.yellow,
                Colors.green,
                Colors.blue,
                Colors.indigo,
                Colors.purple,
              ],
              tileMode: TileMode.mirror,
            ).createShader(Offset.zero & bounds.size);
          },
          blendMode: BlendMode.srcIn,
          child: Text(
            widget.text,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: widget.style.copyWith(color: Colors.white),
          ),
        );
      },
    );
  }
}

class MessageItemConfig {
  // 是否展示消息发送loading状态
  bool showMsgLoadingState = true;

  // 是否展示消息通用背景
  bool showMsgCommonBg = true;

  MessageItemConfig(
      {this.showMsgLoadingState = true, this.showMsgCommonBg = true});
}
