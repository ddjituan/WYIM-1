import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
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

  static Future<OtherSettingsConfig> load() async {
    if (_cache != null) {
      return _cache!;
    }
    final prefs = await SharedPreferences.getInstance();
    final config = OtherSettingsConfig(
      showEachMessageTime: prefs.getBool(_keyShowEachMessageTime) ?? false,
    );
    _cache = config;
    return config;
  }

  static Future<void> save(OtherSettingsConfig config) async {
    _cache = config;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyShowEachMessageTime, config.showEachMessageTime);
  }
}
