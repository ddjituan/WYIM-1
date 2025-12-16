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
  static const _defaultAccountKey = 'default';

  static final Map<String, OtherSettingsConfig> _cache = {};

  static Future<OtherSettingsConfig> load() async {
    final accountKey = _currentAccountKey();
    if (_cache.containsKey(accountKey)) {
      return _cache[accountKey]!;
    }
    final prefs = await SharedPreferences.getInstance();
    final scopedKey = _scopedKey(_keyShowEachMessageTime, accountKey);
    final config = OtherSettingsConfig(
      showEachMessageTime: prefs.getBool(scopedKey) ?? false,
    );
    _cache[accountKey] = config;
    return config;
  }

  static Future<void> save(OtherSettingsConfig config) async {
    final accountKey = _currentAccountKey();
    _cache[accountKey] = config;
    final prefs = await SharedPreferences.getInstance();
    final scopedKey = _scopedKey(_keyShowEachMessageTime, accountKey);
    await prefs.setBool(scopedKey, config.showEachMessageTime);
  }

  static String _currentAccountKey() {
    final acc = getIt<IMLoginService>().userInfo?.accountId ?? '';
    if (acc.trim().isEmpty) {
      return _defaultAccountKey;
    }
    return acc.trim();
  }

  static String _scopedKey(String base, String accountKey) {
    return '${base}_$accountKey';
  }
}
