import 'dart:convert';
import 'dart:io';

import 'package:common/error_code.dart';
import 'package:common/utils/toast.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:im_demo/l10n/S.dart';
import 'package:netease_common_ui/base/default_language.dart';

import '../../auth/auth_validators.dart';
import '../../auth/credential_storage.dart';
import '../../home/splash_page.dart';

class SecurityChangePasswordByPwd extends StatefulWidget {
  final String? mobile;
  final String? email;

  const SecurityChangePasswordByPwd({Key? key, this.mobile, this.email})
      : super(key: key);

  @override
  State<SecurityChangePasswordByPwd> createState() =>
      _SecurityChangePasswordByPwdState();
}

class _SecurityChangePasswordByPwdState
    extends State<SecurityChangePasswordByPwd> {
  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _passwordConfirmController =
      TextEditingController();

  final FocusNode _oldFocus = FocusNode();
  final FocusNode _newFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  String? _oldError;
  String? _newError;
  String? _confirmError;

  bool _showOldPwd = false;
  bool _showNewPwd = false;
  bool _showConfirmPwd = false;

  bool _submitting = false;
  bool _canSubmit = false;

  @override
  void initState() {
    super.initState();
    _oldPasswordController.addListener(_updateSubmitState);
    _passwordController.addListener(_updateSubmitState);
    _passwordConfirmController.addListener(_updateSubmitState);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateSubmitState());
  }

  @override
  void dispose() {
    _oldPasswordController.removeListener(_updateSubmitState);
    _passwordController.removeListener(_updateSubmitState);
    _passwordConfirmController.removeListener(_updateSubmitState);
    _oldPasswordController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    _oldFocus.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _updateSubmitState() {
    final oldValid = _validateOld(force: false);
    final newValid = _validateNew(force: false);
    final confirmValid = _validateConfirm(force: false);
    final canSubmit = oldValid && newValid && confirmValid;
    if (!mounted) {
      return;
    }
    setState(() {
      _canSubmit = canSubmit;
    });
  }

  bool _validateOld({required bool force}) {
    final value = _oldPasswordController.text;
    final error =
        AuthValidators.validatePassword(context, value, allowEmpty: !force);
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _oldError = error;
    });
    return error == null;
  }

  bool _validateNew({required bool force}) {
    final value = _passwordController.text;
    final error =
        AuthValidators.validatePassword(context, value, allowEmpty: !force);
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _newError = error;
    });
    return error == null;
  }

  bool _validateConfirm({required bool force}) {
    final value = _passwordConfirmController.text;
    final s = S.of(context);
    String? error;
    if (value.isEmpty) {
      error = force ? s.registerConfirmRequired : null;
    } else if (value != _passwordController.text) {
      error = s.registerConfirmMismatch;
    }
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _confirmError = error;
    });
    return error == null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final oldValid = _validateOld(force: true);
    final newValid = _validateNew(force: true);
    final confirmValid = _validateConfirm(force: true);
    if (!oldValid || !newValid || !confirmValid) {
      return;
    }
    if (_submitting) {
      return;
    }
    setState(() => _submitting = true);
    final s = S.of(context);
    try {
      final params = NIMUserUpdateParam(
          serverExtension: jsonEncode({
        'action': 'update_login_pwd',
        'verify_way': 1,
        'old_pwd': _oldPasswordController.text.trim(),
        'new_pwd': _passwordController.text,
      }));
      final result =
          await NimCore.instance.userService.updateSelfUserProfile(params);
      if (!mounted) {
        return;
      }

      setState(() {
        _submitting = false;
      });
      // 20000：修改成功
      // 20001：验证方法非法
      // 20002：旧密码不正确
      // 20003：新密码需8-20位且包含字母与数字
      // 20004：新密码格式不正确（需8-20位且包含字母与数字）
      // 20005：安全密码不正确
      // 20099：服务异常
      if (result.code == 20000) {
        await _kickOtherClients();
        await _showSuccessDialog();
        return;
      }

      String msg = ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
      switch (result.code) {
        case 20001:
          msg = s.verifyErrorIllegalMethod;
          break;
        case 20002:
          msg = s.changePasswordOldIncorrect;
          break;
        case 20003:
          msg = s.resetPasswordLengthRule;
          break;
        case 20004:
          msg = s.resetPasswordFormatRule;
          break;
        case 20005:
          msg = s.verifyErrorSafePasswordIncorrect;
          break;
        case 20099:
          msg = s.commonServiceExceptionShort;
          break;
      }
      ChatToast.toast(msg);
    } finally {
      if (mounted && _submitting) {
        setState(() => _submitting = false);
      }
    }
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF4F5F7),
      hintStyle: const TextStyle(color: Color(0xFFB8BCC4)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(10),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.transparent, width: 0),
        borderRadius: BorderRadius.circular(10),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF337EFF), width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF337EFF), width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF337EFF), width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  Widget _buildVisibilitySuffix({
    required bool visible,
    required VoidCallback onToggle,
    required TextEditingController controller,
    required BuildContext context,
  }) {
    if (controller.text.isEmpty) {
      return const SizedBox.shrink();
    }
    final List<Widget> actions = [
      InkWell(
        onTap: () {
          controller.clear();
          _updateSubmitState();
        },
        child: Container(
          color: Colors.transparent,
          height: 40,
          child: const Icon(
            Icons.close,
            size: 18,
            color: Color(0xFFB8BCC4),
          ),
        ),
      ),
      const SizedBox(width: 4),
      InkWell(
        onTap: () {
          setState(onToggle);
        },
        child: Container(
          color: Colors.transparent,
          height: 40,
          child: Icon(
            Icons.visibility_outlined,
            size: 20,
            color: visible
                ? Theme.of(context).primaryColor
                : const Color(0xFFB8BCC4),
          ),
        ),
      ),
      const SizedBox(width: 12),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: actions,
      mainAxisAlignment: MainAxisAlignment.end,
    );
  }

  Widget _buildError(String? error) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 150),
      child: error == null
          ? const SizedBox(height: 8, key: ValueKey('error-empty'))
          : Padding(
              key: ValueKey<String>('error-$error'),
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  error,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFE6605C),
                  ),
                ),
              ),
            ),
    );
  }

  Future<void> _showSuccessDialog() async {
    final s = S.of(context);
    await showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return CupertinoAlertDialog(
          title: Text(s.changePasswordSuccess),
          actions: [
            CupertinoDialogAction(
              onPressed: () async {
                final account = IMKitClient.account();
                Navigator.of(dialogContext).pop();
                await IMKitClient.logoutIM();
                await CredentialStorage.clearSavedPasswords(account: account);
                if (!mounted) {
                  return;
                }
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const SplashPage()),
                  (route) => false,
                );
              },
              child: Text(s.commonConfirm),
            ),
          ],
        );
      },
    );
  }

  Future<void> _kickOtherClients() async {
    try {
      final clientsResult =
          await NimCore.instance.loginService.getLoginClients();
      if (!clientsResult.isSuccess || clientsResult.data == null) {
        return;
      }

      final currentResult =
          await NimCore.instance.loginService.getCurrentLoginClient();
      final currentId =
          currentResult.isSuccess ? currentResult.data?.clientId : null;

      for (final client in clientsResult.data!) {
        final clientId = client.clientId;
        if (clientId == null || clientId == currentId) {
          continue;
        }
        await NimCore.instance.loginService.kickOffline(client);
      }
    } catch (_) {
      // 忽略踢端失败，不阻塞用户流程
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          s.changePasswordTitle,
          style: const TextStyle(color: Color(0xFF111827), fontSize: 18),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          color: const Color(0xFF337EFF),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.changePasswordInstruction,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _oldPasswordController,
                  focusNode: _oldFocus,
                  decoration:
                      _inputDecoration(s.changePasswordOldHint).copyWith(
                    suffixIcon: _buildVisibilitySuffix(
                      visible: _showOldPwd,
                      onToggle: () {
                        _showOldPwd = !_showOldPwd;
                      },
                      controller: _oldPasswordController,
                      context: context,
                    ),
                  ),
                  obscureText: !_showOldPwd,
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  onSubmitted: (_) => _newFocus.requestFocus(),
                ),
                _buildError(_oldError),
                const SizedBox(height: 12),
                TextField(
                  controller: _passwordController,
                  focusNode: _newFocus,
                  decoration:
                      _inputDecoration(s.changePasswordNewHint).copyWith(
                    suffixIcon: _buildVisibilitySuffix(
                      visible: _showNewPwd,
                      onToggle: () {
                        _showNewPwd = !_showNewPwd;
                      },
                      controller: _passwordController,
                      context: context,
                    ),
                  ),
                  obscureText: !_showNewPwd,
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  onSubmitted: (_) => _confirmFocus.requestFocus(),
                ),
                _buildError(_newError),
                const SizedBox(height: 12),
                TextField(
                  controller: _passwordConfirmController,
                  focusNode: _confirmFocus,
                  decoration:
                      _inputDecoration(s.changePasswordConfirmHint).copyWith(
                    suffixIcon: _buildVisibilitySuffix(
                      visible: _showConfirmPwd,
                      onToggle: () {
                        _showConfirmPwd = !_showConfirmPwd;
                      },
                      controller: _passwordConfirmController,
                      context: context,
                    ),
                  ),
                  obscureText: !_showConfirmPwd,
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  onSubmitted: (_) => _submit(),
                ),
                _buildError(_confirmError),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: !_canSubmit || _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF337EFF),
                      disabledBackgroundColor: const Color(0xFFD5D8DC),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            s.changePasswordSubmit,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
