import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AutoLoginCredentials {
  const AutoLoginCredentials({
    required this.account,
    required this.password,
    this.rememberPassword = true,
  });

  final String account;
  final String password;
  final bool rememberPassword;
}

class AutoLoginStorage {
  static const String _enabledKey = 'im_demo_auto_login_enabled';
  static const String _accountKey = 'im_demo_auto_login_account';
  static const String _passwordKey = 'im_demo_auto_login_password';
  static const String _rememberPasswordKey =
      'im_demo_auto_login_remember_password';

  static AutoLoginCredentials? _readCredentials(SharedPreferences prefs) {
    final account = prefs.getString(_accountKey);
    if (account == null) {
      return null;
    }
    final password = prefs.getString(_passwordKey) ?? '';
    final rememberPassword = prefs.getBool(_rememberPasswordKey) ?? true;
    return AutoLoginCredentials(
      account: account,
      password: password,
      rememberPassword: rememberPassword,
    );
  }

  static Future<void> save(
    String account,
    String password, {
    bool rememberPassword = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, true);
    await prefs.setString(_accountKey, account);
    await prefs.setString(_passwordKey, password);
    await prefs.setBool(_rememberPasswordKey, rememberPassword);
  }

  static Future<void> saveAccountOnly(String account) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, false);
    await prefs.setString(_accountKey, account);
    await prefs.remove(_passwordKey);
    await prefs.setBool(_rememberPasswordKey, false);
  }

  static Future<void> disableAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, false);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_enabledKey);
    await prefs.remove(_accountKey);
    await prefs.remove(_passwordKey);
    await prefs.remove(_rememberPasswordKey);
  }

  static Future<AutoLoginCredentials?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_enabledKey) ?? false;
    if (!enabled) {
      return null;
    }
    return _readCredentials(prefs);
  }

  static Future<AutoLoginCredentials?> loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final credentials = _readCredentials(prefs);
    if (credentials == null) {
      return null;
    }
    if (!credentials.rememberPassword) {
      return AutoLoginCredentials(
        account: credentials.account,
        password: '',
        rememberPassword: false,
      );
    }
    return credentials;
  }
}
