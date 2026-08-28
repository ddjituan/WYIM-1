import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';

/// 福袋弹窗在桌面端的宽度约束（最大为窗口宽度的一半）。
abstract final class LuckyBagDialogLayout {
  LuckyBagDialogLayout._();

  static bool enabled(BuildContext context) => NavigationHelper.isDesktop;

  static double desktopMaxWidth(BuildContext context) =>
      MediaQuery.sizeOf(context).width * 0.5;

  static EdgeInsets dialogInsetPadding(
    BuildContext context, {
    EdgeInsets mobile = const EdgeInsets.symmetric(horizontal: 40),
  }) {
    if (!enabled(context)) {
      return mobile;
    }
    final maxWidth = desktopMaxWidth(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontal =
        ((screenWidth - maxWidth) / 2).clamp(24.0, double.infinity);
    return EdgeInsets.symmetric(horizontal: horizontal, vertical: 24);
  }

  static Widget constrain(BuildContext context, Widget child) {
    if (!enabled(context)) {
      return child;
    }
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: desktopMaxWidth(context)),
      child: child,
    );
  }

  static Widget bottomSheetWrapper(BuildContext context, Widget child) {
    if (!enabled(context)) {
      return child;
    }
    return Align(
      alignment: Alignment.bottomCenter,
      child: constrain(context, child),
    );
  }
}
