import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/money/money_pay_popup.dart';
import 'package:nim_chatkit_ui/view/money/money_team_member_picker.dart';
import 'package:nim_chatkit_ui/view/money/transfer_success_page.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';
import 'package:nim_core_v2/nim_core.dart';

class TransferSendDraft {
  const TransferSendDraft({
    required this.amount,
    required this.remark,
  });

  final double amount;
  final String remark;

  String get amountText => amount.toStringAsFixed(2);
}

/// 微信风格转账发起页：填写金额 → 支付确认 → 调用 API → 成功页
class TransferSendPage extends StatefulWidget {
  const TransferSendPage({
    super.key,
    required this.conversationId,
    required this.conversationType,
    required this.receiverId,
    this.receiverName,
    this.onConfirmPay,
  });

  final String conversationId;
  final NIMConversationType conversationType;
  final String receiverId;
  final String? receiverName;

  /// 自定义支付回调；为空时内部调用 [MoneyApiService.sendTransfer]
  final Future<int> Function(TransferSendDraft draft)? onConfirmPay;

  @override
  State<TransferSendPage> createState() => _TransferSendPageState();
}

class _TransferSendPageState extends State<TransferSendPage> {
  final TextEditingController _amountController = TextEditingController();
  final FocusNode _amountFocus = FocusNode();

  String _remark = '';
  String? _receiverId;
  String? _receiverName;
  String? _receiverAvatar;
  bool _paying = false;

  bool get _isGroup => widget.conversationType != NIMConversationType.p2p;

  @override
  void initState() {
    super.initState();
    if (_isGroup && widget.receiverId.isEmpty) {
      _receiverId = null;
    } else {
      _receiverId = widget.receiverId;
    }
    _receiverName = widget.receiverName;
    _loadReceiverInfo();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _amountFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  Future<void> _loadReceiverInfo() async {
    final accountId = _receiverId;
    if (accountId == null || accountId.isEmpty) {
      return;
    }
    final name = _receiverName?.isNotEmpty == true
        ? _receiverName!
        : await ChatMessageHelper.resolveMemberDisplayName(
            accountId: accountId,
            teamId: _isGroup ? widget.conversationId : null,
          );
    final avatar = await accountId.getAvatar();
    if (!mounted) {
      return;
    }
    setState(() {
      _receiverName = name;
      _receiverAvatar = avatar;
    });
  }

  double get _amountValue =>
      double.tryParse(_amountController.text.trim()) ?? 0;

  String get _receiverLabel {
    if (_receiverName?.isNotEmpty == true) {
      return _receiverName!;
    }
    if (_receiverId?.isNotEmpty == true) {
      return _receiverId!;
    }
    return S.of().moneySelectMember;
  }

  Future<void> _pickReceiver() async {
    if (!_isGroup) {
      return;
    }
    final picked = await MoneyTeamMemberPicker.pickSingle(
      context: context,
      teamId: widget.conversationId,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _receiverId = picked.accountId;
      _receiverName = picked.displayName;
    });
    await _loadReceiverInfo();
  }

