// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/unread_message.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/model/custom_type_constant.dart';
import 'package:nim_chatkit/router/imkit_router_constants.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit_ui/helper/chat_navigation_cache.dart';
import 'package:nim_chatkit_ui/helper/chat_draft_store.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:netease_plugin_core_kit/netease_plugin_core_kit.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/helper/image_message_caption.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart' as chat_l10n;
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';
import 'package:nim_chatkit_ui/model/red_packet_claim_tip.dart';
import 'package:nim_chatkit_ui/model/revoke_custom_message.dart';
import 'package:nim_chatkit_ui/view/input/emoji/emoji.dart';
import 'package:nim_conversationkit_ui/conversation_kit_client.dart';
import 'package:nim_chatkit_ui/view/money/transfer_bubble_status_text.dart';
import 'package:nim_conversationkit_ui/l10n/S.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit/message/message_helper.dart';

import '../model/conversation_info.dart';

Future<void> preparePendingPinnedPreviewBeforeEnterChat(
    ConversationInfo conversationInfo) async {
  final conversationType = conversationInfo.getConversationType();
  final conversationId = conversationInfo.getConversationId();
  if (conversationType != NIMConversationType.team &&
      conversationType != NIMConversationType.superTeam) {
    ChatNavigationCache.setPendingPinnedServerExtension(
      conversationId: conversationId,
      conversationType: conversationType,
      serverExtension: null,
    );
    return;
  }

  final teamType = conversationType == NIMConversationType.superTeam
      ? NIMTeamType.typeSuper
      : NIMTeamType.typeNormal;
  String? serverExtension;
  try {
    final teamInfo =
        await TeamRepo.getTeamInfo(conversationInfo.targetId, teamType);
    serverExtension = teamInfo?.serverExtension;
  } catch (_) {
    serverExtension = null;
  }

  ChatNavigationCache.setPendingPinnedServerExtension(
    conversationId: conversationId,
    conversationType: conversationType,
    serverExtension: serverExtension,
  );
}

Map<String, String> _buildEmojiTagMap(String targetKey) {
  final result = <String, String>{};
  for (final item in emojiData) {
    final tag = item['tag'];
    final localizedTag = item[targetKey];
    if (tag is String && localizedTag is String && tag.isNotEmpty) {
      result[tag] = localizedTag;
    }
  }
  return result;
}

final Map<String, String> _emojiTagEnMap = _buildEmojiTagMap('tagEn');
final Map<String, String> _emojiTagViMap = _buildEmojiTagMap('tagVi');

String _replaceEmojiTags(String text, Map<String, String> replacements) {
  var result = text;
  replacements.forEach((sourceTag, targetTag) {
    result = result.replaceAll(sourceTag, targetTag);
  });
  return result;
}

bool isSupportMessageType(NIMMessageType? type) {
  return type == NIMMessageType.text ||
      type == NIMMessageType.audio ||
      type == NIMMessageType.image ||
      type == NIMMessageType.video ||
      type == NIMMessageType.notification ||
      type == NIMMessageType.tip ||
      type == NIMMessageType.file ||
      type == NIMMessageType.location;
}

/// 会话列表Item的高度，设置到ListView中的itemExtent，提高性能
final double conversationItemHeight = 70;

class _LastMessageInfo {
  const _LastMessageInfo({
    required this.content,
    this.isDraft = false,
    this.senderName,
    this.isSystemAccount = false,
    this.userLevel,
    this.enterpriseAccount,
    this.serverExtension,
    this.alertPrefix,
    this.suppressStoreAlert = false,
  });

  final String content;
  final bool isDraft;
  final String? senderName;
  final bool isSystemAccount;
  final dynamic userLevel;
  final EnterpriseAccount? enterpriseAccount;
  final String? serverExtension;

  /// 待领取红包/转账时的红色前缀，如 [红包]、[转账]
  final String? alertPrefix;

  /// 预览消息已是不可领取的红包/转账时，忽略本地 pending 缓存的前缀。
  final bool suppressStoreAlert;
}

/// 会话预览缓存：列表重排或异步刷新时避免最后一条消息闪空。
class _LastMessagePreviewCache {
  _LastMessagePreviewCache._();

  static final Map<String, _LastMessageInfo> _byConversation = {};

