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

  Future<List<ChatRedPacketReceiver>> _loadReceivers(
    ChatRedPacketState? state,
  ) async {
    if (state == null) {
      return const <ChatRedPacketReceiver>[];
    }
    // ignore: avoid_print
    print(
      'ddd== redPacketDetail receiversRemoteRef=${state.receiversRemoteRef} '
      'inlineCount=${state.receivers.length}',
    );
    final receivers = await state.resolveReceivers();
    final sorted = List<ChatRedPacketReceiver>.from(receivers);
    sorted.sort((a, b) => b.ts.compareTo(a.ts));
    // ignore: avoid_print
    print('ddd== redPacketDetail resolvedCount=${sorted.length}');
    return sorted;
  }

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
    required ChatRedPacketReceiver? selfReceive,
    required bool isSender,
    String? claimedAmount,
  }) {
    if (isSender) {
      if (selfReceive != null && selfReceive.bonus.isNotEmpty) {
        return selfReceive.bonus;
      }
      if (!money.isSingleRecipientRedPacket &&
          claimedAmount != null &&
          claimedAmount.trim().isNotEmpty) {
        return claimedAmount.trim();
      }
      return null;
    }
    if (selfReceive != null && selfReceive.bonus.isNotEmpty) {
      return selfReceive.bonus;
    }
    if (claimedAmount != null && claimedAmount.trim().isNotEmpty) {
      return claimedAmount.trim();
    }
    return null;
  }

  bool _isFullyClaimed({
    required int claimedCount,
    required int totalCount,
    required int remainNum,
  }) {
    return remainNum <= 0 || claimedCount >= totalCount;
  }

  bool _isGroupLuckOrNormal(ChatRedPacketState? state) {
    final subType = state?.resolvedSubType;
    return subType == MoneyApiService.redPacketTypeGroupLucky ||
        subType == MoneyApiService.redPacketTypeGroupNormal;
  }

  int? _grabDurationSeconds({
    required List<ChatRedPacketReceiver> receivers,
    required int sendTs,
  }) {
    if (receivers.isEmpty) {
      return null;
    }
    final normalizedSend = ChatMoneyMessage.normalizeEpochMs(sendTs);
    if (normalizedSend <= 0) {
      return null;
    }
    var lastTs = 0;
    for (final receiver in receivers) {
      final ts = ChatMoneyMessage.normalizeEpochMs(receiver.ts);
      if (ts > lastTs) {
        lastTs = ts;
      }
    }
    if (lastTs <= normalizedSend) {
      return null;
    }
    return ((lastTs - normalizedSend) / 1000).ceil();
  }

  String _grabDurationLabel(int seconds) {
    if (seconds < 3600) {
      final minutes = seconds ~/ 60;
      final remainSeconds = seconds % 60;
      return S
          .of()
          .moneyGrabDurationMinutesSeconds(minutes, remainSeconds);
    }
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    return S.of().moneyGrabDurationHoursMinutes(hours, minutes);
  }

  String _summaryText({
    required int claimedCount,
    required int totalCount,
    required int remainNum,
    required String totalAmount,
    required String claimedAmountText,
    required bool isExpired,
    required bool isSender,
    required bool isFullyClaimed,
    required bool isGroupLuckOrNormal,
    required List<ChatRedPacketReceiver> receivers,
    required int sendTs,
  }) {
    if (isFullyClaimed) {
      if (isGroupLuckOrNormal) {
        final seconds = _grabDurationSeconds(
          receivers: receivers,
          sendTs: sendTs,
        );
        if (seconds != null && seconds > 0) {
          final duration = _grabDurationLabel(seconds);
          if (isSender) {
            return S.of().moneyClaimFinishedWithDuration(
                  totalCount,
                  totalAmount,
                  duration,
                );
          }
          return S.of().moneyClaimFinishedWithDurationCountOnly(
                totalCount,
                duration,
              );
        }
      }
      if (isSender) {
        return S.of().moneyClaimFinished(totalCount, totalAmount);
      }
      return S.of().moneyClaimFinishedCountOnly(totalCount);
    }
    if (isExpired) {
      if (isSender) {
        return S.of().moneyRedPacketExpiredSummary(
              claimedCount,
              totalCount,
              claimedAmountText,
              totalAmount,
            );
      }
      return S.of().moneyRedPacketExpiredSummaryCountOnly(
            claimedCount,
            totalCount,
          );
    }
    if (isSender) {
      return S.of().moneyClaimProgress(
            claimedCount,
            totalCount,
            claimedAmountText,
            totalAmount,
          );
    }
    return S.of().moneyClaimProgressCountOnly(claimedCount, totalCount);
  }

  String? _refundHintText({
    required bool isFullyClaimed,
    required bool isExpired,
  }) {
    if (isFullyClaimed) {
      return null;
    }
    if (isExpired) {
      return S.of().moneyRedPacketExpiredRefundHint;
    }
    return S.of().moneyRedPacketRefundHint;
  }

  Widget _buildRefundHintFooter(String? text, double bottom) {
    if (text == null) {
      return SizedBox(height: bottom + 12);
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottom + 12),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 13,
          color: WeChatMoneyTheme.textHint,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = money.effectiveRedPacketState;
    return FutureBuilder<List<ChatRedPacketReceiver>>(
      future: _loadReceivers(state),
      builder: (context, receiversSnapshot) {
        final receivers = receiversSnapshot.data ?? const <ChatRedPacketReceiver>[];
        return _buildPage(context, state, receivers);
      },
    );
  }

  Widget _buildPage(
    BuildContext context,
    ChatRedPacketState? state,
    List<ChatRedPacketReceiver> receivers,
  ) {
    final accountId = IMKitClient.account() ?? '';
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
    final isGroupRedPacket = state?.teamId?.isNotEmpty ?? false;
    final isExpired = money.isRedPacketExpired;
    final isFullyClaimed = _isFullyClaimed(
      claimedCount: claimedCount,
      totalCount: totalCount,
      remainNum: remainNum,
    );
    final isGroupLuckOrNormal = _isGroupLuckOrNormal(state);
    final claimedAmountText = claimedTotal.toStringAsFixed(2);
    final displayAmount = _resolveDisplayAmount(
      selfReceive: selfReceive,
      isSender: isSender,
      claimedAmount: claimedAmount,
    );
    final showAmountSection =
        displayAmount != null && displayAmount.isNotEmpty;
    final showBalanceLink =
        showAmountSection && displayAmount.isNotEmpty;
    final showClaimList =
        isGroupRedPacket || !money.isSingleRecipientRedPacket || isSender;
    final refundHintText = _refundHintText(
      isFullyClaimed: isFullyClaimed,
      isExpired: isExpired,
    );
    final bestLuck = (isFullyClaimed || isExpired)
        ? _bestLuck(receivers)
        : null;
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
                  claimedAmountText: claimedAmountText,
                  isExpired: isExpired,
                  isSender: isSender,
                  isFullyClaimed: isFullyClaimed,
                  isGroupLuckOrNormal: isGroupLuckOrNormal,
                  receivers: receivers,
                  sendTs: money.createdAt,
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
            _buildRefundHintFooter(refundHintText, bottom),
          ] else ...[
            const Spacer(),
            _buildRefundHintFooter(refundHintText, bottom),
          ],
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
