import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/money/money_team_member_picker.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';

class _FixedWinnerEntry {
  const _FixedWinnerEntry({
    required this.accountId,
    required this.displayName,
  });

  final String accountId;
  final String displayName;
}

/// 群主发送福袋页
class LuckyBagSendPage extends StatefulWidget {
  const LuckyBagSendPage({
    super.key,
    required this.teamId,
  });

  final String teamId;

  @override
  State<LuckyBagSendPage> createState() => _LuckyBagSendPageState();
}

class _LuckyBagSendPageState extends State<LuckyBagSendPage> {
  static const Color _sendButtonColor = Color(0xFFFA5151);
  static const List<int> _levelOptions = <int>[
    MemberLevel.l0,
    MemberLevel.l1,
    MemberLevel.l2,
  ];

  final TextEditingController _prizeController = TextEditingController();
  final TextEditingController _numController = TextEditingController(text: '1');
  final TextEditingController _durationController =
      TextEditingController(text: '5');
  final TextEditingController _joinCodeController = TextEditingController();

  final Set<int> _selectedLimitLevels = <int>{};
  final List<_FixedWinnerEntry> _fixedWinners = <_FixedWinnerEntry>[];
  bool _submitting = false;

  @override
  void dispose() {
    _prizeController.dispose();
    _numController.dispose();
    _durationController.dispose();
    _joinCodeController.dispose();
    super.dispose();
  }

  int? get _numValue => int.tryParse(_numController.text.trim());

  int? get _durationValue => int.tryParse(_durationController.text.trim());

  int get _maxFixedWinnerCount {
    final num = _numValue;
    if (num == null || num < 1) {
      return 0;
    }
    return num.clamp(1, 200);
  }

  bool get _canSubmit {
    if (_submitting) {
      return false;
    }
    final prize = _prizeController.text.trim();
    final num = _numValue;
    final duration = _durationValue;
    final joinCode = _joinCodeController.text.trim();
    if (prize.isEmpty || joinCode.isEmpty) {
      return false;
    }
    if (num == null || num < 1 || num > 200) {
      return false;
    }
    if (duration == null || duration < 1 || duration > 99) {
      return false;
    }
    if (_fixedWinners.length > num) {
      return false;
    }
    return true;
  }

  String get _limitLevelDisplay {
    if (_selectedLimitLevels.isEmpty) {
      return S.of().luckyBagConditionNone;
    }
    final labels = _levelOptions
        .where(_selectedLimitLevels.contains)
        .map(MemberLevel.label)
        .toList();
    return labels.join('、');
  }

  String get _fixedWinnersDisplay {
    if (_fixedWinners.isEmpty) {
      return S.of().luckyBagFixedWinnersSelect;
    }
    return _fixedWinners.map((e) => e.displayName).join('、');
  }

  void _syncFixedWinnersWithNum() {
    final maxCount = _maxFixedWinnerCount;
    if (maxCount <= 0) {
      _fixedWinners.clear();
      return;
    }
    if (_fixedWinners.length > maxCount) {
      _fixedWinners.removeRange(maxCount, _fixedWinners.length);
    }
  }

