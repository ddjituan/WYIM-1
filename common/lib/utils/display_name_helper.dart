/// 昵称展示脱敏：仅在未读到昵称/备注时，对账号脱敏显示。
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

  /// 解析用于展示的名称。
  ///
  /// [displayName] 有值时直接返回原文；为空时对 [accountId] 脱敏。
  /// [accountId] 为空时不脱敏。
  static String resolve({
    String? displayName,
    String? accountId,
  }) {
    final account = accountId?.trim() ?? '';
    final name = displayName?.trim() ?? '';
    if (account.isEmpty) {
      return name;
    }
    if (name.isEmpty) {
      return maskAccount(account);
    }
    return name;
  }

  /// 从联系人信息解析展示名（备注 > 昵称 > 脱敏账号）。
  static String resolveFromContact({
    String? alias,
    String? nickname,
    String? accountId,
    bool useAlias = true,
  }) {
    if (useAlias && alias?.trim().isNotEmpty == true) {
      return alias!.trim();
    }
    if (nickname?.trim().isNotEmpty == true) {
      return nickname!.trim();
    }
    final account = accountId?.trim() ?? '';
    if (account.isEmpty) {
      return '';
    }
    return maskAccount(account);
  }

  /// 从群成员信息解析展示名（备注 > 群昵称 > 昵称 > 脱敏账号）。
  static String resolveFromTeamMember({
    String? alias,
    String? teamNick,
    String? nickname,
    String? accountId,
    bool useAlias = true,
    bool useTeamNick = true,
  }) {
    if (useAlias && alias?.trim().isNotEmpty == true) {
      return alias!.trim();
    }
    if (useTeamNick && teamNick?.trim().isNotEmpty == true) {
      return teamNick!.trim();
    }
    if (nickname?.trim().isNotEmpty == true) {
      return nickname!.trim();
    }
    final account = accountId?.trim() ?? '';
    if (account.isEmpty) {
      return '';
    }
    return maskAccount(account);
  }
}
