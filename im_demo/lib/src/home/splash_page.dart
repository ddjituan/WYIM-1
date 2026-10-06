// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:laicai_chat/src/auth/auth_flow_actions.dart';
import 'package:laicai_chat/src/auth/auth_models.dart';
import 'package:laicai_chat/src/auth/auto_login_storage.dart';
import 'package:laicai_chat/src/auth/login_page.dart';
import 'package:laicai_chat/src/auth/verify_way_page.dart';
import 'package:laicai_chat/src/config.dart';
import 'package:laicai_chat/src/home/home_page.dart';
import 'package:laicai_chat/src/mine/switch_account/quick_account_model.dart';
import 'package:laicai_chat/src/mine/switch_account/quick_account_storage.dart';
import 'package:laicai_chat/src/mine/service/service_repository.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:netease_common_ui/base/default_language.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class SplashPage extends StatefulWidget {
  final Uint8List? deviceToken;

  const SplashPage({Key? key, this.deviceToken}) : super(key: key);

  @override
  State<StatefulWidget> createState() => _SplashState();
}

class _SplashState extends State<SplashPage> {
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

  IMLoginService? get _loginServiceOrNull {
    if (getIt.isRegistered<IMLoginService>()) {
      return getIt<IMLoginService>();
    }
    return null;
  }

  bool haveLogin = false;
  bool _sdkReady = true;
  bool _initFailed = false;
  String? _initError;
  bool _isLoggingIn = false;
  bool _checkingAutoLogin = true;
  bool _forceNextLogin = false;
  bool _serviceConfigPromptShown = false;
  AutoLoginCredentials? _savedCredentials;
  // ignore: unused_field
  bool _notificationPermissionRequested = false;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    if (haveLogin) {
      return const HomePage();
    }

    if (_checkingAutoLogin) {
      return _buildLogoLoading();
    }

