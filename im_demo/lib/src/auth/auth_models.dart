class AuthResult {
  const AuthResult(
      {required this.success, this.message, this.needToast = true});

  final bool success;
  final String? message;
  final bool needToast;

  factory AuthResult.success() => const AuthResult(success: true);

  factory AuthResult.failure(String message, {bool needToast = true}) =>
      AuthResult(
        success: false,
        message: message,
        needToast: needToast,
      );
}

typedef AuthSubmitCallback = Future<AuthResult> Function(
  String account,
  String password, [
  String? safePassword,
  String? nickname,
  String? inviteCode,
]);

typedef AuthSubmitWithRememberCallback = Future<AuthResult> Function(
  String account,
  String password,
  bool rememberPassword, [
  String? safePassword,
  String? nickname,
]);
