import 'dart:async';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/money/money_pay_popup.dart';
import 'package:nim_chatkit_ui/view/money/money_team_member_picker.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';
import 'package:nim_core_v2/nim_core.dart';

enum GroupRedPacketMode {
  luck,
  normal,
  exclusive,
}

class RedPacketSendDraft {
  const RedPacketSendDraft({
    required this.totalAmount,
    required this.greeting,
    required this.mode,
    required this.packetCount,
    this.singleAmount,
    this.exclusiveReceiverId,
  });

  final double totalAmount;
  final String greeting;
  final GroupRedPacketMode mode;
  final int packetCount;
  final double? singleAmount;
  final String? exclusiveReceiverId;

  String get totalAmountText => totalAmount.toStringAsFixed(2);

  String? get singleAmountText => singleAmount?.toStringAsFixed(2);
}

class RedPacketSendPage extends StatefulWidget {
  const RedPacketSendPage({
    super.key,
    required this.conversationId,
    required this.conversationType,
    this.onConfirmPay,
  });

  final String conversationId;
  final NIMConversationType conversationType;

  /// 自定义支付回调；为空时内部调用 [MoneyApiService.sendRedPacket]
  final Future<int> Function(RedPacketSendDraft draft)? onConfirmPay;

  @override
  State<RedPacketSendPage> createState() => _RedPacketSendPageState();
}

class _RedPacketSendPageState extends State<RedPacketSendPage> {
  static const double _maxSingleAmount = 200;
  static const int _maxPacketCount = 200;
  static const Color _errorBannerBg = Color(0xFFFEE9D1);
  static const Color _errorBannerText = Color(0xFFE6613F);
  static const Color _errorFieldText = Color(0xFFFA5151);

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _greetingController = TextEditingController();
  final TextEditingController _countController =
      TextEditingController(text: '1');
  final FocusNode _amountFocus = FocusNode();
  final FocusNode _greetingFocus = FocusNode();
  final FocusNode _countFocus = FocusNode();

  GroupRedPacketMode _mode = GroupRedPacketMode.luck;
  String? _exclusiveReceiverId;
  String? _exclusiveReceiverName;
  String? _exclusiveReceiverAvatar;
  int? _groupMemberCount;
  bool _paying = false;

  bool get _isGroup => widget.conversationType != NIMConversationType.p2p;

  @override
  void initState() {
    super.initState();
    // 祝福语默认作为 hint 展示，提交时再回填默认文案
    _amountController.addListener(_safeRefresh);
    _countController.addListener(_safeRefresh);
    if (_isGroup) {
      _countController.text = '';
      unawaited(_loadGroupMemberCount());
    }
  }

  Future<void> _loadGroupMemberCount() async {
    try {
      final team = await TeamRepo.getTeamInfo(
        widget.conversationId,
        NIMTeamType.typeNormal,
      );
      if (!mounted) {
        return;
      }
      setState(() => _groupMemberCount = team?.memberCount);
    } catch (_) {}
  }

  @override
  void dispose() {
    _amountController.removeListener(_safeRefresh);
    _countController.removeListener(_safeRefresh);
    _amountController.dispose();
    _greetingController.dispose();
    _countController.dispose();
    _amountFocus.dispose();
    _greetingFocus.dispose();
    _countFocus.dispose();
    super.dispose();
  }

  void _safeRefresh() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _pickExclusiveReceiver() async {
    final picked = await MoneyTeamMemberPicker.pickSingle(
      context: context,
      teamId: widget.conversationId,
    );
    if (picked == null) {
      return;
    }
    final avatar = await picked.accountId.getAvatar();
    if (!mounted) {
      return;
    }
    setState(() {
      _exclusiveReceiverId = picked.accountId;
      _exclusiveReceiverName = picked.displayName;
      _exclusiveReceiverAvatar = avatar;
    });
  }

  double get _amountValue =>
      double.tryParse(_amountController.text.trim()) ?? 0;

  int get _packetCount {
    final count = int.tryParse(_countController.text.trim()) ?? 0;
    return count < 0 ? 0 : count;
  }

  bool get _hasAmountInput => _amountController.text.trim().isNotEmpty;

