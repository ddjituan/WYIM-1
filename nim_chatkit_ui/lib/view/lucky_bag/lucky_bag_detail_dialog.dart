import 'package:common/lucky_bag_models.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_button_styles.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_countdown_text.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_dialog_layout.dart';

Future<void> showLuckyBagDetailDialog(
  BuildContext context, {
  required LuckyBagInfo info,
}) {
  return LuckyBagDialogLayout.showScopedDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (ctx) => LuckyBagDetailDialog(info: info),
  );
}

class LuckyBagDetailDialog extends StatelessWidget {
  const LuckyBagDetailDialog({
    super.key,
    required this.info,
  });

  final LuckyBagInfo info;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context) as ChatKitClientLocalizations;
    final prizeName =
        info.prizeName.isEmpty ? l10n.luckyBagAction : info.prizeName;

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
                  prizeName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF222222),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.luckyBagDetailStats(info.winnerCount, info.joinNum),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF999999),
                  ),
                ),
                const SizedBox(height: 16),
                LuckyBagNumberLabel(bagId: info.id),
                const SizedBox(height: 12),
                Image.asset(
                  'images/luckybag/lucky_bag_joined.png',
                  package: kPackage,
                  width: 160,
                  height: 160,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 12),
                LuckyBagCountdownText(
                  drawTs: info.drawTs,
                  detailStyle: true,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFFF6B9D),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: null,
                    style: LuckyBagButtonStyles.elevated(),
                    child: Text(
                      l10n.luckyBagJoined,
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
