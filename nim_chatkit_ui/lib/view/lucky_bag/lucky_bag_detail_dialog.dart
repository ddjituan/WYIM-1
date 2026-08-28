import 'package:common/lucky_bag_models.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_countdown_text.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';

Future<void> showLuckyBagDetailDialog(
  BuildContext context, {
  required LuckyBagInfo info,
  required VoidCallback onParticipate,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => LuckyBagDetailDialog(
      info: info,
      onParticipate: onParticipate,
    ),
  );
}

class LuckyBagDetailDialog extends StatelessWidget {
  const LuckyBagDetailDialog({
    super.key,
    required this.info,
    required this.onParticipate,
  });

  final LuckyBagInfo info;
  final VoidCallback onParticipate;

  static const Color _buttonColor = Color(0xFFFA5151);

  String _joinMethodText(ChatKitClientLocalizations l10n) {
    final code = info.joinCode.trim();
    if (code.isEmpty) {
      return l10n.luckyBagMethodComment;
    }
    return code;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context) as ChatKitClientLocalizations;
    final prizeName =
        info.prizeName.isEmpty ? l10n.luckyBagAction : info.prizeName;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 36),
      backgroundColor: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          image: const DecorationImage(
            image: AssetImage(
              'images/luckybag/user_bg.png',
              package: kPackage,
            ),
            fit: BoxFit.cover,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: WeChatMoneyTheme.redPacketDeep,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: LuckyBagCountdownText(
                  drawTs: info.drawTs,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _DetailRow(
                label: l10n.luckyBagPrizeLabel,
                value: prizeName,
              ),
              const SizedBox(height: 10),
              _DetailRow(
                label: l10n.luckyBagWinnerSlotsLabel,
                value: '${info.winnerCount}',
              ),
              const SizedBox(height: 10),
              _DetailRow(
                label: l10n.luckyBagJoinMethod,
                value: _joinMethodText(l10n),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: onParticipate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _buttonColor,
                    disabledBackgroundColor:
                        _buttonColor.withValues(alpha: 0.45),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    l10n.luckyBagJoinAction,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF888888),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF333333),
            ),
          ),
        ),
      ],
    );
  }
}
