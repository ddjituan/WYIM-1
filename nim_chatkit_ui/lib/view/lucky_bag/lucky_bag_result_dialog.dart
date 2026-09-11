import 'package:common/lucky_bag_models.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_button_styles.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_dialog_layout.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';

/// 开奖结果弹窗（intro 更新时弹出），展示中奖昵称。
Future<void> showLuckyBagResultDialog(
  BuildContext context, {
  required LuckyBagResult result,
  String teamId = '',
}) {
  return LuckyBagDialogLayout.showScopedDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _LuckyBagResultDialog(
      result: result,
      teamId: teamId,
    ),
  );
}

class _LuckyBagResultDialog extends StatefulWidget {
  const _LuckyBagResultDialog({
    required this.result,
    this.teamId = '',
  });

  final LuckyBagResult result;
  final String teamId;

  @override
  State<_LuckyBagResultDialog> createState() => _LuckyBagResultDialogState();
}

class _LuckyBagResultDialogState extends State<_LuckyBagResultDialog> {
  Map<String, String> _names = const {};

  @override
  void initState() {
    super.initState();
    _loadNames();
  }

  Future<void> _loadNames() async {
    final winners = widget.result.winners;
    if (winners.isEmpty) {
      return;
    }
    final map = <String, String>{};
    for (final id in winners) {
      final name = await ChatMessageHelper.resolveMemberDisplayName(
        accountId: id,
        teamId: widget.teamId,
      );
      map[id] = name.isNotEmpty ? name : id;
    }
    if (!mounted) {
      return;
    }
    setState(() => _names = map);
  }

  @override
  Widget build(BuildContext context) {
    final winners = widget.result.winners;
    return Dialog(
      insetPadding: LuckyBagDialogLayout.dialogInsetPadding(
        context,
        mobile: const EdgeInsets.symmetric(horizontal: 36),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: LuckyBagDialogLayout.constrain(
        context,
        Container(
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
              children: [
                Image.asset(
                  'images/luckybag/lottery_big_card.png',
                  package: kPackage,
                  width: 96,
                  height: 96,
                ),
                const SizedBox(height: 8),
                Text(
                  S.of(context).luckyBagResultTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF222222),
                  ),
                ),
                const SizedBox(height: 12),
                if (winners.isEmpty)
                  Text(
                    S.of(context).luckyBagResultEmpty,
                    style:
                        const TextStyle(fontSize: 14, color: Color(0xFF888888)),
                  )
                else ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      S.of(context).luckyBagResultWinners,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF888888),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: SingleChildScrollView(
                      child: Column(
                        children: winners
                            .map(
                              (id) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.emoji_events_outlined,
                                      size: 18,
                                      color: Color(0xFFFF6B9D),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _names[id] ?? id,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: Color(0xFF333333),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: LuckyBagButtonStyles.elevated(),
                    child: Text(S.of(context).luckyBagKnow),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
