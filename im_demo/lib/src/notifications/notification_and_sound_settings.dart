import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationAndSoundConfig {
  const NotificationAndSoundConfig({
    this.backgroundC2C = true,
    this.backgroundGroup = true,
    this.backgroundNotification = true,
    this.backgroundSound = true,
    this.foregroundC2C = true,
    this.foregroundGroup = true,
    this.foregroundNotification = true,
    this.foregroundSound = true,
    this.foregroundVibrate = true,
    this.sound = 'default1',
  });

  final bool backgroundC2C;
  final bool backgroundGroup;
  final bool backgroundNotification;
  final bool backgroundSound;
  final bool foregroundC2C;
  final bool foregroundGroup;
  final bool foregroundNotification;
  final bool foregroundSound;
  final bool foregroundVibrate;
  final String sound;

  NotificationAndSoundConfig copyWith({
    bool? backgroundC2C,
    bool? backgroundGroup,
    bool? backgroundNotification,
    bool? backgroundSound,
    bool? foregroundC2C,
    bool? foregroundGroup,
    bool? foregroundNotification,
    bool? foregroundSound,
    bool? foregroundVibrate,
    String? sound,
  }) {
    return NotificationAndSoundConfig(
      backgroundC2C: backgroundC2C ?? this.backgroundC2C,
      backgroundGroup: backgroundGroup ?? this.backgroundGroup,
      backgroundNotification:
          backgroundNotification ?? this.backgroundNotification,
      backgroundSound: backgroundSound ?? this.backgroundSound,
      foregroundC2C: foregroundC2C ?? this.foregroundC2C,
      foregroundGroup: foregroundGroup ?? this.foregroundGroup,
      foregroundNotification:
          foregroundNotification ?? this.foregroundNotification,
      foregroundSound: foregroundSound ?? this.foregroundSound,
      foregroundVibrate: foregroundVibrate ?? this.foregroundVibrate,
      sound: sound ?? this.sound,
    );
  }
}

class NotificationAndSoundSettingsStore {
  NotificationAndSoundSettingsStore._();

  static const _backgroundC2CKey = 'notification_and_sound_background_c2c';
  static const _backgroundGroupKey = 'notification_and_sound_background_group';
  static const _backgroundNotificationKey =
      'notification_and_sound_background_notification';
  static const _backgroundSoundKey = 'notification_and_sound_background_sound';
  static const _foregroundC2CKey = 'notification_and_sound_foreground_c2c';
  static const _foregroundGroupKey = 'notification_and_sound_foreground_group';
  static const _foregroundNotificationKey =
      'notification_and_sound_foreground_notification';
  static const _foregroundSoundKey = 'notification_and_sound_foreground_sound';
  static const _foregroundVibrateKey =
      'notification_and_sound_foreground_vibrate';
  static const _soundKey = 'notification_and_sound_sound';

  static const _defaultAccountKey = 'default';

  static final Map<String, NotificationAndSoundConfig> _cachedConfig = {};

  static Future<NotificationAndSoundConfig> load() async {
    final accountKey = _currentAccountKey();
    if (_cachedConfig.containsKey(accountKey)) {
      return _cachedConfig[accountKey]!;
    }
    final defaults = const NotificationAndSoundConfig();
    final prefs = await SharedPreferences.getInstance();
    final backgroundC2CKey = _scopedKey(_backgroundC2CKey, accountKey);
    final backgroundGroupKey = _scopedKey(_backgroundGroupKey, accountKey);
    final backgroundNotificationKey = _scopedKey(
      _backgroundNotificationKey,
      accountKey,
    );
    final backgroundSoundKey = _scopedKey(_backgroundSoundKey, accountKey);
    final foregroundC2CKey = _scopedKey(_foregroundC2CKey, accountKey);
    final foregroundGroupKey = _scopedKey(_foregroundGroupKey, accountKey);
    final foregroundNotificationKey = _scopedKey(
      _foregroundNotificationKey,
      accountKey,
    );
    final foregroundSoundKey = _scopedKey(_foregroundSoundKey, accountKey);
    final foregroundVibrateKey = _scopedKey(_foregroundVibrateKey, accountKey);
    final soundKey = _scopedKey(_soundKey, accountKey);
    final config = NotificationAndSoundConfig(
      backgroundC2C: prefs.getBool(backgroundC2CKey) ?? defaults.backgroundC2C,
      backgroundGroup:
          prefs.getBool(backgroundGroupKey) ?? defaults.backgroundGroup,
      backgroundNotification:
          prefs.getBool(backgroundNotificationKey) ??
          defaults.backgroundNotification,
      backgroundSound:
          prefs.getBool(backgroundSoundKey) ?? defaults.backgroundSound,
      foregroundC2C: prefs.getBool(foregroundC2CKey) ?? defaults.foregroundC2C,
      foregroundGroup:
          prefs.getBool(foregroundGroupKey) ?? defaults.foregroundGroup,
      foregroundNotification:
          prefs.getBool(foregroundNotificationKey) ??
          defaults.foregroundNotification,
      foregroundSound:
          prefs.getBool(foregroundSoundKey) ?? defaults.foregroundSound,
      foregroundVibrate:
          prefs.getBool(foregroundVibrateKey) ?? defaults.foregroundVibrate,
      sound: prefs.getString(soundKey) ?? defaults.sound,
    );
    _cachedConfig[accountKey] = config;
    return config;
  }

  static Future<void> save(NotificationAndSoundConfig config) async {
    final accountKey = _currentAccountKey();
    _cachedConfig[accountKey] = config;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
      _scopedKey(_backgroundC2CKey, accountKey),
      config.backgroundC2C,
    );
    await prefs.setBool(
      _scopedKey(_backgroundGroupKey, accountKey),
      config.backgroundGroup,
    );
    await prefs.setBool(
      _scopedKey(_backgroundNotificationKey, accountKey),
      config.backgroundNotification,
    );
    await prefs.setBool(
      _scopedKey(_backgroundSoundKey, accountKey),
      config.backgroundSound,
    );
    await prefs.setBool(
      _scopedKey(_foregroundC2CKey, accountKey),
      config.foregroundC2C,
    );
    await prefs.setBool(
      _scopedKey(_foregroundGroupKey, accountKey),
      config.foregroundGroup,
    );
    await prefs.setBool(
      _scopedKey(_foregroundNotificationKey, accountKey),
      config.foregroundNotification,
    );
    await prefs.setBool(
      _scopedKey(_foregroundSoundKey, accountKey),
      config.foregroundSound,
    );
    await prefs.setBool(
      _scopedKey(_foregroundVibrateKey, accountKey),
      config.foregroundVibrate,
    );
    await prefs.setString(_scopedKey(_soundKey, accountKey), config.sound);
  }

  static void overwriteCache(NotificationAndSoundConfig config) {
    final accountKey = _currentAccountKey();
    _cachedConfig[accountKey] = config;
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
