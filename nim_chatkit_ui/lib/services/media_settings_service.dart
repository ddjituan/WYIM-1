import 'package:flutter/foundation.dart';

/// Stores runtime media behaviour toggles so UI components can react.
@immutable
class MediaSettings {
  const MediaSettings({
    this.autoDownload = true,
    this.autoPrecache = true,
    this.autoPlayGif = true,
    this.autoPlayVideo = true,
  });

  final bool autoDownload;
  final bool autoPrecache;
  final bool autoPlayGif;
  final bool autoPlayVideo;

  MediaSettings copyWith({
    bool? autoDownload,
    bool? autoPrecache,
    bool? autoPlayGif,
    bool? autoPlayVideo,
  }) {
    return MediaSettings(
      autoDownload: autoDownload ?? this.autoDownload,
      autoPrecache: autoPrecache ?? this.autoPrecache,
      autoPlayGif: autoPlayGif ?? this.autoPlayGif,
      autoPlayVideo: autoPlayVideo ?? this.autoPlayVideo,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! MediaSettings) return false;
    return autoDownload == other.autoDownload &&
        autoPrecache == other.autoPrecache &&
        autoPlayGif == other.autoPlayGif &&
        autoPlayVideo == other.autoPlayVideo;
  }

  @override
  int get hashCode => Object.hash(
        autoDownload,
        autoPrecache,
        autoPlayGif,
        autoPlayVideo,
      );
}

/// Global singleton that exposes media settings as a [Listenable].
class MediaSettingsService extends ChangeNotifier {
  MediaSettingsService._internal();

  static final MediaSettingsService instance = MediaSettingsService._internal();

  MediaSettings _settings = const MediaSettings();

  MediaSettings get settings => _settings;

  bool get autoDownload => _settings.autoDownload;

  bool get autoPrecache => _settings.autoPrecache;

  bool get autoPlayGif => _settings.autoPlayGif;

  bool get autoPlayVideo => _settings.autoPlayVideo;

  /// Replace the current settings with [settings] and notify listeners when
  /// a field actually changes.
  void update(MediaSettings settings) {
    if (_settings == settings) {
      return;
    }
    _settings = settings;
    notifyListeners();
  }

  /// Convenience helper to update individual flags.
  void merge({
    bool? autoDownload,
    bool? autoPrecache,
    bool? autoPlayGif,
    bool? autoPlayVideo,
  }) {
    update(
      _settings.copyWith(
        autoDownload: autoDownload,
        autoPrecache: autoPrecache,
        autoPlayGif: autoPlayGif,
        autoPlayVideo: autoPlayVideo,
      ),
    );
  }
}
