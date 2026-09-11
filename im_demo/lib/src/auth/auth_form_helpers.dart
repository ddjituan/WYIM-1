import 'dart:async';

/// 表单输入防抖，避免每个字符都触发整页校验。
class AuthFormDebouncer {
  AuthFormDebouncer({this.delay = const Duration(milliseconds: 280)});

  final Duration delay;
  Timer? _timer;

  void run(void Function() action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void cancel() => _timer?.cancel();

  void dispose() => _timer?.cancel();
}

/// 轻量判断「是否可点提交」，不做正则/本地化，仅用于输入过程中的按钮状态。
class AuthFormReadiness {
  static bool register({
    required String account,
    required String password,
    required String safePassword,
    required String nickname,
    required bool needInviteCode,
    required String inviteCode,
    required bool agreed,
  }) {
    if (!agreed) {
      return false;
    }
    final trimmedAccount = account.trim();
    if (trimmedAccount.length < 6 || trimmedAccount.length > 20) {
      return false;
    }
    if (password.length < 8 || password.length > 20) {
      return false;
    }
    if (safePassword.length != 8) {
      return false;
    }
    if (nickname.trim().isEmpty) {
      return false;
    }
    if (needInviteCode && inviteCode.trim().isEmpty) {
      return false;
    }
    return true;
  }

  static bool forgotPassword({
    required String account,
    required String safePassword,
    required String password,
    required String confirm,
  }) {
    final trimmedAccount = account.trim();
    if (trimmedAccount.length < 6 || trimmedAccount.length > 20) {
      return false;
    }
    if (safePassword.length != 8) {
      return false;
    }
    if (password.length < 8 || password.length > 20) {
      return false;
    }
    if (confirm.isEmpty || confirm != password) {
      return false;
    }
    return true;
  }

  static bool passwordPair({
    required String first,
    required String confirm,
    int minLength = 8,
    int? exactLength,
  }) {
    if (exactLength != null) {
      if (first.length != exactLength || confirm.length != exactLength) {
        return false;
      }
    } else if (first.length < minLength) {
      return false;
    }
    return confirm.isNotEmpty && confirm == first;
  }

  static bool safePasswordChange({
    required String oldPassword,
    required String newPassword,
    required String confirm,
  }) {
    if (oldPassword.isEmpty) {
      return false;
    }
    if (newPassword.length != 8 || confirm.length != 8) {
      return false;
    }
    return confirm == newPassword && newPassword != oldPassword;
  }

  static bool changeLoginPasswordBySafe({
    required String safePassword,
    required String newPassword,
    required String confirm,
  }) {
    if (safePassword.length != 8) {
      return false;
    }
    return passwordPair(first: newPassword, confirm: confirm);
  }

  static bool changeLoginPasswordByOld({
    required String oldPassword,
    required String newPassword,
    required String confirm,
  }) {
    if (oldPassword.isEmpty) {
      return false;
    }
    return passwordPair(first: newPassword, confirm: confirm);
  }
}
