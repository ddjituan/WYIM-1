import 'dart:convert';

import 'package:common/common.dart';
import 'package:flutter/services.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/model/red_packet_claim_tip.dart';
import 'package:nim_core_v2/nim_core.dart';

import 'navigation_helper.dart';

class MoneyMessageActions {
  MoneyMessageActions._();

  static Future<bool> copyAnalysisDataToClipboard(ChatMessage chatMessage) async {
    if (!NavigationHelper.isDesktop) {
      return false;
    }

    final message = chatMessage.nimMessage;
    final payload = _buildAnalysisPayload(message);
    if (payload == null) {
      return false;
    }

    try {
      final json = const JsonEncoder.withIndent('  ').convert(payload);
      await Clipboard.setData(ClipboardData(text: json));
      ChatToast.show(S.of().chatMessageCopyMoneyAnalysisSuccess);
      return true;
    } catch (_) {
      ChatToast.toast(S.of().chatMessageNonsupport);
      return false;
    }
  }

  static Map<String, dynamic>? _buildAnalysisPayload(NIMMessage message) {
    final claimTip = RedPacketClaimTipData.fromMessage(message);
    if (claimTip != null) {
      return {
        'kind': 'red_packet_claim_tip',
        'message': _messageMeta(message),
        'attachmentRaw': _readAttachmentRaw(message),
        'claimTip': {
          'claimerId': claimTip.claimerId,
          'claimerName': claimTip.claimerName,
          'packetSenderId': claimTip.packetSenderId,
          'packetSenderName': claimTip.packetSenderName,
        },
      };
    }

    final money = _parseMoneyMessage(message);
    if (money == null) {
      return null;
    }

    final moneyMap = <String, dynamic>{
      'biz': money.biz,
      'event': money.event,
      'businessId': money.businessId,
      'relatedBusinessId': money.relatedBusinessId,
      'tradeNo': money.tradeNo,
      'senderId': money.senderId,
      'receiverId': money.receiverId,
      'amount': money.amount,
      'currency': money.currency,
      'title': money.title,
      'note': money.note,
      'status': money.status,
      'createdAt': money.createdAt,
      'isRedPacket': money.isRedPacket,
      'isTransfer': money.isTransfer,
      'isPending': money.isPending,
      'parsedAttachment': money.toAttachmentMap(),
      'extra': money.extra,
    };

    if (money.isRedPacket) {
      moneyMap.addAll({
        'redPacketState': money.redPacketState?.toMap(),
        'effectiveRedPacketState': money.effectiveRedPacketState?.toMap(),
        'isRedPacketExpired': money.isRedPacketExpired,
        'isRedPacketFullyClaimed': money.isRedPacketFullyClaimed,
      });
    }

    if (money.isTransfer) {
      moneyMap.addAll({
        'transferState': money.transferState,
        'transferSubType': money.transferSubType,
        'transferTeamId': money.transferTeamId,
        'transferExpiredTs': money.transferExpiredTs,
        'transferFinishedAt': money.transferFinishedAt,
        'transferReceivedAt': money.transferReceivedAt,
        'isTransferExpired': money.isTransferExpired,
        'isTransferReceived': money.isTransferReceived,
        'isTransferRejected': money.isTransferRejected,
        'isTransferRefunded': money.isTransferRefunded,
      });
    }

    return {
      'kind': money.isRedPacket ? 'red_packet' : 'transfer',
      'message': _messageMeta(message),
      'attachmentRaw': _readAttachmentRaw(message),
      'money': moneyMap,
    };
  }

  static ChatMoneyMessage? _parseMoneyMessage(NIMMessage message) {
    String? raw;
    try {
      raw = message.attachment?.raw;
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

  static Map<String, dynamic> _messageMeta(NIMMessage message) {
    return {
      'messageClientId': message.messageClientId,
      'messageServerId': message.messageServerId,
      'conversationId': message.conversationId,
      'conversationType': message.conversationType?.name,
      'senderId': message.senderId,
      'receiverId': message.receiverId,
      'createTime': message.createTime,
      'customMessageKey': message.text,
    };
  }

  static dynamic _readAttachmentRaw(NIMMessage message) {
    String? raw;
    try {
      raw = message.attachment?.raw;
    } catch (_) {
      raw = null;
    }
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(raw);
    } catch (_) {
      return raw;
    }
  }
}
