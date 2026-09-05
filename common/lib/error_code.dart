import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:netease_common_ui/base/default_language.dart';

class ErrorCode {
  ErrorCode._();

  /// 服务端返回此码时客户端直接退出。
  static const int forceExitCode = 20097;

  static void exitIfForceExit(int code) {
    if (code == forceExitCode) {
      exit(0);
    }
  }

  static const String _assetPath = 'packages/common/assets/error_codes.json';

  static final Map<String, Map<int, String>> _messagesByLocale =
      <String, Map<int, String>>{};
  static final Map<String, String> _fallbackByLocale = <String, String>{};
  static String _defaultFallback = 'Unknown error';

  static String currentLocale() {
    final ui.Locale locale = ui.PlatformDispatcher.instance.locales.isNotEmpty
        ? ui.PlatformDispatcher.instance.locales.first
        : ui.PlatformDispatcher.instance.locale;
    final String languageTag = locale.toLanguageTag();
    final String normalized = _normalizeLocale(languageTag);
    if (normalized.isNotEmpty) {
      return normalized;
    }
    return _normalizeLocale(Intl.getCurrentLocale());
  }

  static String? tryMessage(int code, {String? locale}) {
    final Map<int, String>? map = _messagesForLocale(
      locale ??
          CommonUIDefaultLanguage.commonDefaultLanguage ??
          currentLocale(),
    );
    return map?[code];
  }

  static String message(int code, {String? fallback, String? locale}) {
    if (_messagesByLocale.isEmpty) {
      throw StateError('ErrorCodeLookup 尚未初始化，请先调用 load()。');
    }

    final String resolvedLocale =
        locale ??
        CommonUIDefaultLanguage.commonDefaultLanguage ??
        currentLocale();
    final Map<int, String>? map = _messagesForLocale(resolvedLocale);
    final String normalizedLocale = _normalizeLocale(resolvedLocale);

    print('ddd==${code}');
    return map?[code] ??
        fallback ??
        _fallbackByLocale[normalizedLocale] ??
        _defaultFallback;
  }

  static Future<void> load({
    String fallback = 'Unknown error',
    String? locale,
  }) async {
    final String localeCode = _normalizeLocale(
      locale ??
          CommonUIDefaultLanguage.commonDefaultLanguage ??
          Intl.getCurrentLocale(),
    );
    _fallbackByLocale[localeCode] = fallback;

    if (_messagesByLocale.isNotEmpty) {
      _defaultFallback = _fallbackByLocale['en'] ?? fallback;
      return;
    }

    final String rawJson = await rootBundle.loadString(_assetPath);
    final List<dynamic> parsed = jsonDecode(rawJson) as List<dynamic>;

    for (final dynamic entry in parsed) {
      if (entry is! Map<String, dynamic>) {
        continue;
      }

      final int? code = int.tryParse('${entry['code']}');
      if (code == null) {
        continue;
      }

      for (final MapEntry<String, dynamic> field in entry.entries) {
        final String key = field.key;
        if (!key.startsWith('message_')) {
          continue;
        }

        final String localeKey = _normalizeLocale(
          key.substring('message_'.length),
        );
        final String? message = field.value?.toString();
        if (message == null || message.isEmpty) {
          continue;
        }

        final Map<int, String> localeMap = _messagesByLocale.putIfAbsent(
          localeKey,
          () => <int, String>{},
        );
        localeMap[code] = message.trim();
      }
    }

    _defaultFallback = _fallbackByLocale['en'] ?? fallback;
  }

  static Map<int, String> allMessages({String? locale}) {
    if (_messagesByLocale.isEmpty) {
      throw StateError('ErrorCodeLookup 尚未初始化，请先调用 load()。');
    }
    final Map<int, String>? map = _messagesForLocale(
      locale ??
          CommonUIDefaultLanguage.commonDefaultLanguage ??
          Intl.getCurrentLocale(),
    );
    if (map == null) {
      return Map.unmodifiable(<int, String>{});
    }
    return Map.unmodifiable(map);
  }

  static Map<int, String>? _messagesForLocale(String locale) {
    final String normalized = _normalizeLocale(locale);
    if (_messagesByLocale.containsKey(normalized)) {
      return _messagesByLocale[normalized];
    }
    if (normalized != 'en' && _messagesByLocale.containsKey('en')) {
      return _messagesByLocale['en'];
    }
    if (_messagesByLocale.isNotEmpty) {
      return _messagesByLocale.values.first;
    }
    return null;
  }

  static String _normalizeLocale(String? locale) {
    if (locale == null || locale.isEmpty) {
      return 'en';
    }
    final int separatorIndex = locale.indexOf(RegExp('[_-]'));
    if (separatorIndex == -1) {
      return locale.toLowerCase();
    }
    return locale.substring(0, separatorIndex).toLowerCase();
  }
}
