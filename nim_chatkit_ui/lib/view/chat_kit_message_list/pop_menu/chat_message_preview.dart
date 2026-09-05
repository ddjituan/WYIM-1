// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:nim_chatkit/extension.dart';
import 'package:nim_chatkit/message/message_helper.dart';
import 'package:nim_chatkit/message/message_reply_info.dart';
import 'package:nim_chatkit/message/message_revoke_info.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart' as ui_helper;
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/helper/merge_message_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/model/red_packet_claim_tip.dart';
import 'package:nim_chatkit_ui/model/revoke_custom_message.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_audio_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_avChat_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_file_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_image_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_merged_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_multi_line_text_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_nonsupport_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_notify_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_text_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_tips_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_video_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_item.dart'
    show MessageItemConfig;
import 'package:nim_chatkit_ui/view_model/chat_view_model.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_plugin_core_kit/netease_plugin_core_kit.dart';
import 'package:provider/provider.dart';
import 'package:common/common.dart';
import 'package:nim_chatkit_ui/model/sticker_attachment.dart';
import 'package:nim_chatkit_ui/model/user_card_attachment.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_sticker_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_money_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_user_card_item.dart';

/// 复用消息气泡 UI，保证长按弹出的 Hero 动画前后形态一致。
class ChatMessageHeroPreview extends StatelessWidget {
  const ChatMessageHeroPreview({
    Key? key,
    required this.message,
    required this.maxWidth,
    this.chatUIConfig,
    this.margin = EdgeInsets.zero,
    this.onTapReply,
    this.enableReedit = true,
  }) : super(key: key);

  final ChatMessage message;
  final double maxWidth;
  final ChatUIConfig? chatUIConfig;
  final EdgeInsetsGeometry margin;
  final ValueChanged<String>? onTapReply;
  final bool enableReedit;

  bool get _isSelf {
    if (ui_helper.ChatMessageHelper.isReceivedMessageFromAi(
        message.nimMessage)) {
      return false;
    }
    return message.nimMessage.isSelf == true;
  }

