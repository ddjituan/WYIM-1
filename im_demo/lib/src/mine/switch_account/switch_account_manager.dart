import 'dart:convert';
import 'dart:io';

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_core_v2/nim_core.dart';

import 'package:im_demo/l10n/S.dart';
import 'package:im_demo/src/auth/auto_login_storage.dart';
import 'package:im_demo/src/auth/verify_way_page.dart';

import 'quick_account_model.dart';
import 'quick_account_storage.dart';

/// Result of a single login attempt with optional error message.
/// Success means the credentials were accepted; message is filled only on failure.
class LoginAttemptResult {
  const LoginAttemptResult({required this.success, this.message});
  final bool success;
  final String? message;
}

/// Result of a switch attempt. On success, [account] is the logged-in account snapshot.
/// On failure, [errorMessage] contains the last error to display.
class SwitchAccountResult {
  const SwitchAccountResult({this.account, this.errorMessage});
  final QuickAccount? account;
  final String? errorMessage;

  bool get isSuccess => account != null;
}

class SwitchAccountManager {
  SwitchAccountManager(this.context);

  final BuildContext context;
  final IMLoginService _loginService = getIt<IMLoginService>();
  bool _isLoggingIn = false;
  bool _forceNextLogin = false;

  Future<QuickAccount?> loginAndCache(String account, String password) async {
    final LoginAttemptResult attempt =
        await _loginWithCredentials(account, password);
    if (!attempt.success) {
      return null;
    }
    await _handleLoginSuccess(account, password);
    return _refreshSnapshot(account, password);
  }

  Future<SwitchAccountResult> switchToAccount(QuickAccount account) async {
    final AutoLoginCredentials? previous = await AutoLoginStorage.load();

    final LoginAttemptResult attempt =
        await _loginWithCredentials(account.account, account.password);
    if (attempt.success) {
      await _handleLoginSuccess(account.account, account.password);
      final snapshot =
          await _refreshSnapshot(account.account, account.password);
      return SwitchAccountResult(account: snapshot);
    }

    if (previous != null && previous.account.isNotEmpty) {
      final LoginAttemptResult rollback = await _loginWithCredentials(
        previous.account,
        previous.password,
      );
      if (rollback.success) {
        await _handleLoginSuccess(previous.account, previous.password);
        final restored =
            await _refreshSnapshot(previous.account, previous.password);
        return SwitchAccountResult(
          account: restored,
          errorMessage: attempt.message,
        );
      }
    }

    return SwitchAccountResult(errorMessage: attempt.message);
  }

  Future<void> _handleLoginSuccess(String account, String password) async {
    await AutoLoginStorage.save(account, password);
  }

  Future<QuickAccount> _refreshSnapshot(String account, String password) async {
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
      password: password,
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
      String account, String password) async {
    if (_isLoggingIn) {
      return const LoginAttemptResult(success: false);
    }
    _isLoggingIn = true;

    final bool forceMode =
        _forceNextLogin || Platform.isWindows || Platform.isMacOS;
    _forceNextLogin = false;

    final result = await IMKitClient.loginIMWithResult(
      account,
      password,
      option: NIMLoginOption(
        syncLevel: NIMDataSyncLevel.dataSyncLevelBasic,
        authType: NIMLoginAuthType.authTypeDefault,
        retryCount: 0,
        forceMode: forceMode,
      ),
    );

    _isLoggingIn = false;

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
      ErrorCode.message(result.code),
    );
    ChatToast.toast(message);
    return LoginAttemptResult(success: false, message: message);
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
      return jsonEncode(payload);
    };

    try {
      final result = await NimCore.instance.loginService.login(
        account,
        password,
        NIMLoginOption(
          authType: NIMLoginAuthType.authTypeDefault,
          retryCount: 0,
        ),
      );
      if (result.isSuccess) {
        await getIt<IMLoginService>().syncUserInfo(account);
      }
      return result;
    } finally {
      NimCore.instance.loginService.loginExtensionProvider = null;
    }
  }

  String _mapLoginErrorMessage(int code, String? details) {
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
      case 20099:
        return s.commonServiceExceptionShort;
      default:
        if (details != null && details.isNotEmpty) {
          return details;
        }
        return s.loginErrorFallback(code);
    }
  }
}
