import 'package:audioplayers/audioplayers.dart';

class NotificationSoundPlayer {
  NotificationSoundPlayer._();

  static final NotificationSoundPlayer instance = NotificationSoundPlayer._();

  final AudioPlayer _messagePlayer = AudioPlayer();
  final AudioPlayer _alertPlayer = AudioPlayer();
  final AssetSource _alertSource = AssetSource('sounds/alert.mp3');

  static const Duration _throttleInterval = Duration(seconds: 2);
  DateTime? _lastMessagePlayedAt;
  DateTime? _lastAlertPlayedAt;

  Future<void> playMessageSound(String soundKey) async {
    if (!_canPlay(_lastMessagePlayedAt)) {
      return;
    }
    _lastMessagePlayedAt = DateTime.now();
    final source = _resolveMessageSource(soundKey);
    await _play(_messagePlayer, source);
  }

  Future<void> playAlertSound() async {
    if (!_canPlay(_lastAlertPlayedAt)) {
      return;
    }
    _lastAlertPlayedAt = DateTime.now();
    await _play(_alertPlayer, _alertSource);
  }

  bool _canPlay(DateTime? lastPlayedAt) {
    if (lastPlayedAt == null) {
      return true;
    }
    return DateTime.now().difference(lastPlayedAt) >= _throttleInterval;
  }

  Future<void> _play(AudioPlayer player, AssetSource source) async {
    try {
      await player.stop();
      await player.play(source);
    } catch (_) {
      // Swallow playback failures to avoid crashing the app when audio output is unavailable.
    }
  }

  AssetSource _resolveMessageSource(String soundKey) {
    final normalizedKey = _normalizeSoundKey(soundKey);
    final assetName = 'sounds/$normalizedKey.wav';
    return AssetSource(assetName);
  }

  String _normalizeSoundKey(String soundKey) {
    final trimmed = soundKey.trim();
    if (trimmed.isEmpty) {
      return 'default1';
    }
    final lower = trimmed.toLowerCase();
    if (lower == 'default') {
      return 'default1';
    }
    if (lower.endsWith('.wav')) {
      return lower.substring(0, lower.length - 4);
    }
    return lower;
  }
}
