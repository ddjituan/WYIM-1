import 'dart:convert';

import 'package:common/error_code.dart';
import 'package:common/global.dart';
import 'package:flutter/widgets.dart';
import 'package:nim_core_v2/nim_core.dart';

import 'auth_models.dart';
import 'auth_response_messages.dart';
import 'login_failure_silencer.dart';

Future<AuthResult> registerAccount(
  BuildContext context,
  String account,
  String password, [
  String? safePassword,
  String? nickname,
  String? inviteCode,
]) async {
  return LoginFailureSilencer.runSilenced(() async {
    NimCore.instance.loginService.loginExtensionProvider = (String _) async {
      final payload = <String, String>{
        'action': 'register',
        'username': account,
        'password': password,
        'safe_pwd': safePassword!,
        'nickname': nickname!,
        'app_name': Global.appName,
        'app_version': Global.appVersion,
        'app_bundle_id': Global.appBundleId,
        if (Global.useInviteCode && inviteCode != null && inviteCode.isNotEmpty)
          'invite_code': inviteCode,
      };
      return jsonEncode(payload);
    };

    try {
      final result = await NimCore.instance.loginService.login(
        'register',
        'register',
        NIMLoginOption(
          authType: NIMLoginAuthType.authTypeThirdParty,
          retryCount: 0,
        ),
      );

      ErrorCode.exitIfForceExit(result.code);

      return AuthResult(
        success: result.code == 20000,
        message: registerResponseMessage(context, result.code),
      );
    } finally {
      NimCore.instance.loginService.loginExtensionProvider = null;
      NimCore.instance.loginService.tokenProvider = null;
    }
  });
}

Future<AuthResult> resetPassword(
  BuildContext context,
  String account,
  String password, [
  String? safePassword,
  String? nickname,
]) async {
  return LoginFailureSilencer.runSilenced(() async {
    NimCore.instance.loginService.loginExtensionProvider = (String _) async {
      final payload = <String, String>{
        'action': 'forget_pwd',
        'username': account,
        'safe_pwd': safePassword!,
        'new_pwd': password,
        'app_name': Global.appName,
        'app_version': Global.appVersion,
        'app_bundle_id': Global.appBundleId,
      };
      return jsonEncode(payload);
    };

    try {
      final result = await NimCore.instance.loginService.login(
        'register',
        'register',
        NIMLoginOption(
          authType: NIMLoginAuthType.authTypeThirdParty,
          retryCount: 0,
        ),
      );

      ErrorCode.exitIfForceExit(result.code);

      return AuthResult(
        success: result.code == 20000,
        message: forgotPasswordResponseMessage(context, result.code),
      );
    } finally {
      NimCore.instance.loginService.loginExtensionProvider = null;
      NimCore.instance.loginService.tokenProvider = null;
    }
  });
}
