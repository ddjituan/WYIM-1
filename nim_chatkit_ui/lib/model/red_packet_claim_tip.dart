import 'dart:convert';

import 'package:common/utils/display_name_helper.dart';
import 'package:nim_chatkit/model/custom_type_constant.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';
import 'package:nim_chatkit_ui/model/revoke_custom_message.dart';
import 'package:nim_core_v2/nim_core.dart';

/// 红包领取 tips（领取人 / 发包人看到不同文案）
class RedPacketClaimTipData {
  static const String _keyClaimerId = 'claimerId';
  static const String _keyClaimerName = 'claimerName';
  static const String _keyPacketSenderId = 'packetSenderId';
  static const String _keyPacketSenderName = 'packetSenderName';

  final String claimerId;
  final String? claimerName;
  final String packetSenderId;
  final String? packetSenderName;

  const RedPacketClaimTipData({
    required this.claimerId,
    required this.claimerName,
    required this.packetSenderId,
    required this.packetSenderName,
  });

  static Map<String, dynamic> buildAttachment({
    required String claimerId,
    required String? claimerName,
    required String packetSenderId,
    required String? packetSenderName,
  }) {
    final Map<String, dynamic> data = {
      _keyClaimerId: claimerId,
      _keyClaimerName: claimerName,
      _keyPacketSenderId: packetSenderId,
      _keyPacketSenderName: packetSenderName,
    };
    data.removeWhere((key, value) {
      if (value == null) {
        return true;
      }
      if (value is String) {
        return value.isEmpty;
      }
      return false;
    });
    return {
      CustomMessageKey.type: ChatUIKitCustomMessageType.redPacketClaimTip,
      CustomMessageKey.data: data,
    };
  }

  static RedPacketClaimTipData? fromMessage(NIMMessage message) {
    if (message.messageType != NIMMessageType.custom) {
      return null;
    }
    final raw = message.attachment?.raw;
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      return fromPayloadMap(
        decoded is Map ? Map<String, dynamic>.from(decoded) : const {},
      );
    } catch (_) {
      return null;
    }
  }

  static RedPacketClaimTipData? fromPayloadMap(Map<String, dynamic> payload) {
    if (payload[CustomMessageKey.type] !=
        ChatUIKitCustomMessageType.redPacketClaimTip) {
      return null;
    }
    final data = payload[CustomMessageKey.data];
    if (data is! Map) {
      return null;
    }
    final map = data.cast<String, dynamic>();
    final claimerId = map[_keyClaimerId]?.toString();
    final packetSenderId = map[_keyPacketSenderId]?.toString();
    if (claimerId == null ||
        claimerId.isEmpty ||
        packetSenderId == null ||
        packetSenderId.isEmpty) {
      return null;
    }
    return RedPacketClaimTipData(
      claimerId: claimerId,
      claimerName: map[_keyClaimerName]?.toString(),
      packetSenderId: packetSenderId,
      packetSenderName: map[_keyPacketSenderName]?.toString(),
    );
  }

  bool isVisibleTo(String? accountId) {
    if (accountId == null || accountId.isEmpty) {
      return false;
    }
    return accountId == claimerId || accountId == packetSenderId;
  }

  String buildDisplayText({
    required ChatKitClientLocalizations i18n,
    String? viewerAccountId,
    String? claimerDisplayName,
    String? packetSenderDisplayName,
  }) {
    if (!isVisibleTo(viewerAccountId)) {
      return '';
    }
    // 自己领取自己发的红包
    if (claimerId == packetSenderId) {
      return i18n.moneyTipsYouClaimedOwn;
    }
    if (viewerAccountId == claimerId) {
      final name = _displayName(
        packetSenderDisplayName ?? packetSenderName,
        packetSenderId,
      );
      return i18n.moneyTipsYouClaimed(name);
    }
    final name = _displayName(
      claimerDisplayName ?? claimerName,
      claimerId,
    );
    return i18n.moneyTipsClaimedYours(name);
  }

  /// 会话列表预览用：去掉 tips 前缀 emoji，便于外层拼灰色 `[红包]`。
  String buildConversationPreviewBody({
    required ChatKitClientLocalizations i18n,
    String? viewerAccountId,
    String? claimerDisplayName,
    String? packetSenderDisplayName,
  }) {
    final text = buildDisplayText(
      i18n: i18n,
      viewerAccountId: viewerAccountId,
      claimerDisplayName: claimerDisplayName,
      packetSenderDisplayName: packetSenderDisplayName,
    );
    if (text.isEmpty) {
      return '';
    }
    return text.replaceFirst(RegExp(r'^🧧\s*'), '');
  }

  String _displayName(String? nickname, String fallbackId) {
    return DisplayNameHelper.resolve(
      displayName: nickname,
      accountId: fallbackId,
    );
  }
}
