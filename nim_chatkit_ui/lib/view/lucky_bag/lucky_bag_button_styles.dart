import 'package:flutter/material.dart';

/// 福袋弹窗按钮样式（红包红 + 圆角矩形）。
abstract final class LuckyBagButtonStyles {
  static const Color primary = Color(0xFFFA5151);
  static const Color disabled = Color(0xFFFFB6CD);
  static const double radius = 8;

  static ButtonStyle elevated({bool enabled = true}) {
    return ElevatedButton.styleFrom(
      backgroundColor: primary,
      disabledBackgroundColor: disabled,
      foregroundColor: Colors.white,
      disabledForegroundColor: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
