import 'dart:convert';

import 'package:nim_chatkit/model/team_models.dart';

Map<String, dynamic>? _decodeExtension(String? extension) {
  if (extension == null || extension.isEmpty) {
    return null;
  }
  try {
    final decoded = json.decode(extension);
    if (decoded is Map) {
      return decoded.cast<String, dynamic>();
    }
  } catch (_) {
    // ignore malformed extension content
  }
  return null;
}

bool readTeamExtensionFlag(String? extension, String key) {
  final map = _decodeExtension(extension);
  if (map == null) {
    return false;
  }
  final value = map[key];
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

int? readTeamExtensionInt(String? extension, String key) {
  final map = _decodeExtension(extension);
  if (map == null) {
    return null;
  }
  final value = map[key];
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

String? readTeamExtensionString(String? extension, String key) {
  final map = _decodeExtension(extension);
  if (map == null) {
    return null;
  }
  final value = map[key];
  if (value is String) {
    return value;
  }
  if (value != null) {
    return value.toString();
  }
  return null;
}

String writeTeamExtensionFlag(String? origin, String key, bool enabled) {
  final Map<String, dynamic> map =
      _decodeExtension(origin) ?? <String, dynamic>{};

  if (enabled) {
    map[key] = true;
  } else {
    map.remove(key);
  }
  map[lastOption] = key;
  return json.encode(map);
}

String writeTeamExtensionValue(String? origin, String key, dynamic value) {
  final Map<String, dynamic> map =
      _decodeExtension(origin) ?? <String, dynamic>{};

  if (value == null) {
    map.remove(key);
  } else {
    map[key] = value;
  }
  map[lastOption] = key;
  return json.encode(map);
}
