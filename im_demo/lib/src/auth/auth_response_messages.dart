import 'package:common/error_code.dart';
import 'package:flutter/widgets.dart';
import 'package:im_demo/l10n/S.dart';
import 'package:netease_common_ui/base/default_language.dart';

/// 账号注册 responseCode 文案。
String registerResponseMessage(BuildContext context, int code) {
  final s = S.of(context);
  switch (code) {
    case 20001:
      return s.registerAccountLengthRule;
    case 20002:
      return s.registerAccountFormatRule;
    case 20003:
      return s.registerAccountExists;
    case 20004:
      return s.registerPasswordLengthRule;
    case 20005:
      return s.registerPasswordFormatRule;
    case 20006:
      return s.registerSafePasswordLengthRule;
    case 20007:
      return s.registerSafePasswordDuplicateRule;
    case 20008:
      return s.registerSafePasswordSequenceRule;
    case 20009:
      return s.registerNicknameLengthRule;
    case 20010:
      return s.registerInviteCodeFormatRule;
    case 20011:
      return s.registerSafePasswordFormatRule;
    case 20012:
      return s.passwordSameAsAccountRule;
    case 20013:
      return s.safePasswordSameAsAccountRule;
    case 20014:
      return s.safePasswordSameAsLoginPasswordRule;
    case 20090:
      return s.loginErrorDeviceDisabled;
    case 20091:
      return s.loginErrorIpDisabled;
    case 20092:
      return s.loginErrorClientTypeDisabled;
    case 20093:
      return s.loginErrorInternalIpRequired;
    case 20094:
      return s.loginErrorAccountClientForbidden;
    case 20095:
      return s.loginErrorVersionDeprecated;
    case 20096:
      return s.loginErrorNonInternalDevice;
    case 20099:
      return s.commonServiceExceptionShort;
    default:
      return ErrorCode.message(
        code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
  }
}

/// 忘记密码 responseCode 文案。
String forgotPasswordResponseMessage(BuildContext context, int code) {
  final s = S.of(context);
  switch (code) {
    case 20001:
      return s.forgotAccountNotExist;
    case 20002:
      return s.verifyErrorSafePasswordIncorrect;
    case 20003:
      return s.resetPasswordLengthRule;
    case 20004:
      return s.resetPasswordFormatRule;
    case 20005:
      return s.passwordSameAsAccountRule;
    case 20099:
      return s.commonServiceExceptionShort;
    default:
      return ErrorCode.message(
        code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
  }
}

/// 修改安全密码 responseCode 文案。
String changeSafePasswordResponseMessage(BuildContext context, int code) {
  final s = S.of(context);
  switch (code) {
    case 20001:
      return s.changeSafePasswordOldIncorrect;
    case 20002:
      return s.changeSafePasswordLengthRule;
    case 20003:
      return s.changeSafePasswordDuplicateRule;
    case 20004:
      return s.changeSafePasswordSequenceRule;
    case 20005:
      return s.changeSafePasswordFormatRule;
    case 20006:
      return s.newPasswordSameAsAccountRule;
    case 20007:
      return s.changeSafePasswordSameAsLoginPasswordRule;
    case 20099:
      return s.commonServiceExceptionShort;
    default:
      return ErrorCode.message(
        code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
  }
}

/// 修改登录密码 responseCode 文案。
String changeLoginPasswordResponseMessage(BuildContext context, int code) {
  final s = S.of(context);
  switch (code) {
    case 20001:
      return s.verifyErrorIllegalMethod;
    case 20002:
      return s.changePasswordOldIncorrect;
    case 20003:
      return s.resetPasswordLengthRule;
    case 20004:
      return s.resetPasswordFormatRule;
    case 20005:
      return s.verifyErrorSafePasswordIncorrect;
    case 20006:
      return s.newPasswordSameAsAccountRule;
    case 20099:
      return s.commonServiceExceptionShort;
    default:
      return ErrorCode.message(
        code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
  }
}