    if (!_sdkReady) {
      if (_initFailed) {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _initError ?? s.splashInitErrorDescription,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: Colors.black54),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _initFailed = false;
                      _initError = null;
                    });
                    _doInit();
                  },
                  child: Text(s.splashRetryButton),
                ),
              ],
            ),
          ),
        );
      }
      return _buildLogoLoading();
    }

    return LoginPage(
      initialAccount: _savedCredentials?.account,
      initialPassword: _savedCredentials?.password,
      onSubmit: _handleLogin,
      onSubmitWithRemember: _handleLoginWithRemember,
      onRegister: _handleRegister,
      onResetPassword: _handleResetPassword,
    );
  }

  @override
  void initState() {
    super.initState();
    _preloadSavedCredentials();
    //init IM SDK
    unawaited(_requestAndroidNotificationPermission());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _doInit();
      _checkServiceConfig();
    });
  }

  Future<void> _checkServiceConfig() async {
    await _ensureServiceConfigAvailable();
  }

  Future<bool> _ensureServiceConfigAvailable({bool showDialog = true}) async {
    if (Platform.isAndroid || Platform.isIOS) {
      return true;
    }
    final exists = await ServiceRepository.hasServiceConfigFile();
    if (exists) {
      Global.currentServerLocale =
          (await ServiceRepository.currentService())?.locale;
      return true;
    }
    if (!mounted) {
      return false;
    }
    if (showDialog && !_serviceConfigPromptShown) {
      _serviceConfigPromptShown = true;
      // await showCupertinoDialog<void>(
      //   context: context,
      //   builder: (dialogContext) => CupertinoAlertDialog(
      //     content: Text(S.of(dialogContext).pleaseAddSeverDialogContent),
      //     actions: [
      //       CupertinoDialogAction(
      //         onPressed: () => Navigator.of(dialogContext).pop(),
      //         child: Text(S.of(dialogContext).commonConfirm),
      //       ),
      //     ],
      //   ),
      // );
    }
    return false;
  }

  Future<void> _preloadSavedCredentials() async {
    final saved = await AutoLoginStorage.loadSaved();
    if (!mounted || saved == null) {
      return;
    }
    setState(() {
      _savedCredentials = saved;
    });
  }

  void updateAPNsToken() async {
    if (NimCore.instance.isInitialized &&
        Platform.isIOS &&
        widget.deviceToken != null) {
      NimCore.instance.apnsService.updateApnsToken(widget.deviceToken!);
      String str = widget.deviceToken!
          .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
          .join();
      print('ddd==$str');
    }
  }

  Future<void> _requestAndroidNotificationPermission() async {
    if (!Platform.isAndroid || _notificationPermissionRequested) {
      return;
    }
    _notificationPermissionRequested = true;
    try {
      final status = await Permission.notification.status;
      if (status == PermissionStatus.granted ||
          status == PermissionStatus.provisional) {
        return;
      }
      await Permission.notification.request();
    } catch (error) {}
  }

  Widget _buildLogoLoading() {
    // Opaque splash avoids empty first frames while window_manager resizes,
    // which on Windows can leave a stretched surface with a blank band.
    return Scaffold(
      backgroundColor: Colors.white,
      body: CommonImage.asset(
        'assets/launch.png',
        height: MediaQuery.of(context).size.height,
        width: MediaQuery.of(context).size.width,
        fit: BoxFit.cover,
      ),
    );
  }

  Future<void> _clearAutoLoginCache() async {
    await AutoLoginStorage.disableAutoLogin();
  }

  Future<void> _handleLoginSuccess(
    String account,
    String password, {
    bool rememberPassword = true,
  }) async {
    updateAPNsToken();
    await AutoLoginStorage.save(
      account,
      password,
      rememberPassword: rememberPassword,
    );
    if (NavigationHelper.isDesktop) {
      await _updateQuickAccountCache(
        account,
        rememberPassword ? password : '',
        rememberPassword: rememberPassword,
      );
    }
    if (!mounted) {
      return;
    }
    Global.startDataSync = true;
    setState(() {
      haveLogin = true;
      _checkingAutoLogin = false;
      _savedCredentials = AutoLoginCredentials(
        account: account,
        password: rememberPassword ? password : '',
        rememberPassword: rememberPassword,
      );
    });
  }

  Future<void> _updateQuickAccountCache(
    String account,
    String password, {
    bool rememberPassword = true,
  }) async {
    NIMUserInfo? info;
    try {
      final loginService = _loginServiceOrNull;
      info = loginService != null ? await loginService.getUserInfo() : null;
    } catch (_) {
      info = null;
    }

    QuickAccount? existing;
    try {
      final cached = await QuickAccountStorage.loadAccounts();
      for (final item in cached) {
        if (item.account == account) {
          existing = item;
          break;
        }
      }
    } catch (_) {
      existing = null;
    }

    final snapshot = QuickAccount(
      account: account,
      password: password,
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
      payload['app_name'] = Global.appName;
      payload['app_version'] = Global.appVersion;
      payload['app_bundle_id'] = Global.appBundleId;
      return jsonEncode(payload);
    };
    NimCore.instance.loginService.tokenProvider = (String _) async {
      return password;
    };

    try {
      final result = await _loginIMWithManualRetry(
        account,
        password,
        option: NIMLoginOption(
          syncLevel: NIMDataSyncLevel.dataSyncLevelBasic,
          authType: NIMLoginAuthType.authTypeThirdParty,
          retryCount: 0,
        ),
      );
      return result;
    } finally {
      NimCore.instance.loginService.loginExtensionProvider = null;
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

  Future<bool> _startVerificationFlow(
    String account,
    String password, {
    required bool isAutoLogin,
    required bool rememberPassword,
  }) async {
    if (!mounted) {
      return false;
    }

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

    if (success == true) {
      await _handleLoginSuccess(
        account,
        password,
        rememberPassword: rememberPassword,
      );
      return true;
    }

    if (isAutoLogin && mounted) {
      setState(() {
        _checkingAutoLogin = false;
      });
    }
    return false;
  }

  String _mapLoginErrorMessage(int code, String? details) {
    ErrorCode.exitIfForceExit(code);
    final s = S.of();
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

  Future<String?> _loadCurrentAppKey() async {
    if (Platform.isAndroid || Platform.isIOS) {
      return IMDemoConfig.AppKey;
    }
    try {
      final service = await ServiceRepository.currentService();
      final raw = service?.id;
      if (raw != null && raw.isNotEmpty) {
        try {
          return StringOffset.decode(raw);
        } catch (_) {
          return raw;
        }
      }
    } catch (_) {
      return null;
    }
    return IMDemoConfig.AppKey;
  }

  Future<bool> _tryRepairWindowsCorruptedJson(Object error) async {
    if (!Platform.isWindows) {
      return false;
    }
    final message = error.toString().toLowerCase();
    final likelyCorruptedJson = message.contains('shared_preferences.json') ||
        message.contains('libcachedimagedata.json') ||
        message.contains('formatexception') ||
        message.contains('unexpected character');
    if (!likelyCorruptedJson) {
      return false;
    }

    try {
      final supportDir = await getApplicationSupportDirectory();
      final candidates = <File>[
        File(p.join(supportDir.path, 'shared_preferences.json')),
        File(p.join(supportDir.path, 'libCachedImageData.json')),
      ];
      var deletedAny = false;
      for (final file in candidates) {
        if (await file.exists()) {
          await file.delete();
          deletedAny = true;
        }
      }
      return deletedAny;
    } catch (_) {
      return false;
    }
  }

  Future<void> _doInit() async {
    final s = S.of(context);
    final appKey = await _loadCurrentAppKey();
    if (appKey == null || appKey.isEmpty) {
      if (!mounted) {
        return;
      }
      setState(() {
        _sdkReady = false;
        _initFailed = true;
        _checkingAutoLogin = false;
        _initError = s.splashInitFailedMessage;
      });
      return;
    }
    var retriedAfterRepair = false;
    while (true) {
      try {
        var options = await NIMSDKOptionsConfig.getSDKOptions(appKey);
        final success = await IMKitClient.init(appKey, options);
        if (!mounted) {
          return;
        }
        if (success) {
          initMessageFilter();
          final credentials = await AutoLoginStorage.load();
          final savedCredentials = await AutoLoginStorage.loadSaved();
          setState(() {
            _sdkReady = true;
            _initFailed = false;
            _initError = null;
            _checkingAutoLogin = credentials != null && !Platform.isWindows;
            _savedCredentials = savedCredentials ?? credentials;
          });
          if (credentials != null) {
            await _tryAutoLogin(credentials);
          }
        } else {
          setState(() {
            _sdkReady = false;
            _initFailed = true;
            _checkingAutoLogin = false;
            _initError = s.splashInitFailedMessage;
          });
        }
        return;
      } catch (e) {
        if (!retriedAfterRepair && await _tryRepairWindowsCorruptedJson(e)) {
          retriedAfterRepair = true;
          continue;
        }
        if (!mounted) {
          return;
        }
        setState(() {
          _sdkReady = false;
          _initFailed = true;
          _checkingAutoLogin = false;
          _initError = s.splashInitException(e.toString());
        });
        return;
      }
    }
  }

  initMessageFilter() {
    Alog.i(tag: 'SplashPage', content: 'initMessageFilter start');
    NimCore.instance.messageService.setMessageFilter(_messageFilter);
  }

  Future<bool> _messageFilter(NIMMessage message) async {
    if (message.conversationType == NIMConversationType.p2p) {
      return false;
    }

    final userInfo = getIt<IMLoginService>().userInfo;
    final normalUser =
        (userInfo?.gender ?? CustomUserType.normal) == CustomUserType.normal;
    if (message.messageType != NIMMessageType.notification) {
      return false;
    }
    if (!(message.attachment is NIMMessageNotificationAttachment)) {
      return false;
    }

    NIMMessageNotificationAttachment attachment =
        message.attachment as NIMMessageNotificationAttachment;
    final containsUser =
        attachment.targetIds?.contains(userInfo?.accountId) ?? false;

    if (attachment.type == NIMMessageNotificationType.teamUpdateTInfo) {
      return attachment.updatedTeamInfo?.serverExtension?.isNotEmpty ??
          false || attachment.updatedTeamInfo?.chatBannedMode == null;
    } else if (attachment.type == NIMMessageNotificationType.teamKick) {
      return normalUser && !containsUser;
    } else if (attachment.type ==
        NIMMessageNotificationType.teamBannedTeamMember) {
      return normalUser && !containsUser;
    } else if (attachment.type == NIMMessageNotificationType.teamInvite ||
        attachment.type == NIMMessageNotificationType.teamInviteAccept ||
        attachment.type == NIMMessageNotificationType.teamLeave ||
        attachment.type == NIMMessageNotificationType.teamKick ||
        attachment.type == NIMMessageNotificationType.teamApplyPass) {
      return normalUser;
    }
    return false;
  }

  Future<AuthResult> _handleResetPassword(String account, String password,
      [String? safePassword, String? _nickname, String? _]) async {
    await _doInit();
    return resetPassword(
      context,
      account,
      password,
      safePassword,
      _nickname,
    );
  }

  Future<AuthResult> _handleLogin(String account, String password,
      [String? safePassword, String? nickname, String? _]) async {
    await _doInit();
    return _handleLoginInternal(
      account,
      password,
      safePassword: safePassword,
      nickname: nickname,
      rememberPassword: true,
    );
  }

  Future<AuthResult> _handleLoginWithRemember(
    String account,
    String password,
    bool rememberPassword, [
    String? safePassword,
    String? nickname,
  ]) async {
    return _handleLoginInternal(
      account,
      password,
      safePassword: safePassword,
      nickname: nickname,
      rememberPassword: rememberPassword,
    );
  }

  Future<AuthResult> _handleLoginInternal(
    String account,
    String password, {
    String? safePassword,
    String? nickname,
    bool rememberPassword = true,
  }) async {
    final hasConfig = await _ensureServiceConfigAvailable();
    if (!hasConfig) {
      return AuthResult.failure(
        S.of(context).pleaseAddSeverDialogContent,
        needToast: false,
      );
    }
    await _doInit();
    return _loginWithCredentials(
      account,
      password,
      rememberPassword: rememberPassword,
    );
  }

  Future<void> _tryAutoLogin(AutoLoginCredentials credentials) async {
    if (!mounted || haveLogin || Platform.isMacOS || Platform.isWindows) {
      if (mounted && _checkingAutoLogin) {
        setState(() {
          _checkingAutoLogin = false;
        });
      }
      return;
    }
    final result = await _loginWithCredentials(
      credentials.account,
      credentials.password,
      isAutoLogin: true,
    );

    if (!mounted) {
      return;
    }
    if (!result.success) {
      setState(() {
        _checkingAutoLogin = false;
      });
      if (result.needToast) {
        ChatToast.toast(result.message ?? S.of(context).loginFailed);
      }
    }
  }

  Future<AuthResult> _loginWithCredentials(
    String account,
    String password, {
    bool isAutoLogin = false,
    bool rememberPassword = true,
  }) async {
    final s = S.of(context);
    if (_isLoggingIn) {
      return isAutoLogin
          ? const AuthResult(success: false)
          : AuthResult(success: false, message: s.loginInProgress);
    }

    setState(() {
      _isLoggingIn = true;
    });

    final bool shouldForceLogin = _forceNextLogin;
    if (_forceNextLogin) {
      _forceNextLogin = false;
    }

    NimCore.instance.loginService.tokenProvider = (String _) async {
      return password;
    };

    NimCore.instance.loginService.loginExtensionProvider = (String _) async {
      final payload = <String, String>{
        'app_name': Global.appName,
        'app_version': Global.appVersion,
        'app_bundle_id': Global.appBundleId,
      };
      return jsonEncode(payload);
    };

    final result = await _loginIMWithManualRetry(
      account,
      password,
      option: NIMLoginOption(
        syncLevel: NIMDataSyncLevel.dataSyncLevelBasic,
        authType: NIMLoginAuthType.authTypeThirdParty,
        retryCount: 0,
        forceMode: shouldForceLogin || Platform.isWindows || Platform.isMacOS,
      ),
    );

    if (!mounted) {
      return const AuthResult(success: false);
    }

    setState(() {
      _isLoggingIn = false;
    });

    ErrorCode.exitIfForceExit(result.code);

    if (result.code == 417) {
      if (isAutoLogin) {
        _forceNextLogin = true;
        await _clearAutoLoginCache();
        if (mounted) {
          setState(() {
            _checkingAutoLogin = false;
          });
        }
        await showCupertinoDialog<void>(
          context: context,
          barrierDismissible: false,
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
        return AuthResult(
          success: false,
          message: s.loginForceDialogContent,
          needToast: false,
        );
      }
    }

    if (result.isSuccess) {
      await _handleLoginSuccess(
        account,
        password,
        rememberPassword: rememberPassword,
      );
      return const AuthResult(success: true);
    }

    if (result.code == 20003) {
      final verified = await _startVerificationFlow(
        account,
        password,
        isAutoLogin: isAutoLogin,
        rememberPassword: rememberPassword,
      );
      if (verified) {
        return const AuthResult(success: true);
      }
      if (isAutoLogin) {
        await _clearAutoLoginCache();
      }
      return AuthResult(success: false, message: s.loginVerificationIncomplete);
    }

    if (isAutoLogin) {
      await _clearAutoLoginCache();
      if (mounted) {
        setState(() {
          _checkingAutoLogin = false;
        });
      }
    }
    final message = _mapLoginErrorMessage(
      result.code,
      ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      ),
    );
    return AuthResult.failure(message);
  }

  Future<AuthResult> _handleRegister(
    String account,
    String password, [
    String? safePassword,
    String? nickname,
    String? inviteCode,
  ]) async {
    final hasConfig = await _ensureServiceConfigAvailable();
    if (!hasConfig) {
      return AuthResult.failure(
        S.of(context).pleaseAddSeverDialogContent,
        needToast: false,
      );
    }
    await _doInit();
    return registerAccount(
      context,
      account,
      password,
      safePassword,
      nickname,
      inviteCode,
    );
  }
}