  static _LastMessageInfo? read(String conversationId) =>
      _byConversation[conversationId];

  static void write(String conversationId, _LastMessageInfo info) {
    _byConversation[conversationId] = info;
  }
}

class _ConversationLastMessagePreviewHost extends StatefulWidget {
  const _ConversationLastMessagePreviewHost({
    required this.previewKey,
    required this.conversationId,
    required this.loadPreview,
    required this.builder,
  });

  final String previewKey;
  final String conversationId;
  final Future<_LastMessageInfo> Function() loadPreview;
  final Widget Function(BuildContext context, _LastMessageInfo messageInfo)
      builder;

  @override
  State<_ConversationLastMessagePreviewHost> createState() =>
      _ConversationLastMessagePreviewHostState();
}

class _ConversationLastMessagePreviewHostState
    extends State<_ConversationLastMessagePreviewHost> {
  _LastMessageInfo? _info;
  int _loadGeneration = 0;
  String? _loadedPreviewKey;

  @override
  void initState() {
    super.initState();
    _info = _LastMessagePreviewCache.read(widget.conversationId);
    _scheduleLoad();
  }

  @override
  void didUpdateWidget(
      covariant _ConversationLastMessagePreviewHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conversationId != widget.conversationId) {
      _info = _LastMessagePreviewCache.read(widget.conversationId);
      _loadedPreviewKey = null;
    }
    if (oldWidget.previewKey != widget.previewKey ||
        oldWidget.conversationId != widget.conversationId) {
      _scheduleLoad();
    }
  }

  void _scheduleLoad() {
    if (_loadedPreviewKey == widget.previewKey) {
      return;
    }
    final generation = ++_loadGeneration;
    widget.loadPreview().then((info) {
      if (!mounted || generation != _loadGeneration) {
        return;
      }
      _loadedPreviewKey = widget.previewKey;
      _LastMessagePreviewCache.write(widget.conversationId, info);
      setState(() => _info = info);
    });
  }

  @override
  Widget build(BuildContext context) {
    final messageInfo =
        _info ?? const _LastMessageInfo(content: '', isSystemAccount: false);
    return widget.builder(context, messageInfo);
  }
}

class ConversationItem extends StatelessWidget {
  const ConversationItem(
      {Key? key,
      required this.conversationInfo,
      required this.config,
      required this.index,
      this.backgroundColor})
      : super(key: key);

  final ConversationInfo conversationInfo;
  final ConversationItemConfig config;
  final int index;
  final Color? backgroundColor;

  bool get _isGroupConversation =>
      conversationInfo.getConversationType() == NIMConversationType.team ||
      conversationInfo.getConversationType() == NIMConversationType.superTeam;

