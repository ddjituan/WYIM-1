import 'dart:async';

import 'package:common/lucky_bag_joined_store.dart';
import 'package:common/lucky_bag_models.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_button_styles.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_dialog_layout.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_winners_dialog.dart';

Future<void> showLuckyBagDrawResultDialog(
  BuildContext context, {
  required String accountId,
  required bool won,
  required LuckyBagResult result,
  required String teamId,
  required int joinNum,
  String? prizeName,
}) async {
  if (accountId.isEmpty || result.id.isEmpty) {
    return;
  }
  final joined = await LuckyBagJoinedStore.instance.hasJoined(
    accountId,
    result.id,
  );
  if (!joined || !context.mounted) {
    return;
  }
  return LuckyBagDialogLayout.showScopedDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (ctx) => LuckyBagDrawResultDialog(
      hostContext: context,
      won: won,
      result: result,
      teamId: teamId,
      joinNum: joinNum,
      prizeName: prizeName,
    ),
  );
}

class LuckyBagDrawResultDialog extends StatelessWidget {
  const LuckyBagDrawResultDialog({
    super.key,
    required this.hostContext,
    required this.won,
    required this.result,
    required this.teamId,
    required this.joinNum,
    this.prizeName,
  });

  final BuildContext hostContext;
  final bool won;
  final LuckyBagResult result;
  final String teamId;
  final int joinNum;
  final String? prizeName;

  void _openWinnersList(BuildContext context) {
    Navigator.of(context).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!hostContext.mounted) {
        return;
      }
      unawaited(
        showLuckyBagWinnersDialog(
          hostContext,
          teamId: teamId,
          winnerIds: List<String>.from(result.winners),
          bagId: result.tradeNo,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context) as ChatKitClientLocalizations;
    final prizeText = prizeName?.trim().isNotEmpty == true
        ? prizeName!.trim()
        : l10n.luckyBagAction;

    return Dialog(
      insetPadding: LuckyBagDialogLayout.dialogInsetPadding(context),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: LuckyBagDialogLayout.constrain(
        context,
        Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  won ? l10n.luckyBagWinTitle : l10n.luckyBagLoseTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF222222),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  won ? prizeText : l10n.luckyBagLoseSubtitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF999999),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                LuckyBagNumberLabel(tradeNo: result.tradeNo),
                const SizedBox(height: 12),
                Image.asset(
                  won
                      ? 'images/luckybag/lucky_bag_joined.png'
                      : 'images/luckybag/lucky_bag_lose.png',
                  package: kPackage,
                  width: won ? 160 : 120,
                  height: won ? 160 : 120,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => _openWinnersList(context),
                  child: Text(
                    l10n.luckyBagViewWinnersList,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF999999),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: LuckyBagButtonStyles.elevated(),
                    child: Text(
                      won
                          ? l10n.luckyBagContactClaimPrize
                          : l10n.luckyBagKnow,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.45),
              ),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
