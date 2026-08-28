import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/input/actions.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_send_page.dart';
import 'package:nim_chatkit_ui/view/money/money_team_member_picker.dart';
import 'package:nim_chatkit_ui/view/money/red_packet_send_page.dart';
import 'package:nim_chatkit_ui/view/money/transfer_send_page.dart';
import 'package:nim_core_v2/nim_core.dart';

/// 聊天页发红包/转账/福袋完整流程
class MoneyChatFlow {
  MoneyChatFlow._();

  static bool isTeamOwnerOfCurrentChat(String teamId) {
    final accountId = IMKitClient.account();
    if (accountId == null || accountId.isEmpty) {
      return false;
    }
    final team = NIMChatCache.instance.teamInfo;
    if (team != null && team.teamId == teamId) {
      if (team.ownerAccountId == accountId) {
        return true;
      }
    }
    return NIMChatCache.instance.myTeamRole() ==
        NIMTeamMemberRole.memberRoleOwner;
  }

  static bool isTeamConversation(NIMConversationType conversationType) {
    return conversationType == NIMConversationType.team ||
        conversationType == NIMConversationType.superTeam;
  }

  /// 单聊全员可见；群聊仅群主可见红包/转账/福袋入口。
  static bool canShowMoneyChatActions(
    NIMConversationType conversationType,
    String conversationId,
  ) {
    if (!isTeamConversation(conversationType)) {
      return true;
    }
    final teamId = ChatKitUtils.getConversationTargetId(conversationId);
    return isTeamOwnerOfCurrentChat(teamId);
  }

  static bool _requireTeamOwnerForMoneyAction(
    BuildContext context,
    NIMConversationType conversationType,
    String conversationId,
  ) {
    if (!isTeamConversation(conversationType)) {
      return true;
    }
    final teamId = ChatKitUtils.getConversationTargetId(conversationId);
    if (isTeamOwnerOfCurrentChat(teamId)) {
      return true;
    }
    ChatToast.toast(S.of().moneyTeamOwnerOnly);
    return false;
  }

  static Future<void> onSendRedPacket(
    BuildContext context,
    String conversationId,
    NIMConversationType conversationType, {
    NIMMessageSender? messageSender,
  }) async {
    if (!_requireTeamOwnerForMoneyAction(
      context,
      conversationType,
      conversationId,
    )) {
      return;
    }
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
    if (!_requireTeamOwnerForMoneyAction(
      context,
      conversationType,
      conversationId,
    )) {
      return;
    }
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

  static Future<void> onSendLuckyBag(
    BuildContext context,
    String conversationId,
    NIMConversationType conversationType, {
    NIMMessageSender? messageSender,
  }) async {
    if (!isTeamConversation(conversationType)) {
      return;
    }
    if (!_requireTeamOwnerForMoneyAction(
      context,
      conversationType,
      conversationId,
    )) {
      return;
    }
    final teamId = ChatKitUtils.getConversationTargetId(conversationId);
    if (teamId.isEmpty) {
      return;
    }
    await NavigationHelper.pushPage<void>(
      context,
      (_) => LuckyBagSendPage(teamId: teamId),
    );
  }
}