  Future<_LastMessageInfo> _getLastMessageInfo(BuildContext context) async {
    final lastMsg = conversationInfo.getLastMessage();
    final previewMessage =
        await ChatMessageHelper.resolveConversationPreviewMessage(
      conversationId: conversationInfo.getConversationId(),
      lastMessage: lastMsg,
    );
    final moneyPreview = previewMessage != null
        ? await _resolveMoneyLastMessagePreviewFromMessage(
            context, previewMessage)
        : await _resolveMoneyLastMessagePreview(context);
    final claimTipPreview = moneyPreview == null
        ? await _resolveClaimTipLastMessagePreview(
            context,
            previewMessage ?? lastMsg,
          )
        : null;
    final content = moneyPreview?.content ??
        claimTipPreview ??
        (previewMessage != null
            ? ChatMessageHelper.getMessageBrief(previewMessage)
            : await _getLastMessageContent(context));
    final draftPreview = NavigationHelper.isDesktop
        ? await ChatDraftStore.instance
            .loadDraftPreview(conversationInfo.getConversationId())
        : null;
    final bool isDraft = draftPreview?.isNotEmpty == true;
    final resolvedContent = isDraft ? draftPreview! : content;
    String? senderName;
    final isClaimTipPreview = claimTipPreview != null;
    if (_isGroupConversation && !isClaimTipPreview) {
      bool isHideSenderName = false;
      RevokeCustomMessageData? revokeMessage;
      try {
        final raw =
            previewMessage?.attachment?.raw ?? lastMsg?.attachment?.raw ?? '{}';
        revokeMessage = RevokeCustomMessageData.fromPayloadMap(jsonDecode(raw));
      } catch (e) {}
      if (revokeMessage != null) {
        final userInfo = getIt<IMLoginService>().userInfo;
        final myId = userInfo?.accountId;
        if (revokeMessage.targetId != myId &&
            revokeMessage.revokerId != myId &&
            (userInfo?.gender ?? CustomUserType.normal) ==
                CustomUserType.normal) {
          senderName = null;
          isHideSenderName = true;
        }
      }
      if (!isHideSenderName) {
        final senderId =
            previewMessage?.senderId ?? lastMsg?.messageRefer?.senderId;
        if (senderId?.isNotEmpty == true) {
          try {
            senderName = await NotifyHelper.getTeamMemberDisplayName(
                conversationInfo.targetId, senderId!);
          } catch (_) {
            try {
              senderName = await senderId!.getUserName(needAlias: false);
            } catch (_) {
              senderName = senderId;
            }
          }
        }
      }
    }
    bool isSystemAccount = false;
    dynamic userLevel;
    EnterpriseAccount? enterpriseAccount;
    if (!_isGroupConversation && getIt.isRegistered<ContactProvider>()) {
      try {
        final contact = await getIt<ContactProvider>()
            .getContact(conversationInfo.targetId, needFriend: false);
        isSystemAccount = contact?.user.gender == CustomUserType.system;
        userLevel = contact?.user.mobile;
        enterpriseAccount =
            EnterpriseAccount.fromJson(jsonDecode(contact?.user.email ?? '{}'));
      } catch (_) {}
    }
    return _LastMessageInfo(
      content: resolvedContent,
      isDraft: isDraft,
      senderName: senderName,
      isSystemAccount: isSystemAccount,
      userLevel: userLevel,
      enterpriseAccount: enterpriseAccount,
      serverExtension: lastMsg?.serverExtension,
      alertPrefix: isDraft ? null : moneyPreview?.alertPrefix,
      suppressStoreAlert:
          isDraft ? false : (moneyPreview?.suppressStoreAlert ?? false),
    );
  }

  void _clearStaleMoneyPending(ChatMoneyMessage money, bool pendingForMe) {
    if (pendingForMe) {
      return;
    }
    final tradeNo = money.tradeNo;
    if (tradeNo == null || tradeNo.isEmpty) {
      return;
    }
    unawaited(MoneyPendingStore.instance.clearByTradeNo(tradeNo));
  }

  /// 解析最后一条红包/转账预览：待我领取时带红色前缀
  Future<({String content, String? alertPrefix, bool suppressStoreAlert})?>
      _resolveMoneyLastMessagePreview(BuildContext context) {
    return _resolveMoneyLastMessagePreviewFromMessage(
      context,
      conversationInfo.getLastMessage(),
    );
  }

  Future<({String content, String? alertPrefix, bool suppressStoreAlert})?>
      _resolveMoneyLastMessagePreviewFromMessage(
    BuildContext context,
    dynamic message,
  ) async {
    if (message == null || message.messageType != NIMMessageType.custom) {
      return null;
    }
    String? raw;
    try {
      raw = message.attachment?.raw;
    } catch (_) {
      raw = null;
    }
    final fallbackSenderId = message is NIMMessage
        ? message.senderId
        : message.messageRefer?.senderId;
    final fallbackCreateTime = message is NIMMessage
        ? message.createTime
        : message.messageRefer?.createTime;
    final money = ChatMoneyMessage.fromAttachment(
      customMessageKey: message.text,
      raw: raw,
      fallbackSenderId: fallbackSenderId,
      fallbackCreateTime: fallbackCreateTime,
    );
    if (money == null) {
      return null;
    }

    final accountId = getIt<IMLoginService>().userInfo?.accountId ?? '';
    final pendingForMe = accountId.isNotEmpty && money.canTakeAction(accountId);
    final l10n = chat_l10n.S.of(context) as ChatKitClientLocalizations;

    if (money.isRedPacket) {
      final greeting = money.title.trim().isNotEmpty
          ? money.title.trim()
          : l10n.moneyGreetingDefault;
      _clearStaleMoneyPending(money, pendingForMe);
      if (pendingForMe) {
        return (
          content: greeting,
          alertPrefix: l10n.moneyConversationRedPacket,
          suppressStoreAlert: false,
        );
      }
      return (
        content: '${l10n.moneyConversationRedPacket} $greeting',
        alertPrefix: null as String?,
        suppressStoreAlert: true,
      );
    }

    if (money.isTransfer) {
      final isSender = accountId.isNotEmpty && money.senderId == accountId;
      final isReceiver = accountId.isNotEmpty && money.receiverId == accountId;
      final isGroupTransfer = money.transferTeamId?.isNotEmpty == true ||
          money.transferSubType == MoneyApiService.transferTypeGroup;
      final isObserver = isGroupTransfer && !isSender && !isReceiver;
      final status = money.resolveTransferBubbleStatus(
        isTransferSender: isSender,
        isObserver: isObserver,
      );
      final text = transferBubbleStatusText(
        status,
        l10n,
        isReceiveEvent: money.isReceiveEvent,
        transferNote: money.note,
      );
      final canReceive = status == ChatTransferBubbleStatus.pendingReceiver;
      _clearStaleMoneyPending(money, canReceive);
      if (canReceive) {
        return (
          content: text,
          alertPrefix: l10n.moneyConversationTransfer,
          suppressStoreAlert: false,
        );
      }
      return (
        content: '${l10n.moneyConversationTransfer} $text',
        alertPrefix: null as String?,
        suppressStoreAlert: true,
      );
    }
    return null;
  }

