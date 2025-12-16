class AuthValidators {
  static final RegExp _accountPattern = RegExp(r'^[A-Za-z0-9]{6,20}$');
  static final RegExp _passwordPattern =
      RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{8,20}$');

  static String? validateAccount(String? value, {bool allowEmpty = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return allowEmpty ? null : '*账号为6-20位,字母与数字组合';
    }
    if (!_accountPattern.hasMatch(text)) {
      return '*账号为6-20位,字母与数字组合';
    }
    return null;
  }

  static String? validatePassword(String? value, {bool allowEmpty = false}) {
    final text = value ?? '';
    if (text.isEmpty) {
      return allowEmpty ? null : '*密码为8-20位,须包含字母及数字';
    }
    if (!_passwordPattern.hasMatch(text)) {
      return '*密码为8-20位,须包含字母及数字';
    }
    return null;
  }

  static bool isAccountValid(String? value) =>
      validateAccount(value, allowEmpty: false) == null;

  static bool isPasswordValid(String? value) =>
      validatePassword(value, allowEmpty: false) == null;
}
