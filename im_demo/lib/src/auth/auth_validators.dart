import 'package:flutter/material.dart';
import 'package:im_demo/l10n/S.dart';

class AuthValidators {
  static final RegExp _accountPattern =
      RegExp(r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z0-9]{6,20}$');
  static final RegExp _passwordLegacyPattern =
      RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{8,20}$');
  static final RegExp _passwordPattern =
      RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).{8,20}$');
  static final RegExp _safePasswordPattern =
      RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).{8,20}$');
  static final RegExp _safePasswordLengthPattern = RegExp(r'^.{8,20}$');

  static bool _isAllSameCharacters(String text) {
    if (text.isEmpty) {
      return false;
    }
    final first = text[0];
    for (var i = 1; i < text.length; i++) {
      if (text[i] != first) {
        return false;
      }
    }
    return true;
  }

  static bool _isConsecutiveCharacters(String text) {
    if (text.length < 2) {
      return false;
    }
    var ascending = true;
    var descending = true;
    for (var i = 1; i < text.length; i++) {
      final diff = text.codeUnitAt(i) - text.codeUnitAt(i - 1);
      if (diff != 1) {
        ascending = false;
      }
      if (diff != -1) {
        descending = false;
      }
    }
    return ascending || descending;
  }

  static String? validateAccount(
    BuildContext context,
    String? value, {
    bool allowEmpty = false,
    String? safePassword,
  }) {
    final text = value?.trim() ?? '';
    final s = S.of(context);
    if (text.isEmpty) {
      return allowEmpty ? null : s.registerAccountLengthRule;
    }
    if (text.length < 6 || text.length > 20) {
      return s.registerAccountLengthRule;
    }
    if (!_accountPattern.hasMatch(text)) {
      return s.registerAccountFormatRule;
    }
    final safePwd = safePassword ?? '';
    if (safePwd.isNotEmpty && text.contains(safePwd)) {
      return s.accountContainsSafePasswordRule;
    }
    return null;
  }

  static String? validateInviteCode(BuildContext context, String? value,
      {bool allowEmpty = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return allowEmpty ? null : S.of(context).registerInviteCodeRule;
    }
    if (!_accountPattern.hasMatch(text)) {
      return S.of(context).registerInviteCodeRule;
    }
    return null;
  }

  static String? validateNickname(
    BuildContext context,
    String? value, {
    bool allowEmpty = false,
  }) {
    final text = value?.trim() ?? '';
    final s = S.of(context);
    if (text.isEmpty) {
      return allowEmpty ? null : s.registerNicknameLengthRule;
    }
    if (text.length < 1 || text.length > 64) {
      return s.registerNicknameLengthRule;
    }
    return null;
  }

  /// 登录、原密码等场景：兼容旧规则（8-20位，包含字母与数字）。
  static String? validatePasswordLegacy(
    BuildContext context,
    String? value, {
    bool allowEmpty = false,
  }) {
    final text = value ?? '';
    if (text.isEmpty) {
      return allowEmpty ? null : S.of(context).loginPasswordRule;
    }
    if (!_passwordLegacyPattern.hasMatch(text)) {
      return S.of(context).loginPasswordRule;
    }
    return null;
  }

  /// 登录密码（注册）或新密码（忘记密码/修改密码）校验。
  static String? validatePassword(
    BuildContext context,
    String? value, {
    bool allowEmpty = false,
    String? account,
    bool forNewPassword = false,
  }) {
    final text = value ?? '';
    final s = S.of(context);
    final lengthRule =
        forNewPassword ? s.resetPasswordLengthRule : s.registerPasswordLengthRule;
    final formatRule =
        forNewPassword ? s.resetPasswordFormatRule : s.registerPasswordFormatRule;
    final sameAccountRule = forNewPassword
        ? s.newPasswordSameAsAccountRule
        : s.passwordSameAsAccountRule;

    if (text.isEmpty) {
      return allowEmpty ? null : lengthRule;
    }
    if (text.length < 8 || text.length > 20) {
      return lengthRule;
    }
    if (!_passwordPattern.hasMatch(text)) {
      return formatRule;
    }
    final accountText = account?.trim() ?? '';
    if (accountText.isNotEmpty && text == accountText) {
      return sameAccountRule;
    }
    return null;
  }

  /// 注册安全密码校验。
  static String? validateSafePassword(
    BuildContext context,
    String? value, {
    bool allowEmpty = false,
    String? account,
    String? loginPassword,
  }) {
    final text = value ?? '';
    final s = S.of(context);
    if (text.isEmpty) {
      return allowEmpty ? null : s.registerSafePasswordLengthRule;
    }
    if (text.length < 8 || text.length > 20) {
      return s.registerSafePasswordLengthRule;
    }
    if (_isAllSameCharacters(text)) {
      return s.registerSafePasswordDuplicateRule;
    }
    if (_isConsecutiveCharacters(text)) {
      return s.registerSafePasswordSequenceRule;
    }
    if (!_safePasswordPattern.hasMatch(text)) {
      return s.registerSafePasswordFormatRule;
    }
    final accountText = account?.trim() ?? '';
    if (accountText.isNotEmpty && text == accountText) {
      return s.safePasswordSameAsAccountRule;
    }
    final loginPwd = loginPassword ?? '';
    if (loginPwd.isNotEmpty && text == loginPwd) {
      return s.safePasswordSameAsLoginPasswordRule;
    }
    return null;
  }

  /// 修改安全密码时的新密码校验。
  static String? validateChangeSafePassword(
    BuildContext context,
    String? value, {
    bool allowEmpty = false,
    String? account,
    String? loginPassword,
  }) {
    final text = value ?? '';
    final s = S.of(context);
    if (text.isEmpty) {
      return allowEmpty ? null : s.changeSafePasswordLengthRule;
    }
    if (text.length < 8 || text.length > 20) {
      return s.changeSafePasswordLengthRule;
    }
    if (_isAllSameCharacters(text)) {
      return s.changeSafePasswordDuplicateRule;
    }
    if (_isConsecutiveCharacters(text)) {
      return s.changeSafePasswordSequenceRule;
    }
    if (!_safePasswordPattern.hasMatch(text)) {
      return s.changeSafePasswordFormatRule;
    }
    final accountText = account?.trim() ?? '';
    if (accountText.isNotEmpty && text == accountText) {
      return s.newPasswordSameAsAccountRule;
    }
    final loginPwd = loginPassword ?? '';
    if (loginPwd.isNotEmpty && text == loginPwd) {
      return s.changeSafePasswordSameAsLoginPasswordRule;
    }
    return null;
  }

  /// 验证/找回密码等场景：仅校验安全密码长度为 8-20 位，兼容旧安全密码。
  static String? validateSafePasswordLegacy(
    BuildContext context,
    String? value, {
    bool allowEmpty = false,
    String? requiredMessage,
  }) {
    final text = value ?? '';
    if (text.isEmpty) {
      return allowEmpty
          ? null
          : (requiredMessage ?? S.of(context).safePasswordErrorRequired);
    }
    if (!_safePasswordLengthPattern.hasMatch(text)) {
      return S.of(context).registerSafePasswordLengthRule;
    }
    return null;
  }

  static bool isAccountValid(
    BuildContext context,
    String? value, {
    String? safePassword,
  }) =>
      validateAccount(
        context,
        value,
        allowEmpty: false,
        safePassword: safePassword,
      ) ==
      null;

  static bool isPasswordLegacyValid(BuildContext context, String? value) =>
      validatePasswordLegacy(context, value, allowEmpty: false) == null;

  static bool isPasswordValid(
    BuildContext context,
    String? value, {
    String? account,
    bool forNewPassword = false,
  }) =>
      validatePassword(
        context,
        value,
        allowEmpty: false,
        account: account,
        forNewPassword: forNewPassword,
      ) ==
      null;

  static bool isSafePasswordValid(
    BuildContext context,
    String? value, {
    String? account,
    String? loginPassword,
  }) =>
      validateSafePassword(
        context,
        value,
        allowEmpty: false,
        account: account,
        loginPassword: loginPassword,
      ) ==
      null;

  static bool isSafePasswordLegacyValid(BuildContext context, String? value) =>
      validateSafePasswordLegacy(context, value, allowEmpty: false) == null;
}
