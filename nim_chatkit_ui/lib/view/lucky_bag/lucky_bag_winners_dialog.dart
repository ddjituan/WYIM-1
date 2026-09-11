import 'package:common/avatar.dart';
import 'package:common/widgets/member_level_name.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_dialog_layout.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_member_utils.dart';

Future<void> showLuckyBagWinnersDialog(
  BuildContext context, {
  required String teamId,
  required List<String> winnerIds,
  String bagId = '',
}) {
  return LuckyBagDialogLayout.showScopedDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (ctx) => LuckyBagWinnersDialog(
      teamId: teamId,
      winnerIds: winnerIds,
      bagId: bagId,
    ),
  );
}

class LuckyBagWinnersDialog extends StatefulWidget {
  const LuckyBagWinnersDialog({
    super.key,
    required this.teamId,
    required this.winnerIds,
    this.bagId = '',
  });

  final String teamId;
  final List<String> winnerIds;
  final String bagId;

  @override
  State<LuckyBagWinnersDialog> createState() => _LuckyBagWinnersDialogState();
}

class _LuckyBagWinnersDialogState extends State<LuckyBagWinnersDialog> {
  List<LuckyBagWinnerRow> _rows = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRows();
  }

  Future<void> _loadRows() async {
    final rows = await LuckyBagMemberUtils.loadWinnerRows(
      teamId: widget.teamId,
      winnerIds: widget.winnerIds,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context) as ChatKitClientLocalizations;
    return Dialog(
      insetPadding: LuckyBagDialogLayout.dialogInsetPadding(
        context,
        mobile: const EdgeInsets.symmetric(horizontal: 36),
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: LuckyBagDialogLayout.constrain(
        context,
        Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              image: const DecorationImage(
                image: AssetImage(
                  'images/luckybag/lucky_bag_winners_bg.png',
                  package: kPackage,
                ),
                alignment: Alignment.bottomRight,
                fit: BoxFit.contain,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.luckyBagWinnersListTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF222222),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.luckyBagWinnersCount(_rows.isEmpty
                      ? widget.winnerIds.length
                      : _rows.length),
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF999999),
                  ),
                ),
                LuckyBagNumberLabel(bagId: widget.bagId),
                const SizedBox(height: 12),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else if (_rows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      l10n.luckyBagResultEmpty,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF888888),
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _rows.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final row = _rows[index];
                        return Row(
                          children: [
                            CustomAvatar(
                              width: 36,
                              height: 36,
                              radius: 18,
                              avatar: row.avatar,
                              name: row.avatarName ?? row.displayName,
                              bgCode: row.accountId.hashCode,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: MemberLevelName(
                                name: row.displayName,
                                accountId: row.accountId,
                                level: row.memberLevel,
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: Color(0xFF666666),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              l10n.luckyBagWinnerObtained,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF999999),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _LuckyBagDialogCloseButton(onTap: () => Navigator.of(context).pop()),
        ],
      ),
      ),
    );
  }
}

class _LuckyBagDialogCloseButton extends StatelessWidget {
  const _LuckyBagDialogCloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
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
    );
  }
}
