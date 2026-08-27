import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';

/// 支付确认：桌面端居中 Dialog，移动端底部 sheet。
class MoneyPayPopup {
  MoneyPayPopup._();

  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
  }) {
    if (NavigationHelper.isDesktop) {
      return showDialog<T>(
        context: context,
        barrierDismissible: true,
        barrierColor: const Color(0x33000000),
        builder: (ctx) {
          return Dialog(
            backgroundColor: Colors.white,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: builder(ctx),
            ),
          );
        },
      );
    }

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: builder,
    );
  }
}

/// 支付弹窗「付款方式」区块：当前仅余额，选中态带勾选。
class MoneyPayMethodSection extends StatelessWidget {
  const MoneyPayMethodSection({super.key});

  static const Color _methodRowBg = Color(0xFFF7F7F7);
  static const Color _walletYellow = Color(0xFFF5C343);

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              l10n.moneyPaymentMethod,
              style: const TextStyle(
                fontSize: 14,
                color: WeChatMoneyTheme.textSecondary,
              ),
            ),
            const Spacer(),
            Text(
              l10n.moneyPaymentMethodChange,
              style: const TextStyle(
                fontSize: 14,
                color: WeChatMoneyTheme.textHint,
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down,
              size: 18,
              color: WeChatMoneyTheme.textHint,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _methodRowBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: _walletYellow,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Text(
                  '¥',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.moneyBalanceLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    color: WeChatMoneyTheme.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(
                Icons.check,
                size: 22,
                color: WeChatMoneyTheme.transferGreen,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
