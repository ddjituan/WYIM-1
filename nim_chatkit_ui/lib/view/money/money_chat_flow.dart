import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/input/actions.dart';
import 'package:nim_chatkit_ui/view/money/money_team_member_picker.dart';
import 'package:nim_chatkit_ui/view/money/red_packet_send_page.dart';
import 'package:nim_chatkit_ui/view/money/transfer_send_page.dart';
import 'package:nim_core_v2/nim_core.dart';

/// 聊天页发红包/转账完整流程（入口点击 → 填写页 → 调 API）
class MoneyChatFlow {
  MoneyChatFlow._();

  static Future<void> onSendRedPacket(
    BuildContext context,
    String conversationId,
    NIMConversationType conversationType, {
    NIMMessageSender? messageSender,
  }) async {
    final targetId = ChatKitUtils.getConversationTargetId(conversationId);
    final accountId = IMKitClient.account();
    if (targetId.isEmpty || accountId == null || accountId.isEmpty) {
      return;
    }

    await NavigationHelper.pushPage<void>(
      context,
      (_) => RedPacketSendPage(
        conversationId: targetId,
        conversationType: conversationType,
      ),
    );
  }

  static Future<void> onSendTransfer(
    BuildContext context,
    String conversationId,
    NIMConversationType conversationType, {
    NIMMessageSender? messageSender,
  }) async {
    final targetId = ChatKitUtils.getConversationTargetId(conversationId);
    final accountId = IMKitClient.account();
    if (targetId.isEmpty || accountId == null || accountId.isEmpty) {
      return;
    }

    String receiverId;
    String? receiverName;
    if (conversationType == NIMConversationType.p2p) {
      receiverId = targetId;
      receiverName = await targetId.getUserName();
    } else {
      final picked = await MoneyTeamMemberPicker.pickSingle(
        context: context,
        teamId: targetId,
      );
      if (picked == null || !context.mounted) {
        return;
      }
      receiverId = picked.accountId;
      receiverName = picked.displayName;
    }

    if (!context.mounted) {
      return;
    }

    await NavigationHelper.pushPage<void>(
      context,
      (_) => TransferSendPage(
        conversationId: targetId,
        conversationType: conversationType,
        receiverId: receiverId,
        receiverName: receiverName,
      ),
    );
  }
}
