class AuthResult {
  const AuthResult({required this.success, this.message});

  final bool success;
  final String? message;

  factory AuthResult.success() => const AuthResult(success: true);

  factory AuthResult.failure(String message) => AuthResult(
        success: false,
        message: message,
      );
}

typedef AuthSubmitCallback = Future<AuthResult> Function(
  String account,
  String password, [
  String? safePassword,
  String? nickname,
]);

typedef AuthSubmitWithRememberCallback = Future<AuthResult> Function(
  String account,
  String password,
  bool rememberPassword, [
  String? safePassword,
  String? nickname,
]);
