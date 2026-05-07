import 'dart:io';

import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DataAndStorageConfig {
  const DataAndStorageConfig({
    this.autoDownload = true,
    this.autoPrecache = true,
    this.autoPlayGif = true,
    this.autoPlayVideo = true,
  });

  final bool autoDownload;
  final bool autoPrecache;
  final bool autoPlayGif;
  final bool autoPlayVideo;

  DataAndStorageConfig copyWith({
    bool? autoDownload,
    bool? autoPrecache,
    bool? autoPlayGif,
    bool? autoPlayVideo,
  }) {
    return DataAndStorageConfig(
      autoDownload: autoDownload ?? this.autoDownload,
      autoPrecache: autoPrecache ?? this.autoPrecache,
      autoPlayGif: autoPlayGif ?? this.autoPlayGif,
      autoPlayVideo: autoPlayVideo ?? this.autoPlayVideo,
    );
  }
}

class DataAndStorageSettingsStore {
  DataAndStorageSettingsStore._();

  static const _autoDownloadKey = 'data_and_storage_auto_download';
  static const _autoPrecacheKey = 'data_and_storage_auto_precache';
  static const _autoPlayGifKey = 'data_and_storage_auto_play_gif';
  static const _autoPlayVideoKey = 'data_and_storage_auto_play_video';

  static const _defaultAccountKey = 'default';

  static final Map<String, DataAndStorageConfig> _cachedConfig = {};

  static Future<DataAndStorageConfig> load() async {
    final accountKey = _currentAccountKey();
    if (_cachedConfig.containsKey(accountKey)) {
      return _cachedConfig[accountKey]!;
    }
    final prefs = await SharedPreferences.getInstance();
    const defaults = DataAndStorageConfig();
    final defaultAutoDoanload = Platform.isWindows || Platform.isMacOS
        ? false
        : true;
    final defaultPrecache = Platform.isWindows || Platform.isMacOS
        ? false
        : true;
    final autoDownloadKey = _scopedKey(_autoDownloadKey, accountKey);
    final autoPrecacheKey = _scopedKey(_autoPrecacheKey, accountKey);
    final autoPlayGifKey = _scopedKey(_autoPlayGifKey, accountKey);
    final autoPlayVideoKey = _scopedKey(_autoPlayVideoKey, accountKey);
    final config = DataAndStorageConfig(
      autoDownload: prefs.getBool(autoDownloadKey) ?? defaultAutoDoanload,
      autoPrecache: prefs.getBool(autoPrecacheKey) ?? defaultPrecache,
      autoPlayGif: prefs.getBool(autoPlayGifKey) ?? defaults.autoPlayGif,
      autoPlayVideo: prefs.getBool(autoPlayVideoKey) ?? defaults.autoPlayVideo,
    );
    _cachedConfig[accountKey] = config;
    return config;
  }

  static Future<void> save(DataAndStorageConfig config) async {
    final accountKey = _currentAccountKey();
    _cachedConfig[accountKey] = config;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
      _scopedKey(_autoDownloadKey, accountKey),
      config.autoDownload,
    );
    await prefs.setBool(
      _scopedKey(_autoPrecacheKey, accountKey),
      config.autoPrecache,
    );
    await prefs.setBool(
      _scopedKey(_autoPlayGifKey, accountKey),
      config.autoPlayGif,
    );
    await prefs.setBool(
      _scopedKey(_autoPlayVideoKey, accountKey),
      config.autoPlayVideo,
    );
  }

  static void overwriteCache(DataAndStorageConfig config) {
    final accountKey = _currentAccountKey();
    _cachedConfig[accountKey] = config;
  }

  static String _currentAccountKey() {
    final acc = isInitialized
        ? getIt<IMLoginService>().userInfo?.accountId ?? ''
        : '';
    if (acc.trim().isEmpty) {
      return _defaultAccountKey;
    }
    return acc.trim();
  }

  static String _scopedKey(String base, String accountKey) {
    return '${base}_$accountKey';
  }
}
