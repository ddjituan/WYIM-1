import 'package:common/lucky_bag_models.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_button_styles.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_countdown_text.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_dialog_layout.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_member_utils.dart';
import 'package:nim_core_v2/nim_core.dart';

Future<void> showLuckyBagJoinSheet(
  BuildContext context, {
  required LuckyBagInfo info,
  required String teamId,
  NIMTeamType teamType = NIMTeamType.typeNormal,
  required Future<void> Function() onJoin,
}) {
  return LuckyBagDialogLayout.showScopedBottomSheet<void>(
    context: context,
    builder: (ctx) => LuckyBagJoinSheet(
      info: info,
      teamId: teamId,
      teamType: teamType,
      onJoin: onJoin,
    ),
  );
}

class LuckyBagJoinSheet extends StatefulWidget {
  const LuckyBagJoinSheet({
    super.key,
    required this.info,
    required this.teamId,
    this.teamType = NIMTeamType.typeNormal,
    required this.onJoin,
  });

  final LuckyBagInfo info;
  final String teamId;
  final NIMTeamType teamType;
  final Future<void> Function() onJoin;

  @override
  State<LuckyBagJoinSheet> createState() => _LuckyBagJoinSheetState();
}

class _LuckyBagJoinSheetState extends State<LuckyBagJoinSheet> {
  bool? _conditionMet;
  bool _joining = false;

  bool get _hasLimit => widget.info.limitLevels.isNotEmpty;

  bool get _canJoin => _conditionMet == true && !_joining;

  @override
  void initState() {
    super.initState();
    if (!_hasLimit) {
      _conditionMet = true;
    } else {
      _loadConditionStatus();
    }
  }

  Future<void> _loadConditionStatus() async {
    final met = await LuckyBagMemberUtils.resolveConditionMet(
      teamId: widget.teamId,
      limitLevels: widget.info.limitLevels,
      teamType: widget.teamType,
    );
    if (!mounted) {
      return;
    }
    setState(() => _conditionMet = met);
  }

  Future<void> _handleJoin() async {
    if (!_canJoin) {
      return;
    }
    setState(() => _joining = true);
    try {
      await widget.onJoin();
    } finally {
      if (mounted) {
        setState(() => _joining = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context) as ChatKitClientLocalizations;
    final info = widget.info;
    final prizeName =
        info.prizeName.isEmpty ? l10n.luckyBagAction : info.prizeName;
    final joinCode = info.joinCode.trim();
    final conditionText = LuckyBagMemberUtils.formatLimitLevelsDisplay(
      info.limitLevels,
      noneLabel: l10n.luckyBagConditionUnlimited,
    );
    final joinCodeText = joinCode.isEmpty
        ? l10n.luckyBagJoinCodeHint
        : l10n.luckyBagSendMessageJoinCode(joinCode);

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
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            prizeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF333333),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.luckyBagBagCountLabel(info.winnerCount),
                            textAlign: TextAlign.right,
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
                    LuckyBagNumberLabel(bagId: info.id),
                    const SizedBox(height: 10),
                    Text(
                      l10n.luckyBagJoinCondition,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF222222),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _RequirementRow(
                      leftText: conditionText,
                      met: _hasLimit ? _conditionMet : true,
                      showStatus: true,
                      l10n: l10n,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.luckyBagJoinCode,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF222222),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _RequirementRow(
                      leftText: joinCodeText,
                      met: false,
                      showStatus: true,
                      l10n: l10n,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _canJoin ? _handleJoin : null,
                  style: LuckyBagButtonStyles.elevated(enabled: _canJoin),
                  child: _joining
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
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

class _RequirementRow extends StatelessWidget {
  const _RequirementRow({
    required this.leftText,
    required this.met,
    required this.showStatus,
    required this.l10n,
  });

  final String leftText;
  final bool? met;
  final bool showStatus;
  final ChatKitClientLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final resolvedMet = met == true;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            leftText,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF666666),
            ),
          ),
        ),
        if (showStatus) ...[
          const SizedBox(width: 12),
          if (met == null)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Text(
              resolvedMet
                  ? l10n.luckyBagConditionMet
                  : l10n.luckyBagConditionNotMet,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: resolvedMet
                    ? const Color(0xFF07C160)
                    : const Color(0xFFFA5151),
              ),
            ),
        ],
      ],
    );
  }
}
