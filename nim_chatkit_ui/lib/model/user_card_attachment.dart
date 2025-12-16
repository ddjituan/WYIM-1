import 'dart:convert';
import 'package:nim_core_v2/nim_core.dart';

class UserCardAttachment {
  static const int type = 102;
  static const String _keyType = 'type';
  static const String _keyData = 'data';
  static const String _keyAvatar = 'avatar';
  static const String _keyName = 'name';
  static const String _keyId = 'id';

  final String avatar;
  final String name;
  final String id;

  UserCardAttachment(
      {required this.avatar, required this.name, required this.id});

  static Map<String, dynamic> buildAttachment(
      String avatar, String name, String id) {
    return {
      _keyType: type,
      _keyData: {
        _keyAvatar: avatar,
        _keyName: name,
        _keyId: id,
      }
    };
  }

  static UserCardAttachment? fromMessage(NIMMessage message) {
    if (message.messageType != NIMMessageType.custom) return null;

    dynamic attachment = message.attachment;
    if (attachment == null) return null;

    String? raw;
    try {
      raw = attachment.raw;
    } catch (e) {
      // ignore
    }

    if (raw == null) return null;

    try {
      final Map<String, dynamic> json = jsonDecode(raw);
      if (json[_keyType] == type) {
        final data = json[_keyData];
        if (data != null && data is Map) {
          return UserCardAttachment(
            avatar: data[_keyAvatar] ?? '',
            name: data[_keyName] ?? '',
            id: data[_keyId] ?? '',
          );
        }
      }
    } catch (e) {
      // ignore
    }
    return null;
  }
}
