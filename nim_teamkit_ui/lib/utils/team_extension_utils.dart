import 'dart:convert';

import 'package:common/common.dart';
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

String resolveTeamTopMessageStorageKey(Map<String, dynamic> map) {
  if (map.containsKey(kTeamTopMessageKey)) {
    return kTeamTopMessageKey;
  }
  if (map.containsKey(kTeamTopMessageAltKey)) {
    return kTeamTopMessageAltKey;
  }
  return kTeamTopMessageKey;
}

Map<String, dynamic>? readTeamTopMessageMap(String? extension) {
  final map = _decodeExtension(extension);
  if (map == null) {
    return null;
  }
  final primary = map[kTeamTopMessageKey];
  if (primary is Map) {
    return Map<String, dynamic>.from(primary);
  }
  final legacy = map[kTeamTopMessageAltKey];
  if (legacy is Map) {
    return Map<String, dynamic>.from(legacy);
  }
  return null;
}

bool teamExtensionHasSensitiveWords(String? extension) {
  final raw = readTeamExtensionString(extension, kTeamExtensionSensitiveWords);
  return raw?.trim().isNotEmpty == true;
}

List<String> parseSensitiveWordsFromExtension(String? extension) {
  final raw =
      readTeamExtensionString(extension, kTeamExtensionSensitiveWords)?.trim() ??
          '';
  if (raw.isEmpty) {
    return const [];
  }
  return raw
      .split(RegExp(r'[\r\n]+'))
      .map((word) => word.trim())
      .where((word) => word.isNotEmpty)
      .toList();
}

int? teamTopMessagePreviewCharLength(String? extension) {
  final topMap = readTeamTopMessageMap(extension);
  if (topMap == null) {
    return null;
  }
  final operation = topMap['operation'];
  if (operation is num && operation.toInt() == 1) {
    return null;
  }
  final content = topMap['previewContent']?.toString() ?? '';
  if (content.isEmpty) {
    return null;
  }
  return content.length;
}

bool shouldOmitTeamTopMessageExtensionWrite({
  required String? extension,
  required int operation,
  required String previewContent,
}) {
  if (operation != 0) {
    return false;
  }
  if (!teamExtensionHasSensitiveWords(extension)) {
    return false;
  }
  return previewContent.length >
      kTeamTopMessagePreviewMaxCharsWithSensitiveWords;
}

String removeTeamTopMessageFromExtension(String? origin) {
  final map = _decodeExtension(origin) ?? <String, dynamic>{};
  map.remove(kTeamTopMessageKey);
  map.remove(kTeamTopMessageAltKey);
  final lastOpt = map[kTeamLastOptKey]?.toString();
  if (lastOpt == kTeamTopMessageKey || lastOpt == kTeamTopMessageAltKey) {
    map.remove(kTeamLastOptKey);
  }
  return json.encode(map);
}

String writeTeamSensitiveWords(String? origin, String content) {
  var working = origin;
  final trimmed = content.trim();
  if (trimmed.isNotEmpty) {
    final previewLen = teamTopMessagePreviewCharLength(working);
    if (previewLen != null &&
        previewLen > kTeamTopMessagePreviewMaxCharsWithSensitiveWords) {
      working = removeTeamTopMessageFromExtension(working);
    }
  }
  return writeTeamExtensionValue(
    working,
    kTeamExtensionSensitiveWords,
    trimmed.isEmpty ? null : trimmed,
  );
}

Map<String, dynamic> buildTeamTopMessagePayload({
  required String? idClient,
  required String? from,
  required String? receiverId,
  required String? to,
  required String? idServer,
  required int time,
  required int operation,
  required String previewContent,
}) {
  return <String, dynamic>{
    'idClient': idClient,
    'from': from,
    'receiverId': receiverId,
    'to': to,
    'idServer': idServer,
    'time': time,
    'operation': operation,
    'previewContent': previewContent,
  };
}

String mergeTeamTopMessageIntoExtension(
  String? origin, {
  required Map<String, dynamic> payload,
}) {
  final map = _decodeExtension(origin) ?? <String, dynamic>{};
  final key = resolveTeamTopMessageStorageKey(map);
  map[key] = payload;
  map[kTeamLastOptKey] = key;
  return json.encode(map);
}