  ChatMoneyMessage? _parseMoneyMessage(NIMMessage message) {
    dynamic attachment = message.attachment;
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

  @override
  Widget build(BuildContext context) {
    final decoration = _messageDecoration();
    final children = <Widget>[];

    if (message.isRevoke) {
      children.add(_buildRevokedMessage(context));
    } else {
      if (_showReplyMessage()) {
        children.add(_buildMessageReply(context));
      }
      children.add(_buildMessageContent(context));
    }

    return Container(
      margin: margin,
      decoration: decoration,
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Column(
        crossAxisAlignment:
            _isSelf ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildMessageContent(BuildContext context) {
    final messageBuilder = chatUIConfig?.messageBuilder ??
        ChatKitClient.instance.chatUIConfig.messageBuilder;
    switch (message.nimMessage.messageType) {
      case NIMMessageType.text:
        if (messageBuilder?.textMessageBuilder != null) {
          return messageBuilder!.textMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageTextItem(
          message: message.nimMessage,
          chatUIConfig: chatUIConfig,
        );
      case NIMMessageType.audio:
        if (messageBuilder?.audioMessageBuilder != null) {
          return messageBuilder!.audioMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageAudioItem(message: message.nimMessage);
      case NIMMessageType.image:
        if (messageBuilder?.imageMessageBuilder != null) {
          return messageBuilder!.imageMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageImageItem(message: message.nimMessage);
      case NIMMessageType.video:
        if (messageBuilder?.videoMessageBuilder != null) {
          return messageBuilder!.videoMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageVideoItem(
          message: message.nimMessage,
          reuseInlineSession: false,
        );
      case NIMMessageType.notification:
        if (NotifyHelper.shouldPurgeNotification(message.nimMessage)) {
          return Container();
        }
        if (messageBuilder?.notifyMessageBuilder != null) {
          return messageBuilder!.notifyMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageNotificationItem(message: message.nimMessage);
      case NIMMessageType.tip:
        if (messageBuilder?.tipsMessageBuilder != null) {
          return messageBuilder!.tipsMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageTipsItem(message: message.nimMessage);
      case NIMMessageType.file:
        if (messageBuilder?.fileMessageBuilder != null) {
          return messageBuilder!.fileMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageFileItem(message: message.nimMessage);
      case NIMMessageType.call:
        if (messageBuilder?.avChatMessageBuilder != null) {
          return messageBuilder!.avChatMessageBuilder!(message.nimMessage);
        }
        return ChatKitMessageAvChatItem(message: message.nimMessage);
      case NIMMessageType.location:
      default:
        if (message.nimMessage.messageType == NIMMessageType.location &&
            messageBuilder?.locationMessageBuilder != null) {
          return messageBuilder!.locationMessageBuilder!(message.nimMessage);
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
              isSelf: _isSelf,
            );
          }
          if (message.nimMessage.text == kCustomMessageStickerKey) {
            final sticker = StickerAttachment.fromMessage(message.nimMessage);
            if (sticker != null) {
              return ChatKitMessageStickerItem(
                message: message.nimMessage,
                sticker: sticker,
                showBg: false,
              );
            }
          }
          if (message.nimMessage.text == kCustomMessageNamecardKey) {
            final userCard = UserCardAttachment.fromMessage(message.nimMessage);
            if (userCard != null) {
              return ChatKitMessageUserCardItem(
                message: message.nimMessage,
                userCard: userCard,
              );
            }
          }
          final mergedMessage =
              MergeMessageHelper.parseMergeMessage(message.nimMessage);
          final multiLineMap =
              MessageHelper.parseMultiLineMessage(message.nimMessage);
          final multiLineTitle = multiLineMap?[ChatMessage.keyMultiLineTitle];
          final multiLineBody = multiLineMap?[ChatMessage.keyMultiLineBody];
          if (mergedMessage != null) {
            if (messageBuilder?.mergedMessageBuilder != null) {
              return messageBuilder!.mergedMessageBuilder!
                  .call(message.nimMessage);
            }
            return ChatKitMessageMergedItem(
              message: message.nimMessage,
              mergedMessage: mergedMessage,
              chatUIConfig: chatUIConfig,
            );
          } else if (multiLineTitle != null) {
            return ChatKitMessageMultiLineItem(
              message: message.nimMessage,
              chatUIConfig: chatUIConfig,
              title: multiLineTitle,
              body: multiLineBody,
            );
          }
        }
        final pluginBuilder = NimPluginCoreKit()
            .messageBuilderPool
            .buildMessageContent(context, message.nimMessage);
        if (pluginBuilder != null) {
          return pluginBuilder;
        }
        if (messageBuilder?.extendBuilder != null) {
          final builder =
              messageBuilder!.extendBuilder![message.nimMessage.messageType];
          if (builder != null) {
            return builder(message.nimMessage);
          }
        }
        return ChatKitMessageNonsupportItem();
    }
  }

  Widget _buildRevokedMessage(BuildContext context) {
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
    if ((localExtension?[ChatMessage.keyRevokeMsgContent] is Map) &&
        (localExtension?[ChatMessage.keyRevokeMsgContent] as Map?)
                ?.isNotEmpty ==
            true) {
      final rawRevokeContent =
          (localExtension![ChatMessage.keyRevokeMsgContent] as Map);
      final revokeContent = <String, dynamic>{};
      rawRevokeContent.forEach((key, value) {
        revokeContent[key.toString()] = value;
      });
      revokedMessageInfo =
          RevokedMessageInfo.fromMap(revokeContent.cast<String, dynamic>());
    }
    final displayText = message.nimMessage.text?.isNotEmpty == true
        ? message.nimMessage.text!
        : S.of(context).chatMessageHaveBeenRevoked;
    final textStyle = TextStyle(
      fontSize: _getMessageTextSize(),
      color: _getMessageTextColor(),
    );
    return Padding(
      padding: const EdgeInsets.only(left: 16, top: 12, right: 16, bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(displayText, style: textStyle),
          if (enableReedit && _shouldShowReedit(revokedMessageInfo))
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                context.read<ChatViewModel>().reeditMessage =
                    revokedMessageInfo;
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  S.of(context).chatMessageReedit,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: _getMessageTextSize(),
                    color: '#1861DF'.toColor(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool _shouldShowReedit(RevokedMessageInfo? revokedInfo) {
    return revokedInfo != null;
  }

  Widget _buildMessageReply(BuildContext context) {
    final messageRefer = _getReplyMessageRefer();
    if (messageRefer == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(left: 16, top: 12, right: 16),
      child: GestureDetector(
        onTap: onTapReply == null
            ? null
            : () => onTapReply?.call(messageRefer.messageClientId ?? ''),
        child: FutureBuilder<String>(
          future: ui_helper.ChatMessageHelper.getReplayMessageText(
            context,
            messageRefer,
            message.nimMessage.conversationId ?? '',
          ),
          builder: (context, snapshot) {
            final replyText = snapshot.data ?? '';
            return Text(
              '| $replyText',
              textWidthBasis: TextWidthBasis.parent,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: TextStyle(fontSize: 13, color: '#929299'.toColor()),
            );
          },
        ),
      ),
    );
  }

  bool _showReplyMessage() {
    final refer = _getReplyMessageRefer();
    return refer?.messageClientId?.isNotEmpty == true;
  }

  NIMMessageRefer? _getReplyMessageRefer() {
    if (message.nimMessage.threadReply != null &&
        message.nimMessage.threadReply?.messageClientId?.isNotEmpty == true) {
      return message.nimMessage.threadReply;
    }
    if (message.nimMessage.serverExtension?.isNotEmpty == true) {
      final remoteExtension =
          jsonDecode(message.nimMessage.serverExtension!) as Map?;
      final replyInfoMap = remoteExtension?[ChatMessage.keyReplyMsgKey]
          as Map<dynamic, dynamic>?;
      if (replyInfoMap != null) {
        final info =
            ReplyMessageInfo.fromMap(replyInfoMap.cast<String, dynamic>());
        return NIMMessageRefer(
          senderId: info.from,
          conversationId: info.to,
          receiverId: info.receiverId,
          messageClientId: info.idClient,
          messageServerId: info.idServer,
          conversationType: ConversationTypeEx.getTypeFromValue(info.scene),
          createTime: info.time,
        );
      }
    }
    return null;
  }

  BoxDecoration _messageDecoration() {
    if (_isSelf && chatUIConfig?.selfMessageBg != null) {
      return chatUIConfig!.selfMessageBg!;
    }
    if (!_isSelf && chatUIConfig?.receiveMessageBg != null) {
      return chatUIConfig!.receiveMessageBg!;
    }
    final showCommonBg =
        _getMessageItemConfig(message.nimMessage).showMsgCommonBg;
    final Color color = _isSelf ? '#D6E5F6'.toColor() : '#E8EAED'.toColor();
    return BoxDecoration(
      color: showCommonBg ? color : Colors.transparent,
      borderRadius: _isSelf
          ? const BorderRadius.only(
              topLeft: Radius.circular(12),
              bottomLeft: Radius.circular(12),
              bottomRight: Radius.circular(12),
            )
          : const BorderRadius.only(
              topRight: Radius.circular(12),
              bottomLeft: Radius.circular(12),
              bottomRight: Radius.circular(12),
            ),
    );
  }

  MessageItemConfig _getMessageItemConfig(NIMMessage nimMessage) {
    if (nimMessage.messageType == NIMMessageType.image ||
        nimMessage.messageType == NIMMessageType.video ||
        nimMessage.messageType == NIMMessageType.location) {
      return MessageItemConfig(showMsgCommonBg: false);
    }
    if (nimMessage.messageType == NIMMessageType.file) {
      return MessageItemConfig(
          showMsgCommonBg: false, showMsgLoadingState: true);
    }
    if (nimMessage.messageType == NIMMessageType.custom) {
      final money = _parseMoneyMessage(nimMessage);
      if (money != null) {
        return MessageItemConfig(showMsgCommonBg: false);
      }
      if (nimMessage.text == kCustomMessageStickerKey) {
        return MessageItemConfig(showMsgCommonBg: false);
      }
    }
    return MessageItemConfig();
  }

  double _getMessageTextSize() {
    if (_isSelf && chatUIConfig?.sendMessageTextSize != null) {
      return chatUIConfig!.sendMessageTextSize!;
    }
    return chatUIConfig?.receiveMessageTextSize ?? 16;
  }

  Color _getMessageTextColor() {
    if (_isSelf && chatUIConfig?.sendMessageTextColor != null) {
      return chatUIConfig!.sendMessageTextColor!;
    }
    return chatUIConfig?.receiveMessageTextColor ?? '#333333'.toColor();
  }
}
