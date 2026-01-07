import 'dart:convert';
import 'dart:io';

import 'package:common/error_code.dart';
import 'package:common/utils/toast.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:im_demo/l10n/S.dart';
import 'package:netease_common_ui/base/default_language.dart';

import '../../auth/auth_validators.dart';
import '../../auth/credential_storage.dart';
import '../../home/splash_page.dart';

class SecurityChangePasswordBySafe extends StatefulWidget {
  final String? mobile;
  final String? email;

  const SecurityChangePasswordBySafe({Key? key, this.mobile, this.email})
      : super(key: key);

  @override
  State<SecurityChangePasswordBySafe> createState() =>
      _SecurityChangePasswordBySafeState();
}

class _SecurityChangePasswordBySafeState
    extends State<SecurityChangePasswordBySafe> {
  final TextEditingController _safePwdCtrl = TextEditingController();
  final TextEditingController _newPwdCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();

  final FocusNode _safeFocus = FocusNode();
  final FocusNode _newFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  static final RegExp _safePasswordRegex = RegExp(r'^\d{8}$');

  String? _safeError;
  String? _newError;
  String? _confirmError;

  bool _showSafePwd = false;
  bool _showNewPwd = false;
  bool _showConfirmPwd = false;

  bool _isSubmitting = false;
  bool _canSubmit = false;

  @override
  void initState() {
    super.initState();
    _safePwdCtrl.addListener(_updateSubmitState);
    _newPwdCtrl.addListener(_updateSubmitState);
    _confirmCtrl.addListener(_updateSubmitState);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateSubmitState());
  }

  @override
  void dispose() {
    _safePwdCtrl.removeListener(_updateSubmitState);
    _newPwdCtrl.removeListener(_updateSubmitState);
    _confirmCtrl.removeListener(_updateSubmitState);
    _safePwdCtrl.dispose();
    _newPwdCtrl.dispose();
    _confirmCtrl.dispose();
    _safeFocus.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _updateSubmitState() {
    final safeValid = _validateSafe(force: false);
    final newValid = _validateNew(force: false);
    final confirmValid = _validateConfirm(force: false);
    final canSubmit = safeValid && newValid && confirmValid;
    if (!mounted) {
      return;
    }
    setState(() {
      _canSubmit = canSubmit;
    });
  }

  bool _validateSafe({required bool force}) {
    final value = _safePwdCtrl.text.trim();
    String? error;
    final s = S.of(context);
    if (value.isEmpty) {
      error = force ? s.safePasswordErrorRequired : null;
    } else if (!_safePasswordRegex.hasMatch(value)) {
      error = s.safePasswordErrorDigitsOnly;
    } else if (_isRepeatedDigits(value) || _isSequentialDigits(value)) {
      error = s.safePasswordErrorRule;
    }
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _safeError = error;
    });
    return error == null;
  }

  bool _validateNew({required bool force}) {
    final value = _newPwdCtrl.text;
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
    final value = _confirmCtrl.text;
    String? error;
    final s = S.of(context);
    if (value.isEmpty) {
      error = force ? s.registerConfirmRequired : null;
    } else if (value != _newPwdCtrl.text) {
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

  bool _isRepeatedDigits(String value) {
    if (value.isEmpty) {
      return false;
    }
    for (var i = 1; i < value.length; i++) {
      if (value[i] != value[0]) {
        return false;
      }
    }
    return true;
  }

  bool _isSequentialDigits(String value) {
    if (value.length < 2) {
      return false;
    }
    var ascending = true;
    var descending = true;
    for (var i = 0; i < value.length - 1; i++) {
      final current = value.codeUnitAt(i);
      final next = value.codeUnitAt(i + 1);
      if (next - current != 1) {
        ascending = false;
      }
      if (current - next != 1) {
        descending = false;
      }
      if (!ascending && !descending) {
        return false;
      }
    }
    return ascending || descending;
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

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    final s = S.of(context);
    final safeValid = _validateSafe(force: true);
    final newValid = _validateNew(force: true);
    final confirmValid = _validateConfirm(force: true);
    if (!safeValid || !newValid || !confirmValid) {
      return;
    }
    if (_isSubmitting) {
      return;
    }
    setState(() {
      _isSubmitting = true;
    });

    final params = NIMUserUpdateParam(
        serverExtension: jsonEncode({
      'action': 'update_login_pwd',
      'verify_way': 2,
      'safe_pwd': _safePwdCtrl.text.trim(),
      'new_pwd': _newPwdCtrl.text,
    }));
    final result =
        await NimCore.instance.userService.updateSelfUserProfile(params);

    if (!mounted) {
      return;
    }

    setState(() {
      _isSubmitting = false;
    });
    // 20000：修改成功
    // 20001：验证方法非法
    // 20002：旧密码不正确
    // 20003：新密码需8-20位且包含字母与数字
    // 20004：新密码格式不正确（需8-20位且包含字母与数字）
    // 20005：安全密码不正确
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
        msg = s.verifyErrorSafePasswordIncorrect;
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
                const SizedBox(height: 12),
                TextField(
                  controller: _safePwdCtrl,
                  focusNode: _safeFocus,
                  decoration:
                      _inputDecoration(s.changePasswordSafeHint).copyWith(
                    suffixIcon: _buildVisibilitySuffix(
                      visible: _showSafePwd,
                      onToggle: () {
                        _showSafePwd = !_showSafePwd;
                      },
                      controller: _safePwdCtrl,
                      context: context,
                    ),
                  ),
                  obscureText: !_showSafePwd,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: false,
                    signed: false,
                  ),
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                  onSubmitted: (_) => _newFocus.requestFocus(),
                ),
                _buildError(_safeError),
                const SizedBox(height: 12),
                TextField(
                  controller: _newPwdCtrl,
                  focusNode: _newFocus,
                  decoration:
                      _inputDecoration(s.changePasswordNewHint).copyWith(
                    suffixIcon: _buildVisibilitySuffix(
                      visible: _showNewPwd,
                      onToggle: () {
                        _showNewPwd = !_showNewPwd;
                      },
                      controller: _newPwdCtrl,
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
                  controller: _confirmCtrl,
                  focusNode: _confirmFocus,
                  decoration:
                      _inputDecoration(s.changePasswordConfirmHint).copyWith(
                    suffixIcon: _buildVisibilitySuffix(
                      visible: _showConfirmPwd,
                      onToggle: () {
                        _showConfirmPwd = !_showConfirmPwd;
                      },
                      controller: _confirmCtrl,
                      context: context,
                    ),
                  ),
                  obscureText: !_showConfirmPwd,
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  onSubmitted: (_) => _handleSubmit(),
                ),
                _buildError(_confirmError),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed:
                        !_canSubmit || _isSubmitting ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF337EFF),
                      disabledBackgroundColor: const Color(0xFFD5D8DC),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isSubmitting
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
