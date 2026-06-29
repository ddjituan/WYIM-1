import 'package:flutter/material.dart';
import 'package:im_demo/l10n/S.dart';

class AuthValidators {
  static final RegExp _accountPattern =
      RegExp(r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z0-9]{6,20}$');
  static final RegExp _passwordPattern =
      RegExp(r'^(?=.*[A-Za-z])(?=.*\d).{8,20}$');

  static String? validateAccount(BuildContext context, String? value,
      {bool allowEmpty = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return allowEmpty ? null : S.of(context).loginAccountRule;
    }
    if (!_accountPattern.hasMatch(text)) {
      return S.of(context).loginAccountRule;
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

  static String? validatePassword(BuildContext context, String? value,
      {bool allowEmpty = false}) {
    final text = value ?? '';
    if (text.isEmpty) {
      return allowEmpty ? null : S.of(context).loginPasswordRule;
    }
    if (!_passwordPattern.hasMatch(text)) {
      return S.of(context).loginPasswordRule;
    }
    return null;
  }

  static bool isAccountValid(BuildContext context, String? value) =>
      validateAccount(context, value, allowEmpty: false) == null;

  static bool isPasswordValid(BuildContext context, String? value) =>
      validatePassword(context, value, allowEmpty: false) == null;
}
