import 'dart:convert';

const String _baseAlphabet =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=';
const String _mixKey =
    '3zFY54G7BtDSmwPEVQfCcXo1RyWKTIMgbvLJOAhe62Z8uqU+H0/iknNpx9lrjads=';

final String _mixAlphabet = _mixKey.substring(0, _baseAlphabet.length);
final Map<String, String> _forwardShuffleMap = _buildForwardMap();
final Map<String, String> _reverseShuffleMap = _buildReverseMap();
final Map<String, int> _alphabetIndex = _buildAlphabetIndex();

Map<String, String> _buildForwardMap() {
  final baseChars = _baseAlphabet.split('');
  final mixChars = _mixAlphabet.split('');
  final map = <String, String>{};
  for (var i = 0; i < baseChars.length; i++) {
    map[baseChars[i]] = mixChars[i];
  }
  return map;
}

Map<String, String> _buildReverseMap() {
  final map = <String, String>{};
  for (var i = 0; i < _mixAlphabet.length; i++) {
    map[_mixAlphabet[i]] = _baseAlphabet[i];
  }
  return map;
}

Map<String, int> _buildAlphabetIndex() {
  final map = <String, int>{};
  for (var i = 0; i < _baseAlphabet.length; i++) {
    map[_baseAlphabet[i]] = i;
  }
  return map;
}

String _shuffle(String value) {
  final buffer = StringBuffer();
  for (final char in value.split('')) {
    buffer.write(_forwardShuffleMap[char] ?? char);
  }
  return buffer.toString();
}

String _unshuffle(String value) {
  final buffer = StringBuffer();
  for (final char in value.split('')) {
    buffer.write(_reverseShuffleMap[char] ?? char);
  }
  return buffer.toString();
}

class _CustomBase64 {
  const _CustomBase64();

  String encode(String input) {
    if (input.isEmpty) {
      return '';
    }

    final bytes = utf8.encode(input);
    final buffer = StringBuffer();
    var index = 0;
    while (index < bytes.length) {
      final int chr1 = bytes[index++];
      final bool hasChr2 = index < bytes.length;
      final int chr2 = hasChr2 ? bytes[index++] : 0;
      final bool hasChr3 = index < bytes.length;
      final int chr3 = hasChr3 ? bytes[index++] : 0;

      final int enc1 = chr1 >> 2;
      final int enc2 = ((chr1 & 3) << 4) | (chr2 >> 4);
      int enc3 = ((chr2 & 15) << 2) | (chr3 >> 6);
      int enc4 = chr3 & 63;

      if (!hasChr2) {
        enc3 = 64;
        enc4 = 64;
      } else if (!hasChr3) {
        enc4 = 64;
      }

      buffer
        ..write(_baseAlphabet[enc1])
        ..write(_baseAlphabet[enc2])
        ..write(_baseAlphabet[enc3])
        ..write(_baseAlphabet[enc4]);
    }
    return buffer.toString();
  }

  String decode(String input) {
    if (input.isEmpty) {
      return '';
    }

    final filtered = input
        .split('')
        .where((char) => _alphabetIndex.containsKey(char))
        .toList();

    while (filtered.length % 4 != 0) {
      filtered.add(_baseAlphabet[64]);
    }

    final output = <int>[];
    for (var i = 0; i < filtered.length; i += 4) {
      final int enc1 = _alphabetIndex[filtered[i]] ?? 0;
      final int enc2 = _alphabetIndex[filtered[i + 1]] ?? 0;
      final int enc3 = _alphabetIndex[filtered[i + 2]] ?? 64;
      final int enc4 = _alphabetIndex[filtered[i + 3]] ?? 64;

      final int chr1 = (enc1 << 2) | (enc2 >> 4);
      output.add(chr1);

      if (enc3 != 64) {
        final int chr2 = ((enc2 & 15) << 4) | (enc3 >> 2);
        output.add(chr2);
      }

      if (enc4 != 64) {
        final int chr3 = ((enc3 & 3) << 6) | enc4;
        output.add(chr3);
      }
    }

    return utf8.decode(output);
  }
}

class StringOffset {
  static const _CustomBase64 _codec = _CustomBase64();

  static String encode(String input) {
    if (input.isEmpty) {
      return '';
    }
    final encoded = _codec.encode(input);
    return _shuffle(encoded);
  }

  static String decode(String input) {
    if (input.isEmpty) {
      return '';
    }
    final unshuffled = _unshuffle(input);
    return _codec.decode(unshuffled);
  }
}