  Future<String?> _resolveClaimTipLastMessagePreview(
    BuildContext context,
    dynamic message,
  ) async {
    if (message == null || message.messageType != NIMMessageType.custom) {
      return null;
    }
    String? raw;
    try {
      raw = message is NIMMessage
          ? message.attachment?.raw
          : message.attachment?.raw;
    } catch (_) {
      raw = null;
    }
    if (raw == null || raw.isEmpty) {
      return null;
    }
    Map<String, dynamic>? payload;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        payload = Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      return null;
    }
    if (payload == null) {
      return null;
    }
    final claimTip = RedPacketClaimTipData.fromPayloadMap(payload);
    if (claimTip == null) {
      return null;
    }
    final viewerId = IMKitClient.account();
    if (!claimTip.isVisibleTo(viewerId)) {
      return null;
    }
    final l10n = chat_l10n.S.of(context) as ChatKitClientLocalizations;
    final teamId = _isGroupConversation ? conversationInfo.targetId : null;
    String? claimerDisplayName;
    String? packetSenderDisplayName;
    if (viewerId == claimTip.claimerId) {
      packetSenderDisplayName =
          await ChatMessageHelper.resolveMemberDisplayName(
        accountId: claimTip.packetSenderId,
        teamId: teamId,
      );
    } else {
      claimerDisplayName = await ChatMessageHelper.resolveMemberDisplayName(
        accountId: claimTip.claimerId,
        teamId: teamId,
      );
    }
    final body = claimTip.buildConversationPreviewBody(
      i18n: l10n,
      viewerAccountId: viewerId,
      claimerDisplayName: claimerDisplayName,
      packetSenderDisplayName: packetSenderDisplayName,
    );
    if (body.isEmpty) {
      return null;
    }
    return '${l10n.moneyConversationRedPacket} $body';
  }

  /// 本地缓存中该会话是否仍有待领取红包/待接收转账
  String? _resolvePendingAlertPrefix(BuildContext context) {
    final targetId = conversationInfo.targetId;
    if (targetId.isEmpty) {
      return null;
    }
    final pendingType = MoneyPendingStore.instance.primaryTypeFor(targetId);
    if (pendingType == null) {
      return null;
    }
    final l10n = chat_l10n.S.of(context);
    return pendingType == MoneyPendingType.redPacket
        ? l10n.moneyConversationRedPacket
        : l10n.moneyConversationTransfer;
  }

  Future<String> _getLastMessageContent(BuildContext context) async {
    var configMessageContent =
        config.lastMessageContentBuilder?.call(context, conversationInfo);
    if (configMessageContent?.isNotEmpty == true) {
      return configMessageContent!;
    }
    switch (conversationInfo.getLastMessage()?.messageType) {
      case NIMMessageType.text:
        var text = Encrypt.shared
            .decrypt(conversationInfo.getLastMessage()?.text ?? '');

        // final currentLanguage = CommonUIDefaultLanguage.commonDefaultLanguage;
        // if (text.isNotEmpty) {
        //   if (currentLanguage == languageEn) {
        //     text = _replaceEmojiTags(text, _emojiTagEnMap);
        //   } else if (currentLanguage == 'vi') {
        //     text = _replaceEmojiTags(text, _emojiTagViMap);
        //   }
        // }
        return text;
      case NIMMessageType.tip:
        var remoteExtension = null;
        final msg = conversationInfo.getLastMessage();
        if (msg == null) {
          return S.of(context).tipMessageType;
        }
        if (msg.serverExtension?.isNotEmpty == true) {
          try {
            remoteExtension = jsonDecode(msg.serverExtension!);
          } catch (e) {}
        }
        if (remoteExtension != null &&
            remoteExtension[RouterConstants.keyTeamCreatedTip] != null) {
          return remoteExtension[RouterConstants.keyTeamCreatedTip];
        }
        final text = Encrypt.shared
            .decrypt(conversationInfo.getLastMessage()?.text ?? '');
        return text.or(S.of(context).tipMessageType);
      case NIMMessageType.audio:
        return S.of(context).audioMessageType;
      case NIMMessageType.image:
        final imageMessage = conversationInfo.getLastMessage();
        final caption = imageCaptionText(
          text: imageMessage?.text,
          attachment: imageMessage?.attachment,
        );
        if (caption != null && caption.isNotEmpty) {
          return caption;
        }
        return S.of(context).imageMessageType;
      case NIMMessageType.video:
        return S.of(context).videoMessageType;
      case NIMMessageType.notification:
        final msgResult = await NimCore.instance.messageService
            .getMessageListByIds(messageClientIds: [
          conversationInfo.getLastMessage()!.messageRefer?.messageClientId ?? ''
        ]);
        if (msgResult.isSuccess &&
            msgResult.data != null &&
            msgResult.data!.isNotEmpty) {
          return NotifyHelper.getNotificationText(msgResult.data!.first);
        }
        return S.of(context).notificationMessageType;
      case NIMMessageType.file:
        return S.of(context).fileMessageType;
      case NIMMessageType.location:
        return S.of(context).locationMessageType;
      case NIMMessageType.call:
        final attachment = conversationInfo.getLastMessage()?.attachment
            as NIMMessageCallAttachment;
        if (attachment.type == BillMessage.videoBill) {
          return S.of(context).chatMessageBriefVideoCall;
        } else if (attachment.type == BillMessage.voiceBill) {
          return S.of(context).chatMessageBriefAudioCall;
        } else {
          return S.of(context).chatMessageNonsupportType;
        }
      case NIMMessageType.custom:
        var customLastMessageContent =
            _getCustomLastMessageBrief(context, conversationInfo);
        if (customLastMessageContent?.isNotEmpty == true) {
          return customLastMessageContent!;
        }
        //插件消息
        var pluginLastContent = NimPluginCoreKit()
            .conversationPool
            .buildConversationLastText(conversationInfo.conversation);
        if (pluginLastContent != null) {
          return pluginLastContent;
        }
        return conversationInfo.getLastMessage()?.text ??
            S.of(context).chatMessageNonsupportType;
      default:
        return conversationInfo.getLastMessage()?.text ??
            S.of(context).chatMessageNonsupportType;
    }
  }

  String? _getCustomLastMessageBrief(
      BuildContext context, ConversationInfo conversationInfo) {
    final lastMessage = conversationInfo.getLastMessage();
    if (lastMessage == null) {
      return null;
    }
    if (lastMessage.text != null && lastMessage.text!.isNotEmpty) {
      final customKey = lastMessage.text!;
      if (customKey == kCustomMessageStickerKey) {
        return S.of(context).stickerMessageType;
      } else if (customKey == kCustomMessageNamecardKey) {
        return S.of(context).nameCardMessageType;
      }
    }
    final attachment = lastMessage.attachment;
    if (attachment is NIMMessageAttachment && attachment.raw != null) {
      final decoded = json.decode(attachment.raw!);
      if (decoded is Map<String, dynamic>) {
        final claimTip = RedPacketClaimTipData.fromPayloadMap(decoded);
        if (claimTip != null) {
          final viewerId = IMKitClient.account();
          if (!claimTip.isVisibleTo(viewerId)) {
            return null;
          }
          final body = claimTip.buildConversationPreviewBody(
            i18n: chat_l10n.S.of(context),
            viewerAccountId: viewerId,
          );
          if (body.isEmpty) {
            return null;
          }
          return '${chat_l10n.S.of(context).moneyConversationRedPacket} $body';
        }
        final revokeMessage = RevokeCustomMessageData.fromPayloadMap(decoded);
        if (revokeMessage != null) {
          final userInfo = getIt<IMLoginService>().userInfo;
          final myId = userInfo?.accountId;
          if (revokeMessage.targetId != myId &&
              revokeMessage.revokerId != myId &&
              (userInfo?.gender ?? CustomUserType.normal) ==
                  CustomUserType.normal) {
            return revokeMessage.buildNormalDisplayText(
              i18n: chat_l10n.S.of(context),
              viewerAccountId: myId,
            );
          }
          return revokeMessage.buildDisplayText(
            i18n: chat_l10n.S.of(context),
            viewerAccountId: myId,
          );
        }

        if (decoded[CustomMessageKey.type] ==
            CustomMessageType.customMergeMessageType) {
          return S.of(context).chatHistoryBrief;
        }
        if (decoded[CustomMessageKey.type] ==
            CustomMessageType.customMultiLineMessageType) {
          var dataMap = decoded[CustomMessageKey.data] as Map?;
          var title = dataMap?[ChatMessage.keyMultiLineTitle] as String?;
          if (title != null) {
            return title;
          }
        }
      }
    }
    return null;
  }

  final avatarSize = 50.0;

  @override
  Widget build(BuildContext context) {
    String? avatar = conversationInfo.getAvatar();
    final lastMessage = conversationInfo.getLastMessage();
    final refer = lastMessage?.messageRefer;
    final lastMessageIdentity = refer?.messageClientId?.isNotEmpty == true
        ? refer!.messageClientId!
        : (refer?.messageServerId?.isNotEmpty == true
            ? refer!.messageServerId!
            : '${refer?.createTime ?? 0}_${refer?.senderId ?? ''}_${lastMessage?.messageType?.index ?? -1}');
    final previewKey =
        '${conversationInfo.getConversationType()}_${conversationInfo.getConversationId()}_${lastMessageIdentity}_${conversationInfo.getUnreadCount()}';
    return _ConversationLastMessagePreviewHost(
      previewKey: previewKey,
      conversationId: conversationInfo.getConversationId(),
      loadPreview: () => _getLastMessageInfo(context),
      builder: (context, messageInfo) {
        return ValueListenableBuilder<int>(
          valueListenable: MoneyPendingStore.instance.revision,
          builder: (context, _, __) {
            final pendingAlertPrefix = _resolvePendingAlertPrefix(context);
            final effectiveAlertPrefix = messageInfo.isDraft
                ? null
                : (messageInfo.alertPrefix ??
                    (messageInfo.suppressStoreAlert
                        ? null
                        : pendingAlertPrefix));
            final showSystemBadge =
                !_isGroupConversation && messageInfo.isSystemAccount;
            bool isNormalAccount = (getIt<IMLoginService>().userInfo?.gender ??
                    CustomUserType.normal) ==
                CustomUserType.normal;

            final text = messageInfo.content;
            var matches = RegExp("\\[[^\\[]{1,10}\\]").allMatches(text);
            List<InlineSpan> spans = [];
            int preIndex = 0;
            var remoteExtension = null;
            if (messageInfo.serverExtension?.isNotEmpty == true) {
              remoteExtension = jsonDecode(messageInfo.serverExtension!);
            }
            final scaler = MediaQuery.of(context)
                .textScaler
                .clamp(minScaleFactor: 0.95, maxScaleFactor: 1.05);
            if (matches.isNotEmpty) {
              for (final match in matches) {
                if (match.start > preIndex) {
                  spans.addAll(_buildTextSpans(
                      context, text.substring(preIndex, match.start), preIndex,
                      end: match.start, remoteExtension: remoteExtension));
                }
                var span = ChatMessageHelper.imageSpan(match.group(0));
                if (span != null) {
                  spans.add(span);
                } else if (match.group(0)?.isNotEmpty == true) {
                  spans.addAll(_buildTextSpans(context, match.group(0)!, 0,
                      remoteExtension: remoteExtension));
                }
                preIndex = match.end;
              }
              if (preIndex < text.length) {
                spans.addAll(_buildTextSpans(
                    context, text.substring(preIndex, text.length), preIndex,
                    remoteExtension: remoteExtension));
              }
            } else {
              spans.addAll(_buildTextSpans(context, text, 0,
                  remoteExtension: remoteExtension));
            }

            return Container(
              height: conversationItemHeight,
              padding: const EdgeInsets.only(
                left: 10,
              ),
              color: backgroundColor ??
                  (conversationInfo.isStickTop()
                      ? Theme.of(context).primaryColor.withOpacity(.1)
                      : Colors.white),
              alignment: Alignment.centerLeft,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: avatarSize,
                    heightFactor: avatarSize,
                    child: InkWell(
                      child: Stack(
                        children: [
                          CustomAvatar(
                            avatar: avatar,
                            name: conversationInfo.getName(),
                            bgCode: CustomAvatarColor.avatarColor(
                                content: conversationInfo.targetId),
                            height: avatarSize,
                            width: avatarSize,
                            radius: avatarSize / 2,
                          ),
                          if (conversationInfo.conversation.type ==
                                  NIMConversationType.p2p &&
                              conversationInfo.isOnline == true &&
                              !isNormalAccount)
                            Positioned(
                              bottom: 1,
                              right: 2,
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: '#84ED85'.toColor(),
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            )
                        ],
                      ),
                      onTap: () async {
                        if (config.avatarClick != null &&
                            config.avatarClick!(conversationInfo, index)) {
                          return;
                        }
                        await preparePendingPinnedPreviewBeforeEnterChat(
                            conversationInfo);
                        ChatNavigationCache.setPendingInitialUnread(
                            conversationInfo.getUnreadCount());
                        goToChatPage(
                          context,
                          conversationInfo.getConversationId(),
                          conversationInfo.getConversationType(),
                        );
                      },
                      onLongPress: () {
                        if (config.avatarLongClick != null &&
                            config.avatarLongClick!(conversationInfo, index)) {
                          return;
                        }
                      },
                    ),
                  ),
                  Positioned(
                    left: 55,
                    top: 5,
                    right: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                            padding: EdgeInsets.only(
                              right: 10,
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          Flexible(
                                            child: MemberLevelName(
                                              name: conversationInfo.getName(),
                                              accountId: conversationInfo
                                                          .conversation.type ==
                                                      NIMConversationType.p2p
                                                  ? conversationInfo.targetId
                                                  : null,
                                              level: messageInfo.userLevel,
                                              showLevelLabel: false,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              forceRedColor: showSystemBadge,
                                              style: TextStyle(
                                                fontSize: config.itemTitleSize,
                                                color: config.itemTitleColor,
                                                fontWeight: FontWeight.bold,
                                                height: 1.3,
                                              ),
                                            ),
                                          ),
                                          if (messageInfo.enterpriseAccount !=
                                              null) ...[
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                '@${messageInfo.enterpriseAccount!.enterprise}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color:
                                                      const Color(0xfff29b4d),
                                                ),
                                              ),
                                            ),
                                          ],
                                          if (showSystemBadge) ...[
                                            const SizedBox(width: 4),
                                            CommonSvgPicture.asset(
                                              'images/admin.svg',
                                              package: 'nim_chatkit_ui',
                                              width: 20,
                                              height: 20,
                                            ),
                                          ]
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      conversationInfo.getFormatTime(),
                                      style: TextStyle(
                                          fontSize: config.itemDateSize,
                                          color: config.itemDateColor),
                                    )
                                  ],
                                );
                              },
                            )),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_isGroupConversation &&
                                      (messageInfo.senderName?.isNotEmpty ==
                                          true))
                                    Padding(
                                      padding: const EdgeInsets.only(right: 70),
                                      child: Text(
                                        messageInfo.senderName!,
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                        textScaler: scaler,
                                        style: TextStyle(
                                          fontSize: config.itemContentSize,
                                          color: config.itemTitleColor,
                                          fontWeight: FontWeight.w500,
                                          height: 1.3,
                                        ),
                                      ),
                                    ),
                                  Text.rich(
                                    TextSpan(children: [
                                      if (messageInfo.isDraft)
                                        TextSpan(
                                          text: '${S.of(context).draftPrefix} ',
                                          style: TextStyle(
                                            fontSize: config.itemContentSize,
                                            color: Colors.red,
                                            height: 1.3,
                                          ),
                                        ),
                                      if (conversationInfo.haveBeenAit &&
                                          (conversationInfo.conversation
                                                      .unreadCount ??
                                                  0) >
                                              0)
                                        TextSpan(
                                          text: S.of(context).somebodyAitMe,
                                          style: TextStyle(
                                            fontSize: config.itemContentSize,
                                            color: config.itemAitTextColor,
                                            height: 1.3,
                                          ),
                                        ),
                                      if (effectiveAlertPrefix?.isNotEmpty ==
                                          true)
                                        TextSpan(
                                          text: '$effectiveAlertPrefix ',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            color: Color(0xFFFA5151),
                                            height: 1.3,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ...spans
                                    ]),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                    textScaler: scaler,
                                  ),
                                ],
                              ),
                            ),
                            if (conversationInfo.isMute())
                              Container(
                                margin: const EdgeInsets.only(
                                  left: 4,
                                  right: 10,
                                  bottom: 4,
                                ),
                                child: Column(
                                  children: [
                                    CommonSvgPicture.asset(
                                      'images/ic_mute.svg',
                                      package: kPackage,
                                    ),
                                    SizedBox(
                                      height: 4,
                                    ),
                                    MuteUnreadMessage(
                                      count: conversationInfo
                                              .conversation.unreadCount ??
                                          0,
                                    ),
                                  ],
                                ),
                              ),
                            if (!conversationInfo.isMute())
                              Container(
                                margin: const EdgeInsets.only(
                                  left: 4,
                                  right: 10,
                                  bottom: 4,
                                ),
                                child: UnreadMessage(
                                  count: conversationInfo
                                          .conversation.unreadCount ??
                                      0,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Positioned(
                  //     right: 0,
                  //     top: 10,
                  //     child: Text(
                  //       conversationInfo.getFormatTime(),
                  //       style: TextStyle(
                  //           fontSize: config.itemDateSize,
                  //           color: config.itemDateColor),
                  //     )),
                  // if (conversationInfo.isMute())
                  //   Positioned(
                  //     right: (conversationInfo.conversation.unreadCount ?? 0) > 0
                  //         ? 30
                  //         : 10,
                  //     bottom: 11,
                  //     child: CommonSvgPicture.asset(
                  //       'images/ic_mute.svg',
                  //       package: kPackage,
                  //     ),
                  //   ),
                  // if (conversationInfo.isMute())
                  //   Positioned(
                  //     right: 10,
                  //     bottom: 10,
                  //     child: MuteUnreadMessage(
                  //       count: conversationInfo.conversation.unreadCount ?? 0,
                  //     ),
                  //   ),
                  // if (!conversationInfo.isMute())
                  //   Positioned(
                  //     right: 10,
                  //     bottom: 10,
                  //     child: UnreadMessage(
                  //       count: conversationInfo.conversation.unreadCount ?? 0,
                  //     ),
                  //   ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class MuteUnreadMessage extends StatelessWidget {
  const MuteUnreadMessage(
      {Key? key, required this.count, this.width = 18, this.height = 18})
      : super(key: key);

  final int count;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final String sCount = count > 99 ? '99+' : count.toString();
    double _w = width + (sCount.length - 1) * 4;
    return count > 0
        ? Container(
            width: _w,
            height: height,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: Color(0xffd5d8dc),
                borderRadius: BorderRadius.all(Radius.circular(9))),
            child: Text(
              sCount,
              style: const TextStyle(fontSize: 12, color: Colors.white),
            ),
          )
        : Container();
  }
}

List<InlineSpan> _buildTextSpans(
  BuildContext context,
  String text,
  int startIndex, {
  int? end,
  dynamic remoteExtension,
}) {
  return ChatMessageHelper.buildTextSpansWithPhoneAndUrlDetection(
    context,
    false,
    text,
    startIndex,
    end: end,
    remoteExtension: remoteExtension,
    isConversationSpan: true,
  );
}