  Future<void> _pickLimitLevels() async {
    final temp = Set<int>.from(_selectedLimitLevels);
    final selected = await showModalBottomSheet<Set<int>>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (ctx) {
        final primaryColor = Theme.of(ctx).primaryColor;
        return SafeArea(
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              Set<int> normalizeSelection(Set<int> value) {
                if (value.length >= _levelOptions.length) {
                  return <int>{};
                }
                return value;
              }

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        S.of().luckyBagJoinCondition,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF333333),
                        ),
                      ),
                    ),
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: const SizedBox(width: 24, height: 24),
                    title: Text(
                      S.of().luckyBagConditionNone,
                      style: TextStyle(
                        fontSize: 16,
                        color: temp.isEmpty
                            ? primaryColor
                            : const Color(0xFF222222),
                        fontWeight:
                            temp.isEmpty ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    onTap: () => Navigator.of(ctx).pop(<int>{}),
                  ),
                  for (final level in _levelOptions)
                    CheckboxListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16),
                      value: temp.contains(level),
                      activeColor: primaryColor,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        MemberLevel.label(level),
                        style: const TextStyle(fontSize: 16),
                      ),
                      onChanged: (checked) {
                        setSheetState(() {
                          if (checked == true) {
                            temp.add(level);
                          } else {
                            temp.remove(level);
                          }
                        });
                      },
                    ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(
                      S.of().messageSure,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () =>
                        Navigator.of(ctx).pop(normalizeSelection(temp)),
                  ),
                  ListTile(
                    title: Text(
                      S.of().messageCancel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                    onTap: () => Navigator.of(ctx).pop(),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
    if (selected == null || !mounted) {
      return;
    }
    setState(() {
      _selectedLimitLevels
        ..clear()
        ..addAll(selected);
    });
  }

  Future<void> _pickFixedWinners() async {
    final maxCount = _maxFixedWinnerCount;
    if (maxCount <= 0) {
      ChatToast.toast(S.of().luckyBagNumRangeHint);
      return;
    }
    final selected = await MoneyTeamMemberPicker.pickMultiple(
      context: context,
      teamId: widget.teamId,
      maxSelectCount: maxCount,
    );
    if (selected == null || !mounted) {
      return;
    }
    setState(() {
      _fixedWinners
        ..clear()
        ..addAll(
          selected.map(
            (e) => _FixedWinnerEntry(
              accountId: e.accountId,
              displayName: e.displayName,
            ),
          ),
        );
    });
  }

  Future<void> _submit() async {
    final prize = _prizeController.text.trim();
    final num = _numValue;
    final duration = _durationValue;
    final joinCode = _joinCodeController.text.trim();
    if (prize.isEmpty) {
      ChatToast.toast(S.of().luckyBagEnterPrizeName);
      return;
    }
    if (joinCode.isEmpty) {
      ChatToast.toast(S.of().luckyBagEnterJoinCode);
      return;
    }
    if (num == null || num < 1 || num > 200) {
      ChatToast.toast(S.of().luckyBagNumRangeHint);
      return;
    }
    if (duration == null || duration < 1 || duration > 99) {
      ChatToast.toast(S.of().luckyBagDurationRangeHint);
      return;
    }
    if (_fixedWinners.length > num) {
      ChatToast.toast(S.of().luckyBagFixedWinnersOverLimit);
      return;
    }
    if (!_canSubmit) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    final code = await LuckyBagApiService.sendLuckyBag(
      teamId: widget.teamId,
      prizeName: prize,
      num: num,
      durationMinutes: duration,
      joinCode: joinCode,
      limitLevels:
          _selectedLimitLevels.isEmpty ? null : _selectedLimitLevels.toList(),
      fixedWinners: _fixedWinners.isEmpty
          ? null
          : _fixedWinners.map((e) => e.accountId).toList(),
    );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);
    ChatToast.toast(LuckyBagApiService.sendMessageForCode(code));
    if (code == LuckyBagApiService.success) {
      Navigator.of(context).pop(true);
    }
  }

  Widget _fieldCard({
    required String label,
    required Widget child,
    String? hint,
    VoidCallback? onTap,
  }) {
    final content = Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF666666),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          child,
          if (hint != null) ...[
            const SizedBox(height: 6),
            Text(
              hint,
              style: const TextStyle(fontSize: 12, color: Color(0xFF999999)),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) {
      return content;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: content,
    );
  }

  Widget _selectorValue(String value, {Color? valueColor}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 16,
              color: valueColor ?? WeChatMoneyTheme.textPrimary,
            ),
          ),
        ),
        const Icon(
          Icons.chevron_right,
          size: 22,
          color: Color(0xFFCCCCCC),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final top = MediaQuery.viewPaddingOf(context).top;
    final l10n = S.of();
    final fixedWinnerHint = l10n.luckyBagFixedWinnersHint(_maxFixedWinnerCount);
    return Scaffold(
      backgroundColor: WeChatMoneyTheme.pageBg,
      body: Column(
        children: [
          SizedBox(height: top),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                  color: WeChatMoneyTheme.textPrimary,
                ),
                Expanded(
                  child: Text(
                    l10n.luckyBagSendTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: WeChatMoneyTheme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 12, bottom: 24),
              children: [
                _fieldCard(
                  label: l10n.luckyBagPrizeName,
                  child: TextField(
                    controller: _prizeController,
                    maxLength: 50,
                    maxLengthEnforcement: MaxLengthEnforcement.none,
                    inputFormatters: const [ComposingSafeLengthFormatter(50)],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      counterText: '',
                      hintText: l10n.luckyBagPrizeNameHint,
                      hintStyle: const TextStyle(
                        color: WeChatMoneyTheme.textHint,
                        fontSize: 16,
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      color: WeChatMoneyTheme.textPrimary,
                    ),
                  ),
                ),
                _fieldCard(
                  label: l10n.luckyBagWinnerCount,
                  hint: l10n.luckyBagNumRangeHint,
                  child: TextField(
                    controller: _numController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    onChanged: (_) {
                      _syncFixedWinnersWithNum();
                      setState(() {});
                    },
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      color: WeChatMoneyTheme.textPrimary,
                    ),
                  ),
                ),
                _fieldCard(
                  label: l10n.luckyBagJoinCondition,
                  onTap: _pickLimitLevels,
                  child: _selectorValue(_limitLevelDisplay),
                ),
                _fieldCard(
                  label: l10n.luckyBagJoinCode,
                  child: TextField(
                    controller: _joinCodeController,
                    maxLength: 50,
                    maxLengthEnforcement: MaxLengthEnforcement.none,
                    inputFormatters: const [ComposingSafeLengthFormatter(50)],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      counterText: '',
                      hintText: l10n.luckyBagJoinCodeHint,
                      hintStyle: const TextStyle(
                        color: WeChatMoneyTheme.textHint,
                        fontSize: 16,
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      color: WeChatMoneyTheme.textPrimary,
                    ),
                  ),
                ),
                _fieldCard(
                  label: l10n.luckyBagCountdownLabel,
                  hint: l10n.luckyBagDurationRangeHint,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _durationController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          style: const TextStyle(
                            fontSize: 16,
                            color: WeChatMoneyTheme.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        l10n.luckyBagMinuteUnit,
                        style: const TextStyle(
                          fontSize: 15,
                          color: WeChatMoneyTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _fieldCard(
                  label: l10n.luckyBagFixedWinners,
                  hint: fixedWinnerHint,
                  onTap: _pickFixedWinners,
                  child: _selectorValue(
                    _fixedWinnersDisplay,
                    valueColor: _fixedWinners.isEmpty
                        ? WeChatMoneyTheme.textHint
                        : WeChatMoneyTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, bottom + 20),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _canSubmit ? _submit : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _sendButtonColor,
                  disabledBackgroundColor:
                      _sendButtonColor.withValues(alpha: 0.45),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        l10n.luckyBagSendAction,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