  double get _maxAllowedAmount {
    if (!_isGroup || _mode == GroupRedPacketMode.exclusive) {
      return _maxSingleAmount;
    }
    if (_mode == GroupRedPacketMode.normal) {
      return _maxSingleAmount;
    }
    final count = _packetCount > 0 ? _packetCount : 1;
    return count * _maxSingleAmount;
  }

  bool get _amountExceedsLimit =>
      _hasAmountInput && _amountValue > _maxAllowedAmount;

  bool get _showGroupCountField =>
      _isGroup && _mode != GroupRedPacketMode.exclusive;

  bool get _countExceedsGroupLimit {
    if (!_showGroupCountField || _packetCount <= 0) {
      return false;
    }
    final memberCount = _groupMemberCount;
    if (memberCount == null || memberCount <= 0) {
      return false;
    }
    return _packetCount > memberCount;
  }

  bool get _countExceedsMaxLimit =>
      _showGroupCountField &&
      _packetCount > 0 &&
      _packetCount > _maxPacketCount;

  bool get _hasValidationError =>
      _amountExceedsLimit || _countExceedsGroupLimit || _countExceedsMaxLimit;

  String? get _validationBannerMessage {
    if (_amountExceedsLimit) {
      if (_isGroup && _mode == GroupRedPacketMode.luck) {
        return S.of().moneyRedPacketTotalAmountMax(_maxAllowedAmount.toInt());
      }
      return S.of().moneyRedPacketSingleAmountMax;
    }
    if (_countExceedsGroupLimit) {
      return S.of().moneyRedPacketCountExceedsGroup;
    }
    if (_countExceedsMaxLimit) {
      return S.of().moneyRedPacketCountExceedsMax;
    }
    return null;
  }

  bool get _canSubmit {
    if (_paying || _hasValidationError) {
      return false;
    }
    if (_displayTotalAmount <= 0) {
      return false;
    }
    if (_isGroup && _mode != GroupRedPacketMode.exclusive && _packetCount <= 0) {
      return false;
    }
    if (_isGroup &&
        _mode == GroupRedPacketMode.exclusive &&
        (_exclusiveReceiverId == null || _exclusiveReceiverId!.isEmpty)) {
      return false;
    }
    return true;
  }

  double get _displayTotalAmount {
    if (!_isGroup) {
      return _amountValue;
    }
    if (_mode == GroupRedPacketMode.normal) {
      return _amountValue * _packetCount;
    }
    return _amountValue;
  }

  String get _modeLabel => switch (_mode) {
        GroupRedPacketMode.luck => S.of().moneyModeLuck,
        GroupRedPacketMode.normal => S.of().moneyModeNormal,
        GroupRedPacketMode.exclusive => S.of().moneyModeExclusive,
      };

