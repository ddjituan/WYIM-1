class LoginFailureSilencer {
  LoginFailureSilencer._();

  static int _depth = 0;

  static bool get isActive => _depth > 0;

  static Future<T> runSilenced<T>(Future<T> Function() action) async {
    _depth++;
    try {
      return await action();
    } finally {
      _depth--;
      if (_depth < 0) {
        _depth = 0;
      }
    }
  }
}
