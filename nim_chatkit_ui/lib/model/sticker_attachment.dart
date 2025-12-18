import 'dart:convert';
import 'package:nim_core_v2/nim_core.dart';

class StickerAttachment {
  static const int type = 101;
  static const String _keyPath = 'path';
  static const String _keyName = 'name';
  static const String _keyType = 'type';
  static const String _keyData = 'data';

  final String path;
  final String name;

  StickerAttachment({required this.path, required this.name});

  static Map<String, dynamic> buildAttachment(String path, String name) {
    return {
      _keyType: type,
      _keyData: {
        _keyPath: path,
        _keyName: name,
      }
    };
  }

  static StickerAttachment? fromMessage(NIMMessage message) {
    if (message.messageType != NIMMessageType.custom) return null;

    dynamic attachment = message.attachment;
    if (attachment == null) return null;

    String? raw;
    try {
      // Accessing 'raw' dynamically as it might be on a subclass
      raw = attachment.raw;
    } catch (e) {
      // ignore
    }

    if (raw == null) return null;

    try {
      final Map<String, dynamic> json = jsonDecode(raw);
      if (json[_keyType] == type) {
        final data = json[_keyData];
        final keyPath = data[_keyPath];
        final keyName = data[_keyName];
        if (keyPath == null || keyPath.isEmpty) {
          return null;
        }
        if (keyName == null || keyName.isEmpty) {
          return null;
        }
        if (data != null && data is Map) {
          return StickerAttachment(
            path: data[_keyPath] ?? '',
            name: data[_keyName] ?? '',
          );
        }
      }
    } catch (e) {
      // ignore
    }
    return null;
  }
}
