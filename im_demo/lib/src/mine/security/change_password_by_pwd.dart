import 'dart:convert';
import 'dart:io';

import 'package:common/utils/toast.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:laicai_chat/l10n/S.dart';
import '../../auth/auth_form_helpers.dart';
import '../../auth/auth_form_helpers.dart';
import '../../auth/auth_response_messages.dart';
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

  final AuthFormDebouncer _formDebouncer = AuthFormDebouncer();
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
    _formDebouncer.dispose();
    _oldPasswordController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    _oldFocus.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _updateSubmitState() {
    _formDebouncer.run(_applySubmitState);
  }

  void _applySubmitState() {
    if (!mounted) {
      return;
    }
    final canSubmit = AuthFormReadiness.changeLoginPasswordByOld(
      oldPassword: _oldPasswordController.text,
      newPassword: _passwordController.text,
      confirm: _passwordConfirmController.text,
    );
    final oldError = _oldFocus.hasFocus
        ? AuthValidators.validatePasswordLegacy(
            context,
            _oldPasswordController.text,
            allowEmpty: false,
          )
        : _oldError;
    final newError = _newFocus.hasFocus
        ? AuthValidators.validatePassword(
            context,
            _passwordController.text,
            allowEmpty: false,
            account: IMKitClient.account(),
            forNewPassword: true,
          )
        : _newError;
    String? confirmError = _confirmError;
    if (_confirmFocus.hasFocus) {
      final value = _passwordConfirmController.text;
      final s = S.of(context);
      if (value.isEmpty) {
        confirmError = null;
      } else if (value != _passwordController.text) {
        confirmError = s.registerConfirmMismatch;
      } else {
        confirmError = null;
      }
    }
    if (_oldError == oldError &&
        _newError == newError &&
        _confirmError == confirmError &&
        _canSubmit == canSubmit) {
      return;
    }
    setState(() {
      _oldError = oldError;
      _newError = newError;
      _confirmError = confirmError;
      _canSubmit = canSubmit;
    });
  }

  bool _validateAllForSubmit() {
    final oldError = AuthValidators.validatePasswordLegacy(
      context,
      _oldPasswordController.text,
      allowEmpty: false,
    );
    final newError = AuthValidators.validatePassword(
      context,
      _passwordController.text,
      allowEmpty: false,
      account: IMKitClient.account(),
      forNewPassword: true,
    );
    String? confirmError;
    final confirm = _passwordConfirmController.text;
    final s = S.of(context);
    if (confirm.isEmpty) {
      confirmError = s.registerConfirmRequired;
    } else if (confirm != _passwordController.text) {
      confirmError = s.registerConfirmMismatch;
    }
    setState(() {
      _oldError = oldError;
      _newError = newError;
      _confirmError = confirmError;
    });
    return oldError == null && newError == null && confirmError == null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_validateAllForSubmit()) {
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
      if (result.code == 20000) {
        await _kickOtherClients();
        await _showSuccessDialog();
        return;
      }

      ChatToast.toast(changeLoginPasswordResponseMessage(context, result.code));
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
