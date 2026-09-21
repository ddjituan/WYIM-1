import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';

/// 微信风格转账详情页（发送方/收款方 × 待收款/已收款）
class WeChatTransferReceivePage extends StatefulWidget {
  const WeChatTransferReceivePage({
    super.key,
    required this.money,
    required this.senderDisplayName,
    required this.isSelf,
    required this.onConfirm,
    this.onReject,
    this.onRemind,
    this.peerDisplayName,
    this.observer = false,
  });

  final ChatMoneyMessage money;
  final String senderDisplayName;
  final String? peerDisplayName;
  final bool isSelf;

  /// 群聊旁观者（非转账双方）：可看详情，无收款/退回操作
  final bool observer;
  final Future<bool?> Function() onConfirm;
  final Future<bool?> Function()? onReject;
  final Future<void> Function()? onRemind;

  @override
  State<WeChatTransferReceivePage> createState() =>
      _WeChatTransferReceivePageState();
}

class _WeChatTransferReceivePageState extends State<WeChatTransferReceivePage> {
  static const Color _linkBlue = Color(0xFF576B95);
  static const Color _pendingBlue = Color(0xFF3B82F6);

  bool _submitting = false;
  String? _peerName;
  bool _localReceived = false;
  bool _localRefunded = false;
  int? _localReceiveTimeMs;

  bool get _done =>
      _localReceived ||
      _localRefunded ||
      !widget.money.isPending ||
      widget.money.isTransferExpired ||
      widget.money.isTransferRefunded;

  bool get _received {
    if (_localReceived) {
      return true;
    }
    return widget.money.isReceiveEvent || widget.money.isTransferReceived;
  }

  bool get _refunded {
    if (_localRefunded) {
      return true;
    }
    return widget.money.isRejectEvent || widget.money.isTransferRejected;
  }

  bool get _expired {
    if (_received || _refunded) {
      return false;
    }
    return widget.money.isTransferRefunded || widget.money.isTransferExpired;
  }

  String get _peerLabel {
    if (_peerName?.isNotEmpty == true) {
      return _peerName!;
    }
    if (widget.peerDisplayName?.isNotEmpty == true) {
      return widget.peerDisplayName!;
    }
    if (widget.isSelf || widget.observer) {
      return widget.money.receiverId ?? '';
    }
    return widget.senderDisplayName;
  }

  @override
  void initState() {
    super.initState();
    MoneyActionExpiredStore.instance.revision.addListener(_onExpiredRevision);
    _peerName = widget.peerDisplayName;
    _resolvePeerName();
  }

  @override
  void dispose() {
    MoneyActionExpiredStore.instance.revision.removeListener(_onExpiredRevision);
    super.dispose();
  }

  void _onExpiredRevision() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  Future<void> _resolvePeerName() async {
    final accountId = widget.isSelf || widget.observer
        ? (widget.money.receiverId ?? '')
        : widget.money.senderId;
    if (accountId.isEmpty) {
      return;
    }
    // 已是真实昵称（非账号）时不重复解析
    if (_peerName != null &&
        _peerName!.isNotEmpty &&
        _peerName != accountId) {
      return;
    }
    final teamId = _isGroupTransfer ? widget.money.transferTeamId : null;
    final name = await ChatMessageHelper.resolveMemberDisplayName(
      accountId: accountId,
      teamId: teamId,
    );
    if (!mounted || name.isEmpty) {
      return;
    }
    setState(() => _peerName = name);
  }

  bool get _isGroupTransfer {
    final teamId = widget.money.transferTeamId;
    if (teamId != null && teamId.isNotEmpty) {
      return true;
    }
    return widget.money.transferSubType == MoneyApiService.transferTypeGroup;
  }

  bool get _showGroupTransferStatusRow =>
      _isGroupTransfer && widget.observer;

  String? get _groupTransferStatusDetailText {
    if (!_showGroupTransferStatusRow) {
      return null;
    }
    if (_refunded) {
      return S.of().moneyTransferStatusPeerRefunded;
    }
    if (_expired) {
      return S.of().moneyTransferStatusPeerExpiredRefunded;
    }
    if (_received) {
      return S.of().moneyTransferStatusPeerReceived;
    }
    return S.of().moneyTransferStatusWaitPeer;
  }

