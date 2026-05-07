import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OtherSettingsConfig {
  const OtherSettingsConfig({
    this.showEachMessageTime = false,
    this.autoTranslate = false,
  });

  final bool showEachMessageTime;
  final bool autoTranslate;

  OtherSettingsConfig copyWith({
    bool? showEachMessageTime,
    bool? autoTranslate,
  }) {
    return OtherSettingsConfig(
      showEachMessageTime: showEachMessageTime ?? this.showEachMessageTime,
      autoTranslate: autoTranslate ?? this.autoTranslate,
    );
  }
}

class OtherSettingsStore {
  OtherSettingsStore._();

  static const _keyShowEachMessageTime = 'other_show_each_message_time';
  static const _keyAutoTranslate = 'other_auto_translate';
  static OtherSettingsConfig? _cache;
  static final ValueNotifier<bool> showEachMessageTimeNotifier =
      ValueNotifier<bool>(false);
  static final ValueNotifier<bool> autoTranslateNotifier = ValueNotifier<bool>(
    false,
  );

  static Future<OtherSettingsConfig> load() async {
    if (_cache != null) {
      showEachMessageTimeNotifier.value = _cache!.showEachMessageTime;
      autoTranslateNotifier.value = _cache!.autoTranslate;
      return _cache!;
    }
    final prefs = await SharedPreferences.getInstance();
    ;
    final config = OtherSettingsConfig(
      showEachMessageTime: prefs.getBool(_keyShowEachMessageTime) ?? false,
      autoTranslate: prefs.getBool(_keyAutoTranslate) ?? false,
    );
    _cache = config;
    showEachMessageTimeNotifier.value = config.showEachMessageTime;
    autoTranslateNotifier.value = config.autoTranslate;
    return config;
  }

  static Future<void> save(OtherSettingsConfig config) async {
    _cache = config;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyShowEachMessageTime, config.showEachMessageTime);
    await prefs.setBool(_keyAutoTranslate, config.autoTranslate);
    showEachMessageTimeNotifier.value = config.showEachMessageTime;
    autoTranslateNotifier.value = config.autoTranslate;
  }
}