  Future<void> _openRemarkDialog() async {
    // 先收起金额输入框焦点，避免弹窗关闭后 EditableText 帧回调访问已卸载节点
    FocusScope.of(context).unfocus();
    await Future<void>.delayed(Duration.zero);
    if (!mounted) {
      return;
    }

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _TransferRemarkDialog(initialRemark: _remark),
    );
    if (result != null && mounted) {
      setState(() => _remark = result);
    }
  }

  Future<void> _showPaySheet() async {
    final amount = _amountValue;
    if (_receiverId == null || _receiverId!.isEmpty) {
      ChatToast.toast(S.of().moneySelectMember);
      return;
    }
    if (amount <= 0) {
      ChatToast.toast(S.of().moneyEnterTransferAmount);
      return;
    }
    FocusScope.of(context).unfocus();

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
                  S.of().moneyTransferPayTo(_receiverLabel),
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
                if (_remark.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _remark,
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
                            await _pay(amount);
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

  Future<void> _pay(double amount) async {
    if (_paying) {
      return;
    }
    final draft = TransferSendDraft(amount: amount, remark: _remark);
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
        final params = <String, dynamic>{
          'type': widget.conversationType == NIMConversationType.p2p
              ? MoneyApiService.transferTypePersonal
              : MoneyApiService.transferTypeGroup,
          'to_username': _receiverId!,
          'amount': draft.amountText,
        };
        if (widget.conversationType != NIMConversationType.p2p) {
          params['team_id'] = widget.conversationId;
        }
        if (draft.remark.isNotEmpty) {
          params['remark'] = draft.remark;
        }
        code = await MoneyApiService.sendTransfer(params);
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
        MoneyApiService.sendTransferMessageForCode(code),
      );
      return;
    }

    final done = await NavigationHelper.pushPage<bool>(
      context,
      (_) => TransferSuccessPage(
        receiverName: _receiverLabel,
        amountText: draft.amountText,
      ),
    );
    if (!mounted) {
      return;
    }
    if (done == true) {
      Navigator.of(context).pop(draft);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = _amountValue;
    final topPadding = MediaQuery.viewPaddingOf(context).top;

    return Scaffold(
      backgroundColor: const Color(0xFFEDEDED),
      body: Column(
        children: [
          SizedBox(height: topPadding),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 16, 16),
            child: InkWell(
              onTap: _isGroup ? _pickReceiver : null,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                    color: WeChatMoneyTheme.textPrimary,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            S.of().moneyTransferTo(_receiverLabel),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: WeChatMoneyTheme.textPrimary,
                            ),
                          ),
                          if (_receiverId?.isNotEmpty == true) ...[
                            const SizedBox(height: 4),
                            Text(
                              S.of().moneyTransferIdLabel(_receiverId!),
                              style: const TextStyle(
                                fontSize: 13,
                                color: WeChatMoneyTheme.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: _receiverId?.isNotEmpty == true
                        ? CustomAvatar(
                            width: 44,
                            height: 44,
                            radius: 22,
                            avatar: _receiverAvatar,
                            name: _receiverLabel,
                            bgCode: CustomAvatarColor.avatarColor(
                              content: _receiverId!,
                            ),
                          )
                        : Icon(
                            _isGroup ? Icons.chevron_right : Icons.person,
                            color: WeChatMoneyTheme.textHint,
                            size: 28,
                          ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: Text(
                      S.of().moneyTransferAmountLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        color: WeChatMoneyTheme.textPrimary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _amountFocus.requestFocus(),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(bottom: 6),
                            child: Text(
                              '¥',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w600,
                                color: WeChatMoneyTheme.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _amountController,
                              focusNode: _amountFocus,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ],
                              onChanged: (_) => setState(() {}),
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w500,
                                color: WeChatMoneyTheme.textPrimary,
                                height: 1.1,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding:
                                    EdgeInsets.symmetric(vertical: 8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    height: 0.5,
                    color: WeChatMoneyTheme.divider,
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _openRemarkDialog,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                      child: SizedBox(
                        width: double.infinity,
                        height: 36,
                        child: Text(
                          _remark.isEmpty
                              ? S.of().moneyTransferAddRemark
                              : _remark,
                          style: TextStyle(
                            fontSize: 14,
                            color: _remark.isEmpty
                                ? const Color(0xFF576B95)
                                : WeChatMoneyTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        0,
                        20,
                        MediaQuery.viewPaddingOf(context).bottom + 20,
                      ),
                      child: SizedBox(
                        width: 108,
                        height: 44,
                        child: ElevatedButton(
                          onPressed:
                              amount > 0 && !_paying ? _showPaySheet : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: WeChatMoneyTheme.transferGreen,
                            disabledBackgroundColor: WeChatMoneyTheme
                                .transferGreen
                                .withValues(alpha: 0.4),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Text(
                            S.of().moneySendTransferTitle,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransferRemarkDialog extends StatefulWidget {
  const _TransferRemarkDialog({required this.initialRemark});

  final String initialRemark;

  @override
  State<_TransferRemarkDialog> createState() => _TransferRemarkDialogState();
}

class _TransferRemarkDialogState extends State<_TransferRemarkDialog> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialRemark);
    _focusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _close([String? result]) async {
    _focusNode.unfocus();
    await Future<void>.delayed(Duration.zero);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 36),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              S.of().moneyTransferRemarkTitle,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: WeChatMoneyTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              focusNode: _focusNode,
              maxLength: 60,
              maxLines: 2,
              buildCounter: (
                _, {
                required currentLength,
                required isFocused,
                required maxLength,
              }) =>
                  null,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF5F5F5),
                hintText: S.of().moneyRemarkHint,
                hintStyle: const TextStyle(
                  fontSize: 14,
                  color: WeChatMoneyTheme.textHint,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: TextButton(
                      onPressed: () => _close(),
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFF2F2F2),
                        foregroundColor: WeChatMoneyTheme.textPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Text(S.of().messageCancel),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () => _close(_controller.text.trim()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: WeChatMoneyTheme.transferGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Text(S.of().messageSure),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
