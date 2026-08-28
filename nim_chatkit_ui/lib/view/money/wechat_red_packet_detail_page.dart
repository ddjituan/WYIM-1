import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';
import 'package:nim_chatkit_ui/view/money/wechat_red_packet_ui.dart';

/// 微信风格红包详情页
class WeChatRedPacketDetailPage extends StatelessWidget {
  const WeChatRedPacketDetailPage({
    super.key,
    required this.money,
    required this.senderDisplayName,
    this.claimedAmount,
  });

  final ChatMoneyMessage money;
  final String senderDisplayName;
  final String? claimedAmount;

  static const double _avatarSize = 40;

  String get _greeting {
    final title = money.title.trim();
    return title.isNotEmpty ? title : S.of().moneyGreetingDefault;
  }

  ChatRedPacketReceiver? _bestLuck(List<ChatRedPacketReceiver> receivers) {
    if (receivers.length < 2 || money.redPacketMode != 'luck') {
      return null;
    }
    ChatRedPacketReceiver? best;
    var maxBonus = 0.0;
    for (final item in receivers) {
      final bonus = double.tryParse(item.bonus) ?? 0;
      if (best == null || bonus > maxBonus) {
        best = item;
        maxBonus = bonus;
      }
    }
    return best;
  }

  String? _resolveDisplayAmount({
    required ChatRedPacketState? state,
    required ChatRedPacketReceiver? selfReceive,
    required bool isClaimed,
    required bool isSender,
    required List<ChatRedPacketReceiver> receivers,
  }) {
    if (money.isSingleRecipientRedPacket) {
      if (selfReceive != null && selfReceive.bonus.isNotEmpty) {
        return selfReceive.bonus;
      }
      if (isClaimed) {
        if (receivers.isNotEmpty) {
          return receivers.first.bonus;
        }
        return money.amount;
      }
      if (isSender && money.amount.isNotEmpty) {
        return money.amount;
      }
      return null;
    }

    if (isSender) {
      final totalAmount = state?.amount.trim() ?? '';
      if (totalAmount.isNotEmpty) {
        return totalAmount;
      }
      return money.amount.isNotEmpty ? money.amount : null;
    }

    if (selfReceive != null && selfReceive.bonus.isNotEmpty) {
      return selfReceive.bonus;
    }
    return null;
  }

  String _summaryText({
    required int claimedCount,
    required int totalCount,
    required int remainNum,
    required String totalAmount,
    required double claimedTotal,
  }) {
    if (remainNum <= 0 || claimedCount >= totalCount) {
      return S.of().moneyClaimFinished(totalCount, totalAmount);
    }
    return S.of().moneyClaimProgress(
          claimedCount,
          totalCount,
          claimedTotal.toStringAsFixed(2),
          totalAmount,
        );
  }

