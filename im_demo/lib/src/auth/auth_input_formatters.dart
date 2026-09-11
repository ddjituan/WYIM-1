import 'dart:math' as math;

import 'package:flutter/services.dart';

class AuthInputFormatters {
  static final TextInputFormatter account =
      _SanitizingFormatter(RegExp(r'[A-Za-z0-9]'), maxLength: 20);

  /// 新安全密码：字母与数字，最长 20 位。
  static final TextInputFormatter safePassword =
      _SanitizingFormatter(RegExp(r'[A-Za-z0-9]'), maxLength: 20);

  /// 兼容旧安全密码：不限制字符类型，最长 20 位。
  static final TextInputFormatter safePasswordLegacy =
      LengthLimitingTextInputFormatter(20);
}

class _SanitizingFormatter extends TextInputFormatter {
  _SanitizingFormatter(this._allowed, {this.maxLength});

  final RegExp _allowed;
  final int? maxLength;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final buffer = StringBuffer();
    for (final codeUnit in newValue.text.codeUnits) {
      final ch = String.fromCharCode(codeUnit);
      if (_allowed.hasMatch(ch)) {
        buffer.write(ch);
      }
    }
    var next = buffer.toString();
    if (maxLength != null && next.length > maxLength!) {
      next = next.substring(0, maxLength!);
    }

    final nextOffset = math.min(next.length, newValue.selection.end);
    return TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: nextOffset),
      composing: TextRange.empty,
    );
  }
}
