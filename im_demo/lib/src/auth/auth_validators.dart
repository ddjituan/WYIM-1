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

  static String? validateAccount(
    BuildContext context,
    String? value, {
    bool allowEmpty = false,
    String? safePassword,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return allowEmpty ? null : S.of(context).loginAccountRule;
    }
    if (!_accountPattern.hasMatch(text)) {
      return S.of(context).loginAccountRule;
    }
    final safePwd = safePassword ?? '';
    if (safePwd.isNotEmpty && text.contains(safePwd)) {
      return S.of(context).accountContainsSafePasswordRule;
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

  /// 新密码：8-20位，须包含大小写字母与数字，且不能与账号相同。
  static String? validatePassword(
    BuildContext context,
    String? value, {
    bool allowEmpty = false,
    String? account,
  }) {
    final text = value ?? '';
    if (text.isEmpty) {
      return allowEmpty ? null : S.of(context).newPasswordRule;
    }
    if (!_passwordPattern.hasMatch(text)) {
      return S.of(context).newPasswordRule;
    }
    final accountText = account?.trim() ?? '';
    if (accountText.isNotEmpty && text == accountText) {
      return S.of(context).passwordSameAsAccountRule;
    }
    return null;
  }

  /// 新安全密码：8-20位，须包含大小写字母与数字。
  static String? validateSafePassword(
    BuildContext context,
    String? value, {
    bool allowEmpty = false,
  }) {
    final text = value ?? '';
    if (text.isEmpty) {
      return allowEmpty ? null : S.of(context).newSafePasswordRule;
    }
    if (!_safePasswordPattern.hasMatch(text)) {
      return S.of(context).newSafePasswordRule;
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
      return S.of(context).safePasswordLengthRule;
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
  }) =>
      validatePassword(
        context,
        value,
        allowEmpty: false,
        account: account,
      ) ==
      null;

  static bool isSafePasswordValid(BuildContext context, String? value) =>
      validateSafePassword(context, value, allowEmpty: false) == null;

  static bool isSafePasswordLegacyValid(BuildContext context, String? value) =>
      validateSafePasswordLegacy(context, value, allowEmpty: false) == null;
}
