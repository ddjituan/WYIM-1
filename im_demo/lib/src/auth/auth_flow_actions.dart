import 'dart:convert';

import 'package:common/error_code.dart';
import 'package:common/global.dart';
import 'package:flutter/widgets.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:netease_common_ui/base/default_language.dart';

import 'package:im_demo/l10n/S.dart';

import 'auth_models.dart';

Future<AuthResult> registerAccount(
  BuildContext context,
  String account,
  String password, [
  String? safePassword,
  String? nickname,
  String? inviteCode,
]) async {
  final s = S.of(context);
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

  final result = await NimCore.instance.loginService.login(
    'register',
    'register',
    NIMLoginOption(
      authType: NIMLoginAuthType.authTypeThirdParty,
      retryCount: 0,
    ),
  );

  ErrorCode.exitIfForceExit(result.code);

  String msg;
  switch (result.code) {
    case 20001:
      msg = s.registerAccountLengthRule;
      break;
    case 20002:
      msg = s.registerAccountFormatRule;
      break;
    case 20003:
      msg = s.registerAccountExists;
      break;
    case 20004:
      msg = s.registerPasswordLengthRule;
      break;
    case 20005:
      msg = s.registerPasswordFormatRule;
      break;
    case 20006:
      msg = s.registerSafePasswordDigitsRule;
      break;
    case 20007:
      msg = s.registerSafePasswordDuplicateRule;
      break;
    case 20008:
      msg = s.registerSafePasswordSequenceRule;
      break;
    case 20010:
      msg = s.registerInviteCodeFormatRule;
      break;
    case 20090:
      msg = s.loginErrorDeviceDisabled;
      break;
    case 20091:
      msg = s.loginErrorIpDisabled;
      break;
    case 20092:
      msg = s.loginErrorClientTypeDisabled;
      break;
    case 20093:
      msg = s.loginErrorInternalIpRequired;
      break;
    case 20094:
      msg = s.loginErrorAccountClientForbidden;
      break;
    case 20095:
      msg = s.loginErrorVersionDeprecated;
      break;
    case 20096:
      msg = s.loginErrorNonInternalDevice;
      break;
    case 20099:
      msg = s.commonServiceExceptionShort;
      break;
    default:
      msg = ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
  }

  return AuthResult(
    success: result.code == 20000,
    message: msg,
  );
}

Future<AuthResult> resetPassword(
  BuildContext context,
  String account,
  String password, [
  String? safePassword,
  String? nickname,
]) async {
  final s = S.of(context);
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

  final result = await NimCore.instance.loginService.login(
    'register',
    'register',
    NIMLoginOption(
      authType: NIMLoginAuthType.authTypeThirdParty,
      retryCount: 0,
    ),
  );

  ErrorCode.exitIfForceExit(result.code);

  String msg;
  switch (result.code) {
    case 20001:
      msg = s.verifyErrorUserNotExist;
      break;
    case 20002:
      msg = s.verifyErrorSafePasswordIncorrect;
      break;
    case 20003:
      msg = s.resetPasswordLengthRule;
      break;
    case 20004:
      msg = s.resetPasswordFormatRule;
      break;
    case 20099:
      msg = s.commonServiceExceptionShort;
      break;
    default:
      msg = ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
  }

  return AuthResult(
    success: result.code == 20000,
    message: msg,
  );
}
