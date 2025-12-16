import 'package:shared_preferences/shared_preferences.dart';

import 'auto_login_storage.dart';

class CredentialStorage {
  CredentialStorage._();

  static const String _rememberKey = 'auth_remember_password';
  static const String _accountKey = 'auth_saved_account';
  static const String _passwordKey = 'auth_saved_password';

  /// 清理本地保存的登录凭证和密码信息。
  static Future<void> clearSavedPasswords() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberKey, false);
    await prefs.remove(_accountKey);
    await prefs.remove(_passwordKey);
    await AutoLoginStorage.clear();
  }
}
