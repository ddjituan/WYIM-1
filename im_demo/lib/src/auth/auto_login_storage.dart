import 'package:shared_preferences/shared_preferences.dart';

class AutoLoginCredentials {
  const AutoLoginCredentials({required this.account, required this.password});

  final String account;
  final String password;
}

class AutoLoginStorage {
  static const String _enabledKey = 'im_demo_auto_login_enabled';
  static const String _accountKey = 'im_demo_auto_login_account';
  static const String _passwordKey = 'im_demo_auto_login_password';

  static Future<void> save(String account, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, true);
    await prefs.setString(_accountKey, account);
    await prefs.setString(_passwordKey, password);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_enabledKey);
    await prefs.remove(_accountKey);
    await prefs.remove(_passwordKey);
  }

  static Future<AutoLoginCredentials?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_enabledKey) ?? false;
    if (!enabled) {
      return null;
    }
    final account = prefs.getString(_accountKey);
    final password = prefs.getString(_passwordKey);
    if (account == null || password == null) {
      return null;
    }
    return AutoLoginCredentials(account: account, password: password);
  }
}