  String get _statusText {
    if (widget.observer) {
      if (_refunded) {
        return S.of().moneyTransferPeerRefunded;
      }
      if (_expired) {
        final name = _peerLabel.isNotEmpty
            ? _peerLabel
            : (widget.money.receiverId ?? '');
        return S.of().moneyTransferExpiredRefunded(name);
      }
      if (_received) {
        return S.of().moneyTransferNameReceived(_peerLabel);
      }
      final sender = widget.senderDisplayName.trim().isNotEmpty
          ? widget.senderDisplayName.trim()
          : widget.money.senderId;
      final receiver = _peerLabel.trim().isNotEmpty
          ? _peerLabel.trim()
          : (widget.money.receiverId ?? '');
      return S.of().moneyTransferGroupObserverInit(sender, receiver);
    }
    if (_refunded) {
      return widget.isSelf
          ? S.of().moneyTransferNameRefunded(_peerLabel)
          : S.of().moneyTransferRejected;
    }
    if (_expired) {
      if (widget.isSelf) {
        final name = _peerLabel.isNotEmpty
            ? _peerLabel
            : (widget.money.receiverId ?? '');
        return S.of().moneyTransferExpiredRefunded(name);
      }
      return S.of().moneyTransferSelfExpiredRefunded;
    }
    if (_received) {
      if (widget.isSelf) {
        return S.of().moneyTransferNameReceived(_peerLabel);
      }
      return S.of().moneyTransferReceived;
    }
    return widget.isSelf
        ? S.of().moneyTransferWaitPeer
        : S.of().moneyTransferWaitYou;
  }

