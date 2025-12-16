import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class NotificationVibrator {
  NotificationVibrator._();

  static final NotificationVibrator instance = NotificationVibrator._();

  static const Duration _throttleInterval = Duration(seconds: 1);
  DateTime? _lastVibrateAt;

  Future<void> vibrate() async {
    if (kIsWeb) {
      return;
    }
    if (!(Platform.isAndroid || Platform.isIOS)) {
      return;
    }
    final now = DateTime.now();
    if (_lastVibrateAt != null &&
        now.difference(_lastVibrateAt!) < _throttleInterval) {
      return;
    }
    _lastVibrateAt = now;
    try {
      await HapticFeedback.lightImpact();
    } catch (_) {
      try {
        await HapticFeedback.vibrate();
      } catch (_) {}
    }
  }
}
