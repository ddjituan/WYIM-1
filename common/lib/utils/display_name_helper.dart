/// 昵称展示脱敏：当展示内容为账号，或昵称与账号相同时，脱敏显示。
class DisplayNameHelper {
  static const String _mask = '******';

  /// 账号脱敏：首字符 + 6个* + 尾字符。
  static String maskAccount(String account) {
    final text = account.trim();
    if (text.isEmpty) {
      return text;
    }
    if (text.length == 1) {
      return '${text[0]}$_mask${text[0]}';
    }
    return '${text[0]}$_mask${text[text.length - 1]}';
  }

  /// 解析用于展示的昵称。
  ///
  /// [displayName] 为待展示名称（可能已含备注/群昵称等）。
  /// [accountId] 为用户账号；为空时不脱敏。
  static String resolve({
    String? displayName,
    String? accountId,
  }) {
    final account = accountId?.trim() ?? '';
    final name = displayName?.trim() ?? '';
    if (account.isEmpty) {
      return name;
    }
    final effective = name.isNotEmpty ? name : account;
    if (effective == account) {
      return maskAccount(account);
    }
    return effective;
  }
}
