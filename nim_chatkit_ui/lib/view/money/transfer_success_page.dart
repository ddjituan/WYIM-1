import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';

/// 转账支付成功详情页
class TransferSuccessPage extends StatelessWidget {
  const TransferSuccessPage({
    super.key,
    required this.receiverName,
    required this.amountText,
  });

  final String receiverName;
  final String amountText;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 72),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: WeChatMoneyTheme.transferGreen,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  S.of().moneyPaymentSuccess,
                  style: const TextStyle(
                    fontSize: 18,
                    color: WeChatMoneyTheme.transferGreen,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 56),
            Text(
              S.of().moneyTransferWaitNameConfirm(receiverName),
              style: const TextStyle(
                fontSize: 16,
                color: WeChatMoneyTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '¥ $amountText',
              style: const TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w500,
                color: WeChatMoneyTheme.textPrimary,
                height: 1.0,
              ),
            ),
            const Spacer(),
            Padding(
              padding: EdgeInsets.fromLTRB(48, 0, 48, bottom + 28),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF2F2F2),
                    foregroundColor: WeChatMoneyTheme.textPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: Text(
                    S.of().moneyDone,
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
      ),
    );
  }
}
