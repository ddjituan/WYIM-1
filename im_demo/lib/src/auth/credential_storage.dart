import 'package:shared_preferences/shared_preferences.dart';

import 'auto_login_storage.dart';

class CredentialStorage {
  CredentialStorage._();

  static const String _rememberKey = 'auth_remember_password';
  static const String _accountKey = 'auth_saved_account';
  static const String _passwordKey = 'auth_saved_password';

  /// 清理本地保存的登录凭证和密码信息。
  /// 可选传入账号以便保留账号并清空密码。
  static Future<void> clearSavedPasswords({String? account}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberKey, false);
    if (account == null) {
      await prefs.remove(_accountKey);
    } else {
      await prefs.setString(_accountKey, account);
    }
    await prefs.remove(_passwordKey);
    if (account == null) {
      await AutoLoginStorage.clear();
    } else {
      await AutoLoginStorage.saveAccountOnly(account);
    }
  }
}
