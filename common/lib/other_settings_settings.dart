import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OtherSettingsConfig {
  const OtherSettingsConfig({this.showEachMessageTime = false});

  final bool showEachMessageTime;

  OtherSettingsConfig copyWith({bool? showEachMessageTime}) {
    return OtherSettingsConfig(
      showEachMessageTime: showEachMessageTime ?? this.showEachMessageTime,
    );
  }
}

class OtherSettingsStore {
  OtherSettingsStore._();

  static const _keyShowEachMessageTime = 'other_show_each_message_time';
  static OtherSettingsConfig? _cache;
  static final ValueNotifier<bool> showEachMessageTimeNotifier =
      ValueNotifier<bool>(false);

  static Future<OtherSettingsConfig> load() async {
    if (_cache != null) {
      showEachMessageTimeNotifier.value = _cache!.showEachMessageTime;
      return _cache!;
    }
    final prefs = await SharedPreferences.getInstance();
    final config = OtherSettingsConfig(
      showEachMessageTime: prefs.getBool(_keyShowEachMessageTime) ?? false,
    );
    _cache = config;
    showEachMessageTimeNotifier.value = config.showEachMessageTime;
    return config;
  }

  static Future<void> save(OtherSettingsConfig config) async {
    _cache = config;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyShowEachMessageTime, config.showEachMessageTime);
    showEachMessageTimeNotifier.value = config.showEachMessageTime;
  }
}
