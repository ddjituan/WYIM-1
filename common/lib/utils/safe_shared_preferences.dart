import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sharedPrefsChannelErrorTag =
    'dev.flutter.pigeon.shared_preferences_android.SharedPreferencesApi.getAll';

Future<SharedPreferences> getSafeSharedPreferences({
  int retries = 3,
  Duration retryDelay = const Duration(milliseconds: 180),
}) async {
  Object? lastError;
  for (var attempt = 0; attempt <= retries; attempt++) {
    try {
      return await getSafeSharedPreferences();
    } on PlatformException catch (e) {
      lastError = e;
      final isAndroidChannelRace = Platform.isAndroid &&
          e.code == 'channel-error' &&
          (e.message?.contains(_sharedPrefsChannelErrorTag) ?? false);
      if (!isAndroidChannelRace || attempt == retries) {
        rethrow;
      }
      await Future<void>.delayed(retryDelay * (attempt + 1));
    }
  }

  throw StateError('Failed to get SharedPreferences: $lastError');
}
