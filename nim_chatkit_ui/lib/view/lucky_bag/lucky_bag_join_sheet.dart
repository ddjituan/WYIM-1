import 'package:common/lucky_bag_models.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_button_styles.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_countdown_text.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_dialog_layout.dart';

Future<void> showLuckyBagJoinSheet(
  BuildContext context, {
  required LuckyBagInfo info,
  required VoidCallback onJoin,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => LuckyBagDialogLayout.bottomSheetWrapper(
      ctx,
      LuckyBagJoinSheet(
        info: info,
        onJoin: onJoin,
      ),
    ),
  );
}

class LuckyBagJoinSheet extends StatelessWidget {
  const LuckyBagJoinSheet({
    super.key,
    required this.info,
    required this.onJoin,
  });

  final LuckyBagInfo info;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context) as ChatKitClientLocalizations;
    final prizeName =
        info.prizeName.isEmpty ? l10n.luckyBagAction : info.prizeName;
    final joinCode = info.joinCode.trim();

    return Container(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFF0F5),
            Color(0xFFFFFFFF),
          ],
          stops: [0.0, 0.35],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDDDDD),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.luckyBagAction,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF222222),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.luckyBagAttendCount(info.joinNum),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF999999),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    LuckyBagCountdownText(
                      drawTs: info.drawTs,
                      sheetTimerStyle: true,
                    ),
                    Container(
                      width: 1,
                      height: 48,
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      color: const Color(0xFFEEEEEE),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  prizeName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF333333),
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: Color(0xFFCCCCCC),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.luckyBagWinnerCountLabel(info.winnerCount),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF999999),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.luckyBagJoinCode,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF222222),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      joinCode.isEmpty ? l10n.luckyBagJoinCodeHint : joinCode,
                      style: TextStyle(
                        fontSize: 14,
                        color: joinCode.isEmpty
                            ? const Color(0xFFBBBBBB)
                            : const Color(0xFF666666),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: onJoin,
                  style: LuckyBagButtonStyles.elevated(),
                  child: Text(
                    l10n.luckyBagGoJoin,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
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
