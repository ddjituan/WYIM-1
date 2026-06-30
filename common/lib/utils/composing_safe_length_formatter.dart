import 'dart:math';

import 'package:flutter/services.dart';

class ComposingSafeLengthFormatter extends TextInputFormatter {
  const ComposingSafeLengthFormatter(this.maxLength)
    : assert(maxLength > 0, 'maxLength must be greater than 0');

  final int maxLength;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Keep IME pre-edit text untouched; enforce limit after composing ends.
    if (newValue.composing.isValid && !newValue.composing.isCollapsed) {
      return newValue;
    }
    if (newValue.text.length <= maxLength) {
      return newValue;
    }
    final truncated = newValue.text.substring(0, maxLength);
    final cursorOffset = min(truncated.length, newValue.selection.baseOffset);
    return TextEditingValue(
      text: truncated,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }
}