  Future<void> _pickMode() async {
    final selected = await showModalBottomSheet<GroupRedPacketMode>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _modeOption(ctx, S.of().moneyModeLuck, GroupRedPacketMode.luck),
              const Divider(height: 1),
              _modeOption(
                  ctx, S.of().moneyModeNormal, GroupRedPacketMode.normal),
              const Divider(height: 1),
              _modeOption(
                  ctx, S.of().moneyModeExclusive, GroupRedPacketMode.exclusive),
              Container(height: 8, color: WeChatMoneyTheme.pageBg),
              ListTile(
                title: Text(
                  S.of().messageCancel,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17),
                ),
                onTap: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        );
      },
    );
    if (selected != null) {
      setState(() => _mode = selected);
    }
  }

  Widget _modeOption(
    BuildContext ctx,
    String label,
    GroupRedPacketMode mode,
  ) {
    final selected = _mode == mode;
    return ListTile(
      title: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 17,
          color: selected
              ? WeChatMoneyTheme.redPacketDeep
              : WeChatMoneyTheme.textPrimary,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      onTap: () => Navigator.of(ctx).pop(mode),
    );
  }

  RedPacketSendDraft? _buildDraft() {
    final amount = _displayTotalAmount;
    if (amount <= 0) {
      return null;
    }
    if (_isGroup &&
        _mode != GroupRedPacketMode.exclusive &&
        _packetCount <= 0) {
      return null;
    }
    if (_isGroup &&
        _mode == GroupRedPacketMode.exclusive &&
        (_exclusiveReceiverId == null || _exclusiveReceiverId!.isEmpty)) {
      return null;
    }

    final greeting = _greetingController.text.trim().isEmpty
        ? S.of().moneyGreetingDefault
        : _greetingController.text.trim();

    return RedPacketSendDraft(
      totalAmount: amount,
      greeting: greeting,
      mode: _isGroup ? _mode : GroupRedPacketMode.normal,
      packetCount: !_isGroup
          ? 1
          : (_mode == GroupRedPacketMode.exclusive ? 1 : _packetCount),
      singleAmount:
          _isGroup && _mode == GroupRedPacketMode.normal ? _amountValue : null,
      exclusiveReceiverId:
          _mode == GroupRedPacketMode.exclusive ? _exclusiveReceiverId : null,
    );
  }

  Map<String, dynamic> _buildApiParams(RedPacketSendDraft draft) {
    final isGroup = _isGroup;
    final packetCount = isGroup
        ? (draft.mode == GroupRedPacketMode.exclusive ? 1 : draft.packetCount)
        : 1;

    final params = <String, dynamic>{};
    if (!isGroup) {
      params['type'] = MoneyApiService.redPacketTypePersonal;
      params['to_username'] = widget.conversationId;
      params['amount'] = draft.totalAmountText;
    } else {
      switch (draft.mode) {
        case GroupRedPacketMode.luck:
          params['type'] = MoneyApiService.redPacketTypeGroupLucky;
          params['team_id'] = widget.conversationId;
          params['amount'] = draft.totalAmountText;
          params['num'] = packetCount;
          break;
        case GroupRedPacketMode.normal:
          params['type'] = MoneyApiService.redPacketTypeGroupNormal;
          params['team_id'] = widget.conversationId;
          params['single_amount'] =
              draft.singleAmountText ?? draft.totalAmountText;
          params['num'] = packetCount;
          break;
        case GroupRedPacketMode.exclusive:
          params['type'] = MoneyApiService.redPacketTypeGroupExclusive;
          params['team_id'] = widget.conversationId;
          params['to_username'] = draft.exclusiveReceiverId;
          params['amount'] = draft.totalAmountText;
          break;
      }
    }
    if (draft.greeting.isNotEmpty) {
      params['remark'] = draft.greeting;
    }
    return params;
  }

  Future<void> _showPaySheet() async {
    if (_hasValidationError) {
      return;
    }
    final draft = _buildDraft();
    if (draft == null) {
      final amount = _displayTotalAmount;
      if (amount <= 0) {
        ChatToast.toast(S.of().moneyEnterAmount);
        return;
      }
      if (_isGroup &&
          _mode != GroupRedPacketMode.exclusive &&
          _packetCount <= 0) {
        ChatToast.toast(S.of().moneyEnterCount);
        return;
      }
      if (_isGroup && _mode == GroupRedPacketMode.exclusive) {
        ChatToast.toast(S.of().moneySelectExclusive);
      }
      return;
    }

    FocusScope.of(context).unfocus();
    final amount = draft.totalAmount;
    final greeting = draft.greeting;

    await MoneyPayPopup.show<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close, size: 22),
                    color: WeChatMoneyTheme.textSecondary,
                  ),
                ),
                Text(
                  S.of().moneySendRedPacketTitle,
                  style: const TextStyle(
                    fontSize: 16,
                    color: WeChatMoneyTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '¥ ${amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w600,
                    color: WeChatMoneyTheme.textPrimary,
                    height: 1.0,
                  ),
                ),
                if (greeting.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    greeting,
                    style: const TextStyle(
                      fontSize: 14,
                      color: WeChatMoneyTheme.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                const MoneyPayMethodSection(),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _paying
                        ? null
                        : () async {
                            Navigator.of(sheetContext).pop();
                            await _pay(draft);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: WeChatMoneyTheme.transferGreen,
                      disabledBackgroundColor:
                          WeChatMoneyTheme.transferGreen.withValues(alpha: 0.5),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: Text(
                      S.of().moneyPay,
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
        );
      },
    );
  }

  Future<void> _pay(RedPacketSendDraft draft) async {
    if (_paying) {
      return;
    }
    setState(() => _paying = true);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 14),
                Text(S.of().moneyPaying),
              ],
            ),
          ),
        ),
      ),
    );

    int code;
    try {
      if (widget.onConfirmPay != null) {
        code = await widget.onConfirmPay!(draft);
      } else {
        code = await MoneyApiService.sendRedPacket(_buildApiParams(draft));
      }
    } catch (_) {
      code = -1;
    }

    if (!mounted) {
      return;
    }
    Navigator.of(context, rootNavigator: true).pop();
    setState(() => _paying = false);

    if (code != MoneyApiService.success) {
      ChatToast.toast(
        MoneyApiService.sendRedPacketMessageForCode(code),
      );
      return;
    }

    ChatToast.toast(S.of().moneyPaymentSuccess);
    Navigator.of(context).pop();
  }

  void _submit() {
    unawaited(_showPaySheet());
  }

  static const Color _pageBg = Color(0xFFF2F2F2);
  static const Color _modeColor = Color(0xFFE6A23C);
  static const Color _buttonColor = Color(0xFFFA5151);

  Widget _card({required Widget child}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      child: child,
    );
  }

  Widget _formRow({
    required Widget child,
    VoidCallback? onTap,
    FocusNode? inputFocus,
  }) {
    final content = SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: child,
      ),
    );
    if (onTap != null) {
      return InkWell(onTap: onTap, child: content);
    }
    if (inputFocus != null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => inputFocus.requestFocus(),
        child: content,
      );
    }
    return content;
  }

  Widget _countIcon() {
    return Image.asset(
      'images/redpacket/icon_small_redpacket.webp',
      package: kPackage,
      width: 22,
      height: 22,
      errorBuilder: (_, __, ___) => Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: _buttonColor,
          borderRadius: BorderRadius.circular(4),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.redeem, size: 14, color: Color(0xFFF8E2B3)),
      ),
    );
  }

  Widget _luckIcon() {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: _modeColor,
        borderRadius: BorderRadius.circular(4),
      ),
      alignment: Alignment.center,
      child: const Text(
        '拼',
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          height: 1,
        ),
      ),
    );
  }

  Widget _validationBanner() {
    final message = _validationBannerMessage;
    if (message == null) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      color: _errorBannerBg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      alignment: Alignment.center,
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 14,
          color: _errorBannerText,
          height: 1.3,
        ),
      ),
    );
  }

  Widget _amountField({Color? textColor}) {
    return Expanded(
      child: TextField(
        controller: _amountController,
        focusNode: _amountFocus,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.right,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
        ],
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          hintText: '¥0.00',
          hintStyle: TextStyle(
            color: textColor ?? WeChatMoneyTheme.textHint,
            fontSize: 16,
          ),
        ),
        style: TextStyle(
          fontSize: 16,
          color: textColor ?? WeChatMoneyTheme.textPrimary,
        ),
      ),
    );
  }

  Widget _greetingCard() {
    return _card(
      child: _formRow(
        inputFocus: _greetingFocus,
        child: TextField(
          controller: _greetingController,
          focusNode: _greetingFocus,
          maxLength: 24,
          buildCounter: (
            _, {
            required currentLength,
            required isFocused,
            required maxLength,
          }) =>
              null,
          decoration: InputDecoration(
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
            hintText: S.of().moneyGreetingDefault,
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
    );
  }

  List<Widget> _buildGroupFields() {
    if (_mode == GroupRedPacketMode.exclusive) {
      return [
        _card(
          child: _formRow(
            onTap: _pickExclusiveReceiver,
            child: Row(
              children: [
                Text(
                  S.of().moneyExclusiveTo,
                  style: const TextStyle(
                    fontSize: 16,
                    color: WeChatMoneyTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (_exclusiveReceiverId?.isNotEmpty == true) ...[
                        CustomAvatar(
                          width: 28,
                          height: 28,
                          avatar: _exclusiveReceiverAvatar,
                          name: _exclusiveReceiverName ?? _exclusiveReceiverId,
                          bgCode: CustomAvatarColor.avatarColor(
                            content: _exclusiveReceiverId!,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _exclusiveReceiverName ?? _exclusiveReceiverId!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              color: WeChatMoneyTheme.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                      ],
                      const Icon(
                        Icons.chevron_right,
                        size: 22,
                        color: WeChatMoneyTheme.textHint,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _card(
          child: _formRow(
            inputFocus: _amountFocus,
            child: Row(
              children: [
                Text(
                  S.of().moneyAmount,
                  style: TextStyle(
                    fontSize: 16,
                    color: _amountExceedsLimit
                        ? _errorFieldText
                        : WeChatMoneyTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                _amountField(
                  textColor:
                      _amountExceedsLimit ? _errorFieldText : null,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _greetingCard(),
      ];
    }

    final amountLabel = _mode == GroupRedPacketMode.normal
        ? S.of().moneySingleAmount
        : S.of().moneyTotalAmount;
    final countUnit = S.of().moneyCountUnit;
    final countHasError = _countExceedsGroupLimit || _countExceedsMaxLimit;
    final countFieldColor = countHasError ? _errorFieldText : WeChatMoneyTheme.textPrimary;

    return [
      _card(
        child: _formRow(
          inputFocus: _countFocus,
          child: Row(
            children: [
              _countIcon(),
              const SizedBox(width: 8),
              Text(
                S.of().moneyRedPacketCount,
                style: TextStyle(
                  fontSize: 16,
                  color: countFieldColor,
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _countController,
                  focusNode: _countFocus,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.right,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    hintText: S.of().moneyFillCount,
                    hintStyle: TextStyle(
                      color: countHasError
                          ? _errorFieldText.withValues(alpha: 0.6)
                          : WeChatMoneyTheme.textHint,
                      fontSize: 16,
                    ),
                  ),
                  style: TextStyle(
                    fontSize: 16,
                    color: countFieldColor,
                  ),
                ),
              ),
              if (countUnit.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(
                  countUnit,
                  style: TextStyle(
                    fontSize: 16,
                    color: countFieldColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      if (_groupMemberCount != null && _groupMemberCount! > 0)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 16, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              S.of().moneyGroupMemberCount(_groupMemberCount!),
              style: const TextStyle(
                fontSize: 13,
                color: WeChatMoneyTheme.textSecondary,
              ),
            ),
          ),
        )
      else
        const SizedBox(height: 12),
      const SizedBox(height: 4),
      _card(
        child: _formRow(
          inputFocus: _amountFocus,
          child: Row(
            children: [
              if (_mode == GroupRedPacketMode.luck) ...[
                _luckIcon(),
                const SizedBox(width: 8),
              ],
              Text(
                amountLabel,
                style: TextStyle(
                  fontSize: 16,
                  color: _amountExceedsLimit
                      ? _errorFieldText
                      : WeChatMoneyTheme.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              _amountField(
                textColor:
                    _amountExceedsLimit ? _errorFieldText : null,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      _greetingCard(),
    ];
  }

  List<Widget> _buildP2pFields() {
    return [
      _card(
        child: _formRow(
          inputFocus: _amountFocus,
          child: Row(
            children: [
              Text(
                S.of().moneyAmount,
                style: TextStyle(
                  fontSize: 16,
                  color: _amountExceedsLimit
                      ? _errorFieldText
                      : WeChatMoneyTheme.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              _amountField(
                textColor: _amountExceedsLimit ? _errorFieldText : null,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      _greetingCard(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final total = _displayTotalAmount;
    final footer = _isGroup && _mode == GroupRedPacketMode.exclusive
        ? S.of().moneyRedPacketClaimVisibleHint
        : S.of().moneyRedPacketPayHint;

    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text(
          S.of().moneySendRedPacketTitle,
          style: const TextStyle(
            color: WeChatMoneyTheme.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: const IconThemeData(color: WeChatMoneyTheme.textPrimary),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 8),
            child: Icon(Icons.more_horiz, color: WeChatMoneyTheme.textPrimary),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _validationBanner(),
            if (_isGroup)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: InkWell(
                    onTap: _pickMode,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _modeLabel,
                          style: const TextStyle(
                            fontSize: 15,
                            color: _modeColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.keyboard_arrow_down,
                          size: 18,
                          color: _modeColor,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              const SizedBox(height: 12),
            ...(_isGroup ? _buildGroupFields() : _buildP2pFields()),
            const Spacer(),
            Text(
              '¥ ${total.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w600,
                color: WeChatMoneyTheme.textPrimary,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _canSubmit ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _buttonColor,
                    disabledBackgroundColor:
                        _buttonColor.withValues(alpha: 0.45),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    S.of().moneyRedPacketSubmit,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                footer,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: WeChatMoneyTheme.textHint,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