  @override
  Widget build(BuildContext context) {
    final accountId = IMKitClient.account() ?? '';
    final state = money.effectiveRedPacketState;
    final receivers = List<ChatRedPacketReceiver>.from(
      state?.receivers ?? const <ChatRedPacketReceiver>[],
    );
    receivers.sort((a, b) => b.ts.compareTo(a.ts));

    final totalCount = state?.num ?? 1;
    final remainNum = state?.remainNum ?? 0;
    final claimedCount = receivers.length;
    final claimedTotal = receivers.fold<double>(
      0,
      (sum, e) => sum + (double.tryParse(e.bonus) ?? 0),
    );
    final selfReceive =
        receivers.where((e) => e.username == accountId).toList().lastOrNull;
    final isSender = accountId.isNotEmpty && money.senderId == accountId;
    final isClaimed =
        receivers.isNotEmpty || remainNum <= 0 || !money.isPending;
    final displayAmount = _resolveDisplayAmount(
      state: state,
      selfReceive: selfReceive,
      isClaimed: isClaimed,
      isSender: isSender,
      receivers: receivers,
    );
    final showAmountSection = displayAmount != null && displayAmount.isNotEmpty;
    final showBalanceLink = showAmountSection &&
        !isSender &&
        selfReceive != null &&
        selfReceive.bonus.isNotEmpty;
    final showClaimList = !money.isSingleRecipientRedPacket;
    final bestLuck = _bestLuck(receivers);
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          RedPacketArcHeader(
            height: 160,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        S.of().moneyRedPacketDetailTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: FutureBuilder<UserAvatarInfo>(
              future: loadMoneyUserAvatarInfo(money.senderId),
              builder: (context, snapshot) {
                final userInfo = snapshot.data;
                final avatarName = userInfo?.avatarName?.isNotEmpty == true
                    ? userInfo!.avatarName!
                    : senderDisplayName;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomAvatar(
                      width: _avatarSize,
                      height: _avatarSize,
                      avatar: userInfo?.avatar,
                      name: avatarName,
                      bgCode: CustomAvatarColor.avatarColor(
                        content: money.senderId,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        S.of().moneyRedPacketFrom(senderDisplayName),
                        style: const TextStyle(
                          fontSize: 16,
                          color: WeChatMoneyTheme.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              _greeting,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: WeChatMoneyTheme.textSecondary,
              ),
            ),
          ),
          if (showAmountSection) ...[
            const SizedBox(height: 24),
            RichText(
              text: TextSpan(
                style: const TextStyle(color: Color(0xFFC89B5C)),
                children: [
                  TextSpan(
                    text: displayAmount,
                    style: const TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w500,
                      height: 1.0,
                    ),
                  ),
                  TextSpan(
                    text: S.of().moneyCurrencyYuan,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (showBalanceLink) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => ChatKitClient.instance.chatUIConfig.onOpenWalletTap
                    ?.call(context),
                behavior: HitTestBehavior.opaque,
                child: Text(
                  S.of().moneySavedToBalance,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF576B95),
                  ),
                ),
              ),
            ],
          ],
          if (showClaimList) ...[
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              color: const Color(0xFFF7F7F7),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Text(
                _summaryText(
                  claimedCount: claimedCount,
                  totalCount: totalCount,
                  remainNum: remainNum,
                  totalAmount: money.amount,
                  claimedTotal: claimedTotal,
                ),
                style: const TextStyle(
                  fontSize: 13,
                  color: WeChatMoneyTheme.textSecondary,
                ),
              ),
            ),
            Expanded(
              child: receivers.isEmpty
                  ? Center(
                      child: Text(
                        S.of().moneyNoClaimYet,
                        style: const TextStyle(
                          fontSize: 14,
                          color: WeChatMoneyTheme.textHint,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: receivers.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        color: WeChatMoneyTheme.divider,
                      ),
                      itemBuilder: (_, index) {
                        final receiver = receivers[index];
                        final isBest = bestLuck?.username == receiver.username;
                        return _RedPacketReceiverTile(
                          receiver: receiver,
                          teamId: state?.teamId,
                          isBest: isBest,
                        );
                      },
                    ),
            ),
          ] else
            const Spacer(),
          SizedBox(height: bottom + 12),
        ],
      ),
    );
  }
}

class _RedPacketReceiverTile extends StatelessWidget {
  const _RedPacketReceiverTile({
    required this.receiver,
    required this.teamId,
    required this.isBest,
  });

  final ChatRedPacketReceiver receiver;
  final String? teamId;
  final bool isBest;

  static const double _avatarSize = 40;

  Future<UserAvatarInfo> _loadUserInfo() async {
    final accountId = receiver.username;
    if (accountId.isEmpty) {
      return UserAvatarInfo('', avatarName: '');
    }
    if (teamId != null && teamId!.isNotEmpty) {
      final name = await getUserNickInTeam(teamId!, accountId);
      final avatar = await accountId.getAvatar();
      final avatarName = await accountId.getUserName(needAlias: false);
      return UserAvatarInfo(
        name,
        avatar: avatar,
        avatarName: avatarName,
      );
    }
    return loadMoneyUserAvatarInfo(accountId);
  }

  String _formatTime(int ts) {
    if (ts <= 0) {
      return '';
    }
    final normalized = ChatMoneyMessage.normalizeEpochMs(ts);
    final dt = DateTime.fromMillisecondsSinceEpoch(normalized);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: FutureBuilder<UserAvatarInfo>(
        future: _loadUserInfo(),
        builder: (context, snapshot) {
          final userInfo = snapshot.data;
          final displayName = userInfo != null && userInfo.name.isNotEmpty
              ? userInfo.name
              : receiver.username;
          final avatarName = userInfo?.avatarName?.isNotEmpty == true
              ? userInfo!.avatarName!
              : displayName;

          return Row(
            children: [
              CustomAvatar(
                width: _avatarSize,
                height: _avatarSize,
                avatar: userInfo?.avatar,
                name: avatarName,
                bgCode: CustomAvatarColor.avatarColor(
                  content: receiver.username,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 16,
                        color: WeChatMoneyTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatTime(receiver.ts),
                      style: const TextStyle(
                        fontSize: 12,
                        color: WeChatMoneyTheme.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    S.of().moneyAmountWithUnit(receiver.bonus),
                    style: const TextStyle(
                      fontSize: 16,
                      color: WeChatMoneyTheme.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (isBest)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        S.of().moneyBestLuck,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFFE6A23C),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
