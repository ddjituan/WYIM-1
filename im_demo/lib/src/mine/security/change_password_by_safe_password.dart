import 'dart:convert';
import 'dart:io';

import 'package:common/utils/toast.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:laicai_chat/l10n/S.dart';
import '../../auth/auth_form_helpers.dart';
import '../../auth/auth_input_formatters.dart';
import '../../auth/auth_response_messages.dart';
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

  String? _safeError;
  String? _newError;
  String? _confirmError;

  bool _showSafePwd = false;
  bool _showNewPwd = false;
  bool _showConfirmPwd = false;

  final AuthFormDebouncer _formDebouncer = AuthFormDebouncer();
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
    _formDebouncer.dispose();
    _safePwdCtrl.dispose();
    _newPwdCtrl.dispose();
    _confirmCtrl.dispose();
    _safeFocus.dispose();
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
    final canSubmit = AuthFormReadiness.changeLoginPasswordBySafe(
      safePassword: _safePwdCtrl.text,
      newPassword: _newPwdCtrl.text,
      confirm: _confirmCtrl.text,
    );
    final safeError = _safeFocus.hasFocus
        ? AuthValidators.validateSafePasswordLegacy(
            context,
            _safePwdCtrl.text,
            allowEmpty: false,
          )
        : _safeError;
    final newError = _newFocus.hasFocus
        ? AuthValidators.validatePassword(
            context,
            _newPwdCtrl.text,
            allowEmpty: false,
            account: IMKitClient.account(),
            forNewPassword: true,
          )
        : _newError;
    String? confirmError = _confirmError;
    if (_confirmFocus.hasFocus) {
      final value = _confirmCtrl.text;
      final s = S.of(context);
      if (value.isEmpty) {
        confirmError = null;
      } else if (value != _newPwdCtrl.text) {
        confirmError = s.registerConfirmMismatch;
      } else {
        confirmError = null;
      }
    }
    if (_safeError == safeError &&
        _newError == newError &&
        _confirmError == confirmError &&
        _canSubmit == canSubmit) {
      return;
    }
    setState(() {
      _safeError = safeError;
      _newError = newError;
      _confirmError = confirmError;
      _canSubmit = canSubmit;
    });
  }

  bool _validateAllForSubmit() {
    final safeError = AuthValidators.validateSafePasswordLegacy(
      context,
      _safePwdCtrl.text,
      allowEmpty: false,
    );
    final newError = AuthValidators.validatePassword(
      context,
      _newPwdCtrl.text,
      allowEmpty: false,
      account: IMKitClient.account(),
      forNewPassword: true,
    );
    String? confirmError;
    final confirm = _confirmCtrl.text;
    final s = S.of(context);
    if (confirm.isEmpty) {
      confirmError = s.registerConfirmRequired;
    } else if (confirm != _newPwdCtrl.text) {
      confirmError = s.registerConfirmMismatch;
    }
    setState(() {
      _safeError = safeError;
      _newError = newError;
      _confirmError = confirmError;
    });
    return safeError == null && newError == null && confirmError == null;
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
    if (!_validateAllForSubmit()) {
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
    if (result.code == 20000) {
      await _kickOtherClients();
      await _showSuccessDialog();
      return;
    }

    ChatToast.toast(changeLoginPasswordResponseMessage(context, result.code));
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
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  inputFormatters: [
                    AuthInputFormatters.safePassword,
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
