import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/input/actions.dart';
import 'package:nim_core_v2/nim_core.dart';

typedef MoneyMessageAction = Future<void> Function(
  BuildContext context,
  String conversationId,
  NIMConversationType conversationType, {
  NIMMessageSender? messageSender,
});

/// 聊天页红包/转账入口（移动端更多面板、桌面端工具栏共用）
class MoneyChatActions {
  MoneyChatActions._();

  static List<ActionItem> buildMoreActions({
    required BuildContext context,
    required MoneyMessageAction onSendRedPacket,
    required MoneyMessageAction onSendTransfer,
    String? redPacketTitle,
    String? transferTitle,
    bool desktopToolbar = false,
  }) {
    final l10n = S.of(context);
    final iconSize = desktopToolbar ? 18.0 : 26.0;
    final iconColor = desktopToolbar
        ? const Color(0xFF232832)
        : Theme.of(context).primaryColor;
    return <ActionItem>[
      ActionItem(
        type: 'redpacket_send',
        icon: CommonSvgPicture.asset(
          'assets/ic_red_packet.svg',
          width: iconSize,
          height: iconSize,
          color: iconColor,
        ),
        title: redPacketTitle ?? l10n.moneyActionSendRedPacket,
        onTap: onSendRedPacket,
      ),
      ActionItem(
        type: 'transfer_send',
        icon: CommonSvgPicture.asset(
          'assets/ic_transfer.svg',
          width: iconSize,
          height: iconSize,
          color: iconColor,
        ),
        title: transferTitle ?? l10n.moneyActionTransfer,
        onTap: onSendTransfer,
      ),
    ];
  }
}
