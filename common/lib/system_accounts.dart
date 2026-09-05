import 'dart:convert';

import 'package:nim_core_v2/nim_core.dart';

/// 系统账号：用于服务端下发数据，客户端全局隐藏其消息与会话。
abstract final class SystemAccounts {
  SystemAccounts._();

  static const String register = 'register';

  static const Set<String> _registerPayloadActions = {
    'get_balance_logs',
  };

  static bool isRegisterAccount(String? accountId) {
    if (accountId == null || accountId.isEmpty) {
      return false;
    }
    return accountId.toLowerCase() == register;
  }

  static bool shouldHideMessage(NIMMessage message) {
    return shouldSuppressUserNotification(message);
  }

  /// 不向用户展示（通知、会话列表、聊天页等），但消息仍需入库供业务读取。
  static bool shouldSuppressUserNotification(
    NIMMessage message, {
    String? nick,
  }) {
    if (isRegisterAccount(nick)) {
      return true;
    }
    if (isRegisterAccount(message.senderId)) {
      return true;
    }
    if (message.conversationType == NIMConversationType.p2p) {
      final targetId = _parseConversationTargetId(message.conversationId);
      if (isRegisterAccount(targetId)) {
        return true;
      }
    }
    return _isRegisterSystemPayload(message);
  }

  static String? _parseConversationTargetId(String? conversationId) {
    if (conversationId == null || conversationId.isEmpty) {
      return null;
    }
    final parts = conversationId.split('|');
    if (parts.length == 3 && parts[0].isNotEmpty && parts[2].isNotEmpty) {
      return parts[2];
    }
    return null;
  }

  static bool _isRegisterSystemPayload(NIMMessage message) {
    final raw = _readMessageRaw(message);
    if (raw == null || raw.trim().isEmpty) {
      return false;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final action = decoded['action']?.toString();
        if (action != null && _registerPayloadActions.contains(action)) {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  static String? _readMessageRaw(NIMMessage message) {
    if (message.messageType == NIMMessageType.text) {
      return message.text;
    }
    try {
      return message.attachment?.raw;
    } catch (_) {
      return null;
    }
  }
}