  Future<void> _confirm() async {
    if (_submitting || _done) {
      return;
    }
    setState(() => _submitting = true);
    final success = await widget.onConfirm();
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);
    if (success == true) {
      setState(() {
        _localReceived = true;
        _localReceiveTimeMs = DateTime.now().millisecondsSinceEpoch;
      });
      return;
    }
    if (widget.money.isTransferExpired) {
      setState(() {});
    }
  }

  Future<void> _showRemindDialog() async {
    if (widget.onRemind == null || _submitting) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => const _TransferRemindDialog(),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _submitting = true);
    try {
      await widget.onRemind!.call();
      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _reject() async {
    if (_submitting || _done || widget.onReject == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.of().moneyTransferRejectTitle),
        content: Text(S.of().moneyTransferRejectConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.of().messageCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              S.of().moneyRefund,
              style: const TextStyle(color: WeChatMoneyTheme.redPacketDeep),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _submitting = true);
    final success = await widget.onReject!.call();
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);
    if (success == true) {
      Navigator.of(context).pop(true);
    }
  }

  String _formatDateTime(int? epochMs) {
    if (epochMs == null || epochMs <= 0) {
      return '';
    }
    final dt = DateTime.fromMillisecondsSinceEpoch(
      ChatMoneyMessage.normalizeEpochMs(epochMs),
    );
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dt.year}年${two(dt.month)}月${two(dt.day)}日 '
        '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }

  int? get _transferTimeMs {
    final ts = widget.money.businessCreatedTs;
    return ts > 0 ? ts : null;
  }

  int? get _receiveTimeMs {
    if (_localReceiveTimeMs != null) {
      return _localReceiveTimeMs;
    }
    return widget.money.transferReceivedAt ?? widget.money.transferFinishedAt;
  }

  int? get _refundTimeMs {
    final finished = widget.money.transferFinishedAt;
    if (finished != null && finished > 0) {
      return finished;
    }
    if (_refunded || _expired || widget.money.isTransferRefunded) {
      final expiredTs = widget.money.transferExpiredTs;
      if (expiredTs != null && expiredTs > 0) {
        return expiredTs;
      }
    }
    return null;
  }

  Widget _buildStatusIcon() {
    if (_received) {
      return Container(
        width: 56,
        height: 56,
        decoration: const BoxDecoration(
          color: WeChatMoneyTheme.transferGreen,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, color: Colors.white, size: 32),
      );
    }
    if (_refunded) {
      return Container(
        width: 56,
        height: 56,
        decoration: const BoxDecoration(
          color: WeChatMoneyTheme.textHint,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.undo, color: Colors.white, size: 28),
      );
    }
    if (_expired) {
      return Container(
        width: 56,
        height: 56,
        decoration: const BoxDecoration(
          color: WeChatMoneyTheme.redPacketDeep,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.priority_high, color: Colors.white, size: 32),
      );
    }
    return Container(
      width: 56,
      height: 56,
      decoration: const BoxDecoration(
        color: _pendingBlue,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.access_time, color: Colors.white, size: 30),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    if (value.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: WeChatMoneyTheme.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                color: WeChatMoneyTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _buildPendingHint() {
    if (_done || widget.observer) {
      return null;
    }
    if (widget.isSelf) {
      return Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            S.of().moneyTransferExpireHintSender,
            style: const TextStyle(
              fontSize: 13,
              color: WeChatMoneyTheme.textSecondary,
              height: 1.4,
            ),
          ),
          // GestureDetector(
          //   onTap: widget.onRemind == null || _submitting
          //       ? null
          //       : _showRemindDialog,
          //   child: Text(
          //     S.of().moneyRemindPeerReceive,
          //     style: TextStyle(
          //       fontSize: 13,
          //       color: widget.onRemind == null
          //           ? WeChatMoneyTheme.textSecondary
          //           : _linkBlue,
          //       height: 1.4,
          //     ),
          //   ),
          // ),
        ],
      );
    }
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          S.of().moneyTransferExpireHintReceiver,
          style: const TextStyle(
            fontSize: 13,
            color: WeChatMoneyTheme.textSecondary,
            height: 1.4,
          ),
        ),
        if (widget.onReject != null)
          GestureDetector(
            onTap: _submitting ? null : _reject,
            child: Text(
              S.of().moneyRefund,
              style: const TextStyle(
                fontSize: 13,
                color: _linkBlue,
                height: 1.4,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final showReceiveButton = !_done && !widget.isSelf && !widget.observer;
    final pendingHint = _buildPendingHint();
    final transferTime = _formatDateTime(_transferTimeMs);
    final receiveTime = _received ? _formatDateTime(_receiveTimeMs) : '';
    final refundTime =
        (_refunded || _expired) ? _formatDateTime(_refundTimeMs) : '';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          color: WeChatMoneyTheme.textPrimary,
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.more_horiz, size: 24),
            color: WeChatMoneyTheme.textPrimary,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Column(
                children: [
                  _buildStatusIcon(),
                  const SizedBox(height: 18),
                  Text(
                    _statusText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      color: WeChatMoneyTheme.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '¥ ${widget.money.amount}',
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w600,
                      color: WeChatMoneyTheme.textPrimary,
                      height: 1.0,
                    ),
                  ),
                  if (_received && !widget.isSelf && !widget.observer) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => ChatKitClient
                          .instance.chatUIConfig.onOpenWalletTap
                          ?.call(context),
                      behavior: HitTestBehavior.opaque,
                      child: RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 13,
                            color: WeChatMoneyTheme.textSecondary,
                          ),
                          children: [
                            TextSpan(
                              text: S.of().moneyTransferSavedToBalanceBefore,
                            ),
                            TextSpan(
                              text: S.of().moneyBalanceLabel,
                              style: const TextStyle(color: _linkBlue),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if ((_expired || _refunded) &&
                      widget.isSelf &&
                      !widget.observer) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => ChatKitClient
                          .instance.chatUIConfig.onOpenWalletTap
                          ?.call(context),
                      behavior: HitTestBehavior.opaque,
                      child: Text(
                        S.of().moneyRefundedToBalance,
                        style: const TextStyle(
                          fontSize: 13,
                          color: _linkBlue,
                        ),
                      ),
                    ),
                  ],
                  if (pendingHint != null && widget.isSelf) ...[
                    const SizedBox(height: 14),
                    pendingHint,
                  ],
                  const SizedBox(height: 28),
                  const Divider(height: 1, color: WeChatMoneyTheme.divider),
                  const SizedBox(height: 8),
                  if (widget.money.note.trim().isNotEmpty)
                    _buildDetailRow(
                      S.of().moneyTransferRemarkTitle,
                      widget.money.note.trim(),
                    ),
                  if (_groupTransferStatusDetailText != null)
                    _buildDetailRow(
                      S.of().moneyTransferStatusLabel,
                      _groupTransferStatusDetailText!,
                    ),
                  _buildDetailRow(S.of().moneyTransferTime, transferTime),
                  if (receiveTime.isNotEmpty)
                    _buildDetailRow(S.of().moneyReceiveTime, receiveTime),
                  if (refundTime.isNotEmpty)
                    _buildDetailRow(S.of().moneyRefundTime, refundTime),
                ],
              ),
            ),
          ),
          if (!widget.observer && showReceiveButton) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _confirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WeChatMoneyTheme.transferGreen,
                    disabledBackgroundColor:
                        WeChatMoneyTheme.transferGreen.withValues(alpha: 0.5),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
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
                          S.of().moneyReceive,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),
            ),
            if (pendingHint != null) ...[
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: pendingHint,
              ),
            ],
          ],
          SizedBox(height: bottom + 20),
        ],
      ),
    );
  }
}

class _TransferRemindDialog extends StatelessWidget {
  const _TransferRemindDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 22),
          Text(
            S.of().moneyRemindDialogTitle,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: WeChatMoneyTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF95EC69),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        S.of().moneyTransferRemindMessage,
                        style: const TextStyle(
                          fontSize: 15,
                          color: WeChatMoneyTheme.textPrimary,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const CustomAvatar(
                  width: 36,
                  height: 36,
                  name: '我',
                  bgCode: 1,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              S.of().moneyRemindDialogDesc,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: WeChatMoneyTheme.textSecondary,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: WeChatMoneyTheme.divider),
          SizedBox(
            height: 48,
            child: Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(
                      S.of().messageCancel,
                      style: const TextStyle(
                        fontSize: 16,
                        color: WeChatMoneyTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 0.5,
                  height: double.infinity,
                  color: WeChatMoneyTheme.divider,
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(
                      S.of().moneyRemindSend,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFF576B95),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
