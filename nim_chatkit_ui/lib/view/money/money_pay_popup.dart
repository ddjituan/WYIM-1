import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';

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
