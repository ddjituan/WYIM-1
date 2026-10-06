import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_core_v2/nim_core.dart';

import 'package:laicai_chat/l10n/S.dart';
import 'package:laicai_chat/src/auth/auto_login_storage.dart';
import 'package:laicai_chat/src/auth/login_failure_silencer.dart';
import 'package:laicai_chat/src/auth/verify_way_page.dart';
import 'package:netease_common_ui/base/default_language.dart';

import 'quick_account_model.dart';
import 'quick_account_storage.dart';

class LoginAttemptResult {
  const LoginAttemptResult({required this.success, this.message});
  final bool success;
  final String? message;
}

class SwitchAccountResult {
  const SwitchAccountResult(
      {this.account, this.errorMessage, this.needsPassword = false});
  final QuickAccount? account;
  final String? errorMessage;
  final bool needsPassword;

  bool get isSuccess => account != null;
}

class SwitchAccountManager {
  static const int _manualLoginMaxAttempts = 3;
  static const int _unifiedTimeoutCode = 191005;
  static const Set<int> _manualRetryCodes = {
    463,
    500,
    503,
    399,
    398,
    202,
    203,
    201,
    _unifiedTimeoutCode,
  };

  SwitchAccountManager(this.context);

  final BuildContext context;
  final IMLoginService _loginService = getIt<IMLoginService>();
  bool _isLoggingIn = false;
  bool _forceNextLogin = false;
  static const Duration _logoutSettleTimeout = Duration(seconds: 2);

  Future<QuickAccount?> loginAndCache(
    String account,
    String password, {
    bool rememberPassword = true,
  }) async {
    final LoginAttemptResult attempt =
        await _loginWithCredentials(account, password);
    if (!attempt.success) {
      return null;
    }
    await _handleLoginSuccess(account, password, rememberPassword);
    final snapshot = await _refreshSnapshot(account, password,
        rememberPassword: rememberPassword);
    _refreshConversationListForAccount(account);
    return snapshot;
  }

  Future<SwitchAccountResult> switchToAccount(QuickAccount account) async {
    final bool missingPassword =
        !account.rememberPassword || account.password.isEmpty;
    if (missingPassword) {
      return const SwitchAccountResult(needsPassword: true);
    }

    await _prepareSessionForSwitch(account.account);

    final LoginAttemptResult attempt = await _loginWithCredentials(
      account.account,
      account.password,
      showToastOnError: false,
    );
    if (attempt.success) {
      await _handleLoginSuccess(
          account.account, account.password, account.rememberPassword);
      final snapshot = await _refreshSnapshot(
        account.account,
        account.password,
        rememberPassword: account.rememberPassword,
      );
      _refreshConversationListForAccount(account.account);
      return SwitchAccountResult(account: snapshot);
    }

    Global.conversationViewModel?.cancelAccountSwitchTransition();
    return SwitchAccountResult(errorMessage: attempt.message);
  }

  void _refreshConversationListForAccount(String accountId) {
    Global.conversationViewModel?.refreshForAccountSwitch(accountId);
  }

  Future<void> _prepareSessionForSwitch(String targetAccount) async {
    final currentAccount = _loginService.userInfo?.accountId;
    if (currentAccount == null ||
        currentAccount.isEmpty ||
        currentAccount == targetAccount) {
      return;
    }
    Global.conversationViewModel?.clearBeforeAccountSwitch(targetAccount);
    try {
      await IMKitClient.logoutIM();
    } catch (_) {
      return;
    }
    await _waitLogoutSettled();
  }

