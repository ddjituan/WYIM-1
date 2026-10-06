import 'dart:convert';
import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:laicai_chat/l10n/S.dart';

import '../../auth/auth_form_fields.dart';
import '../../auth/auth_form_helpers.dart';
import '../../auth/auth_input_formatters.dart';
import '../../auth/auth_response_messages.dart';
import '../../auth/auth_validators.dart';

class SecurityChangeSafePasswordPage extends StatefulWidget {
  const SecurityChangeSafePasswordPage({Key? key}) : super(key: key);

  @override
  State<SecurityChangeSafePasswordPage> createState() =>
      _SecurityChangeSafePasswordPageState();
}

class _SecurityChangeSafePasswordPageState
    extends State<SecurityChangeSafePasswordPage> {
  final TextEditingController _oldPwdCtrl = TextEditingController();
  final TextEditingController _newPwdCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  final FocusNode _oldFocus = FocusNode();
  final FocusNode _newFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  String? _oldError;
  String? _newError;
  String? _confirmError;

  final ValueNotifier<bool> _canSubmitNotifier = ValueNotifier(false);
  final AuthFormDebouncer _formDebouncer = AuthFormDebouncer();

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _formDebouncer.dispose();
    _canSubmitNotifier.dispose();
    _oldPwdCtrl.dispose();
    _newPwdCtrl.dispose();
    _confirmCtrl.dispose();
    _oldFocus.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _onFormChanged() {
    _refreshCanSubmit();
    _formDebouncer.run(_refreshFieldErrors);
  }

  void _refreshCanSubmit() {
    final next = AuthFormReadiness.safePasswordChange(
      oldPassword: _oldPwdCtrl.text,
      newPassword: _newPwdCtrl.text,
      confirm: _confirmCtrl.text,
    );
    if (_canSubmitNotifier.value != next) {
      _canSubmitNotifier.value = next;
    }
  }

  void _refreshFieldErrors({bool force = false}) {
    if (!mounted) {
      return;
    }
    final oldError = _oldErrorFor(force: force);
    final newError = _newErrorFor(force: force);
    final confirmError = _confirmErrorFor(force: force);
    if (oldError == _oldError &&
        newError == _newError &&
        confirmError == _confirmError) {
      return;
    }
    setState(() {
      _oldError = oldError;
      _newError = newError;
      _confirmError = confirmError;
    });
  }

  String? _oldErrorFor({required bool force}) {
    if (!force && !_oldFocus.hasFocus) {
      return _oldError;
    }
    return AuthValidators.validateSafePasswordLegacy(
      context,
      _oldPwdCtrl.text,
      allowEmpty: !force,
      requiredMessage:
          force ? S.of(context).changeSafePasswordOldRequired : null,
    );
  }

  String? _newErrorFor({required bool force}) {
    if (!force && !_newFocus.hasFocus) {
      return _newError;
    }
    final value = _newPwdCtrl.text;
    final error = AuthValidators.validateChangeSafePassword(
      context,
      value,
      allowEmpty: !force,
      account: IMKitClient.account(),
    );
    if (error == null && value.isNotEmpty && value == _oldPwdCtrl.text) {
      return S.of(context).changeSafePasswordNewSameAsOld;
    }
    return error;
  }

  String? _confirmErrorFor({required bool force}) {
    if (!force && !_confirmFocus.hasFocus) {
      return _confirmError;
    }
    final value = _confirmCtrl.text.trim();
    final s = S.of(context);
    if (value.isEmpty) {
      return force ? s.registerConfirmRequired : null;
    }
    if (value != _newPwdCtrl.text.trim()) {
      return s.registerConfirmMismatch;
    }
    return null;
  }

  bool _validateAllForSubmit() {
    final oldError = _oldErrorFor(force: true);
    final newError = _newErrorFor(force: true);
    final confirmError = _confirmErrorFor(force: true);
    setState(() {
      _oldError = oldError;
      _newError = newError;
      _confirmError = confirmError;
    });
    return oldError == null && newError == null && confirmError == null;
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

    await Future<void>.delayed(const Duration(milliseconds: 300));

    final params = NIMUserUpdateParam(
        serverExtension: jsonEncode({
      'action': 'update_safe_pwd',
      'old_pwd': _oldPwdCtrl.text.trim(),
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
      ChatToast.toast(s.changeSafePasswordSuccess);

      Navigator.of(context).pop(_newPwdCtrl.text.trim());
      return;
    }

    ChatToast.toast(changeSafePasswordResponseMessage(context, result.code));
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
          s.changeSafePasswordTitle,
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
                AuthObscuredTextField(
                  controller: _oldPwdCtrl,
                  focusNode: _oldFocus,
                  decoration: _inputDecoration(s.changeSafePasswordOldHint),
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  inputFormatters: [
                    AuthInputFormatters.safePassword,
                  ],
                  onChanged: _onFormChanged,
                  onSubmitted: (_) => _newFocus.requestFocus(),
                ),
                _buildError(_oldError),
                const SizedBox(height: 12),
                AuthObscuredTextField(
                  controller: _newPwdCtrl,
                  focusNode: _newFocus,
                  decoration: _inputDecoration(s.changeSafePasswordNewHint),
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  inputFormatters: [
                    AuthInputFormatters.safePassword,
                  ],
                  onChanged: _onFormChanged,
                  onSubmitted: (_) => _confirmFocus.requestFocus(),
                ),
                _buildError(_newError),
                const SizedBox(height: 12),
                AuthObscuredTextField(
                  controller: _confirmCtrl,
                  focusNode: _confirmFocus,
                  decoration: _inputDecoration(s.changeSafePasswordConfirmHint),
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  inputFormatters: [
                    AuthInputFormatters.safePassword,
                  ],
                  onChanged: _onFormChanged,
                  onSubmitted: (_) => _handleSubmit(),
                ),
                _buildError(_confirmError),
                const SizedBox(height: 32),
                ValueListenableBuilder<bool>(
                  valueListenable: _canSubmitNotifier,
                  builder: (context, canSubmit, _) {
                    return SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed:
                            !canSubmit || _isSubmitting ? null : _handleSubmit,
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
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
