import 'dart:convert';

/// Lightweight runtime decode so release APKs avoid obvious UTF-8 literals in libapp.so.
class ObfuscatedString {
  static const int _seed = 0x5a;

  static String decode(List<int> data) {
    final out = List<int>.generate(
      data.length,
      (i) => data[i] ^ (_seed + (i % 17)),
    );
    return utf8.decode(out);
  }

  static List<int> encode(String value) {
    final bytes = utf8.encode(value);
    return List<int>.generate(
      bytes.length,
      (i) => bytes[i] ^ (_seed + (i % 17)),
    );
  }
}