  Future<void> _waitLogoutSettled() async {
    StreamSubscription<NIMLoginStatus>? subscription;
    final completer = Completer<void>();
    subscription = NimCore.instance.loginService.onLoginStatus.listen((status) {
      if (status == NIMLoginStatus.loginStatusLogout ||
          status == NIMLoginStatus.loginStatusUnlogin) {
        if (!completer.isCompleted) {
          completer.complete();
        }
      }
    });

    try {
      await completer.future.timeout(_logoutSettleTimeout);
    } catch (_) {
      // ignore timeout and continue login to avoid blocking switch flow.
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> _handleLoginSuccess(
    String account,
    String password,
    bool rememberPassword,
  ) async {
    await AutoLoginStorage.save(
      account,
      password,
      rememberPassword: rememberPassword,
    );
  }

  Future<QuickAccount> _refreshSnapshot(
    String account,
    String password, {
    bool rememberPassword = true,
  }) async {
    NIMUserInfo? info;
    try {
      info = await _loginService.getUserInfo();
    } catch (_) {}
    QuickAccount? existing;
    try {
      final cached = await QuickAccountStorage.loadAccounts();
      for (final item in cached) {
        if (item.account == account) {
          existing = item;
          break;
        }
      }
    } catch (_) {}
    final snapshot = QuickAccount(
      account: account,
      password: rememberPassword ? password : '',
      rememberPassword: rememberPassword,
      nickname: info?.name ?? existing?.nickname,
      avatar: info?.avatar ?? existing?.avatar,
      groupId: existing?.groupId,
      remark: existing?.remark,
    );
    await QuickAccountStorage.upsertAccount(
      snapshot,
      moveToTop: existing == null,
    );
    return snapshot;
  }

  Future<LoginAttemptResult> _loginWithCredentials(
    String account,
    String password, {
    bool showToastOnError = true,
  }) async {
    if (_isLoggingIn) {
      return const LoginAttemptResult(success: false);
    }
    _isLoggingIn = true;
    try {
      return await LoginFailureSilencer.runSilenced(() async {
        final bool forceMode =
            _forceNextLogin || Platform.isWindows || Platform.isMacOS;
        _forceNextLogin = false;

        NimCore.instance.loginService.loginExtensionProvider =
            (String _) async {
          final payload = <String, String>{
            'app_name': Global.appName,
            'app_version': Global.appVersion,
            'app_bundle_id': Global.appBundleId,
          };
          return jsonEncode(payload);
        };

        NimCore.instance.loginService.tokenProvider = (String _) async {
          return password;
        };

        final result = await _loginIMWithManualRetry(
          account,
          password,
          option: NIMLoginOption(
            syncLevel: NIMDataSyncLevel.dataSyncLevelBasic,
            authType: NIMLoginAuthType.authTypeThirdParty,
            retryCount: 0,
            forceMode: forceMode,
          ),
        );

        ErrorCode.exitIfForceExit(result.code);

        if (result.code == 417) {
          _forceNextLogin = true;
          await AutoLoginStorage.clear();
          await _showForceLoginDialog();
          return const LoginAttemptResult(success: false);
        }

        if (result.code == 20003) {
          final verified = await _startVerificationFlow(account, password);
          return LoginAttemptResult(success: verified);
        }

        if (result.isSuccess) {
          return const LoginAttemptResult(success: true);
        }

        final message = _mapLoginErrorMessage(
          result.code,
          ErrorCode.message(
            result.code,
            locale: CommonUIDefaultLanguage.commonDefaultLanguage,
          ),
        );
        if (showToastOnError) {
          ChatToast.toast(message);
        }
        return LoginAttemptResult(success: false, message: message);
      });
    } finally {
      _isLoggingIn = false;
    }
  }

  Future<void> _showForceLoginDialog() async {
    final s = S.of(context);
    await showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        content: Text(s.loginForceDialogContent),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(s.commonConfirm),
          ),
        ],
      ),
    );
  }

  Future<bool> _startVerificationFlow(String account, String password) async {
    final success = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VerifyWayPage(
          account: account,
          onSendDeviceCode: () => _loginWithVerification(
            account,
            password,
            verifyWay: '1',
            code: '',
          ),
          onVerifyDeviceCode: (code) => _loginWithVerification(
            account,
            password,
            verifyWay: '1',
            code: code,
          ),
          onVerifySafePassword: (safePassword) => _loginWithVerification(
            account,
            password,
            verifyWay: '2',
            safePassword: safePassword,
          ),
        ),
      ),
    );
    return success == true;
  }

  Future<NIMResult<void>> _loginWithVerification(
    String account,
    String password, {
    required String verifyWay,
    String? code,
    String? safePassword,
  }) async {
    return LoginFailureSilencer.runSilenced(() async {
      NimCore.instance.loginService.loginExtensionProvider = (String _) async {
        final payload = <String, String>{
          'verify_way': verifyWay,
        };
        if (code != null) {
          payload['code'] = code;
        }
        if (safePassword != null) {
          payload['safe_pwd'] = safePassword;
        }
        payload['app_name'] = Global.appName;
        payload['app_version'] = Global.appVersion;
        payload['app_bundle_id'] = Global.appBundleId;
        return jsonEncode(payload);
      };

      NimCore.instance.loginService.tokenProvider = (String _) async {
        return password;
      };

      try {
        final result = await NimCore.instance.loginService.login(
          account,
          password,
          NIMLoginOption(
            authType: NIMLoginAuthType.authTypeThirdParty,
            retryCount: 0,
          ),
        );
        ErrorCode.exitIfForceExit(result.code);
        if (result.isSuccess) {
          await getIt<IMLoginService>().syncUserInfo(account);
        }
        return result;
      } finally {}
    });
  }

  String _mapLoginErrorMessage(int code, String? details) {
    ErrorCode.exitIfForceExit(code);
    final s = S.of(context);
    switch (code) {
      case 20001:
        return s.verifyErrorUserNotExist;
      case 20002:
        return s.verifyErrorPasswordIncorrect;
      case 20004:
        return s.verifyErrorIllegalMethod;
      case 20005:
        return s.verifyErrorCodeSent;
      case 20006:
        return s.verifyErrorCodeIncorrect;
      case 20007:
        return s.verifyErrorCodeFrequent;
      case 20008:
        return s.verifyErrorSafePasswordIncorrect;
      case 20009:
        return s.loginErrorClientTypeDisabled;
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
        if (details != null && details.isNotEmpty) {
          return details;
        }
        return s.loginErrorFallback(code);
    }
  }

  Future<NIMResult<void>> _loginIMWithManualRetry(
    String account,
    String password, {
    required NIMLoginOption option,
  }) async {
    var attemptCount = 0;
    while (true) {
      attemptCount++;
      final result = await IMKitClient.loginIMWithResult(
        account,
        password,
        option: option,
      );
      if (!_manualRetryCodes.contains(result.code)) {
        return result;
      }
      if (attemptCount >= _manualLoginMaxAttempts) {
        return NIMResult<void>.failure(
          code: _unifiedTimeoutCode,
          message: _unifiedTimeoutMessage(),
        );
      }
    }
  }

  String _unifiedTimeoutMessage() {
    final message = ErrorCode.message(
      _unifiedTimeoutCode,
      locale: CommonUIDefaultLanguage.commonDefaultLanguage,
    );
    if (message.isNotEmpty) {
      return message;
    }
    return S.of(context).loginFailed;
  }
}
