import 'dart:convert';

import 'package:nim_chatkit/utils/preference_utils.dart';

class TeamAnnouncePopupHelper {
  static const String _popupEnabledKey = 'yxAnnouncePopupRemind';
  static const String _popupTimestampKey = 'yxAnnouncePopupTimestamp';
  static const String _storagePrefix = 'team_announce_popup_ts_';

  static Map<String, dynamic>? _decodeExtension(String? extension) {
    if (extension == null || extension.isEmpty) {
      return null;
    }
    try {
      final decoded = json.decode(extension);
      if (decoded is Map) {
        return decoded.cast<String, dynamic>();
      }
    } catch (_) {
      // ignore invalid json content
    }
    return null;
  }

  static bool isPopupEnabled(String? extension) {
    final map = _decodeExtension(extension);
    if (map == null) {
      return false;
    }
    final value = map[_popupEnabledKey];
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      final normalized = value.toLowerCase();
      return normalized == 'true' || normalized == '1';
    }
    return false;
  }

  static int? serverTimestamp(String? extension) {
    final map = _decodeExtension(extension);
    if (map == null) {
      return null;
    }
    final value = map[_popupTimestampKey];
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  static Future<int> getCachedTimestamp(String teamId) {
    return PreferenceUtils.getInt(_storagePrefix + teamId, 0);
  }

  static Future<void> cacheTimestamp(String teamId, int timestamp) {
    return PreferenceUtils.saveInt(_storagePrefix + teamId, timestamp);
  }
}
