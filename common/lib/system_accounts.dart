import 'package:nim_core_v2/nim_core.dart';

/// 系统账号：用于服务端下发数据，客户端全局隐藏其消息与会话。
abstract final class SystemAccounts {
  SystemAccounts._();

  static const String register = 'register';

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
  static bool shouldSuppressUserNotification(NIMMessage message) {
    return isRegisterAccount(message.senderId);
  }
}
