import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class ErrorCode {
  ErrorCode._();

  static const String _assetPath = 'packages/common/assets/error_codes.json';

  static Map<int, String>? _codeToMessageZh;
  static String _defaultFallback = 'Unknown error';

  static String? tryMessage(int code) => _codeToMessageZh?[code];

  static String message(int code, {String? fallback}) {
    if (_codeToMessageZh == null) {
      throw StateError('ErrorCodeLookup 尚未初始化，请先调用 load()。');
    }

    return _codeToMessageZh![code] ?? fallback ?? _defaultFallback;
  }

  static Future<void> load({String fallback = 'Unknown error'}) async {
    if (_codeToMessageZh != null) {
      _defaultFallback = fallback;
      return;
    }

    final String rawJson = await rootBundle.loadString(_assetPath);
    final List<dynamic> parsed = jsonDecode(rawJson) as List<dynamic>;

    final Map<int, String> lookup = <int, String>{};
    for (final dynamic entry in parsed) {
      if (entry is! Map<String, dynamic>) {
        continue;
      }

      final int? code = int.tryParse('${entry['code']}');
      final String? message = entry['message_zh']?.toString();
      if (code == null || message == null || message.isEmpty) {
        continue;
      }

      lookup[code] = message.trim();
    }

    _defaultFallback = fallback;
    _codeToMessageZh = lookup;
  }

  static Map<int, String> allMessages() {
    if (_codeToMessageZh == null) {
      throw StateError('ErrorCodeLookup 尚未初始化，请先调用 load()。');
    }
    return Map.unmodifiable(_codeToMessageZh!);
  }
}
