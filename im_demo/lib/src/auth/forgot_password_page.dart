import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:laicai_chat/desktop/windows_toolbar.dart';
import 'package:laicai_chat/l10n/S.dart';

import 'auth_form_fields.dart';
import 'auth_form_helpers.dart';
import 'auth_input_formatters.dart';
import 'auth_models.dart';
import 'auth_validators.dart';
import 'auth_widgets.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({
    Key? key,
    required this.onSubmit,
    this.onBack,
  }) : super(key: key);

  final AuthSubmitCallback onSubmit;
  final VoidCallback? onBack;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  static const Color _primaryColor = Color(0xFF337EFF);
  final TextEditingController _accountCtrl = TextEditingController();
  final TextEditingController _safePasswordCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();

  final FocusNode _accountFocus = FocusNode();
  final FocusNode _safePasswordFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  String? _accountError;
  String? _safePasswordError;
  String? _passwordError;
  String? _confirmError;

  final ValueNotifier<bool> _canSubmitNotifier = ValueNotifier(false);
  final AuthFormDebouncer _formDebouncer = AuthFormDebouncer();

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _accountFocus.addListener(() {
      if (_accountFocus.hasFocus) {
        _formDebouncer.cancel();
        _refreshFieldErrors();
      }
    });
    _safePasswordFocus.addListener(() {
      if (_safePasswordFocus.hasFocus) {
        _formDebouncer.cancel();
        _refreshFieldErrors();
      }
    });
    _passwordFocus.addListener(() {
      if (_passwordFocus.hasFocus) {
        _formDebouncer.cancel();
        _refreshFieldErrors();
      }
    });
    _confirmFocus.addListener(() {
      if (_confirmFocus.hasFocus) {
        _formDebouncer.cancel();
        _refreshFieldErrors();
      }
    });
    _onFormChanged();
  }

  @override
  void dispose() {
    _formDebouncer.dispose();
    _canSubmitNotifier.dispose();
    _accountCtrl.dispose();
    _safePasswordCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _accountFocus.dispose();
    _safePasswordFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _onFormChanged() {
    _refreshCanSubmit();
    _formDebouncer.run(_refreshFieldErrors);
  }

  void _refreshCanSubmit() {
    final next = AuthFormReadiness.forgotPassword(
      account: _accountCtrl.text,
      safePassword: _safePasswordCtrl.text,
      password: _passwordCtrl.text,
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
    final account = _accountCtrl.text.trim();
    final safePassword = _safePasswordCtrl.text;
    final password = _passwordCtrl.text;
    final confirm = _confirmCtrl.text;

    String? accountError = _accountError;
    String? safePasswordError = _safePasswordError;
    String? passwordError = _passwordError;
    String? confirmError = _confirmError;

    final accountFocused = _accountFocus.hasFocus || force;
    final safePasswordFocused = _safePasswordFocus.hasFocus || force;
    final passwordFocused = _passwordFocus.hasFocus || force;
    final confirmFocused = _confirmFocus.hasFocus || force;

    if (accountFocused) {
      accountError = AuthValidators.validateAccount(
        context,
        account,
        allowEmpty: !force && !accountFocused,
      );
    }
    if (safePasswordFocused) {
      safePasswordError = AuthValidators.validateSafePasswordLegacy(
        context,
        safePassword,
        allowEmpty: false,
        requiredMessage: S.of(context).forgotSafePasswordRequired,
      );
    }
    if (passwordFocused || (accountFocused && password.isNotEmpty)) {
      passwordError = AuthValidators.validatePassword(
        context,
        password,
        allowEmpty: !force && !passwordFocused,
        account: account,
        forNewPassword: true,
      );
    }
    if (confirmFocused) {
      if (confirm.isEmpty) {
        confirmError = S.of(context).forgotConfirmRequired;
      } else if (confirm != password) {
        confirmError = S.of(context).forgotConfirmMismatch;
      } else {
        confirmError = null;
      }
    }

    if (accountError == _accountError &&
        safePasswordError == _safePasswordError &&
        passwordError == _passwordError &&
        confirmError == _confirmError) {
      return;
    }
    setState(() {
      _accountError = accountError;
      _safePasswordError = safePasswordError;
      _passwordError = passwordError;
      _confirmError = confirmError;
    });
  }

  bool _validateAllForSubmit() {
    final account = _accountCtrl.text.trim();
    final safePassword = _safePasswordCtrl.text;
    final password = _passwordCtrl.text;
    final confirm = _confirmCtrl.text;

    final accountError = AuthValidators.validateAccount(
      context,
      account,
      allowEmpty: false,
    );
    final safePasswordError = AuthValidators.validateSafePasswordLegacy(
      context,
      safePassword,
      allowEmpty: false,
      requiredMessage: S.of(context).forgotSafePasswordRequired,
    );
    final passwordError = AuthValidators.validatePassword(
      context,
      password,
      allowEmpty: false,
      account: account,
      forNewPassword: true,
    );
    String? confirmError;
    if (confirm.isEmpty) {
      confirmError = S.of(context).forgotConfirmRequired;
    } else if (confirm != password) {
      confirmError = S.of(context).forgotConfirmMismatch;
    }

    setState(() {
      _accountError = accountError;
      _safePasswordError = safePasswordError;
      _passwordError = passwordError;
      _confirmError = confirmError;
    });

    return accountError == null &&
        safePasswordError == null &&
        passwordError == null &&
        confirmError == null;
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
        borderSide: const BorderSide(color: _primaryColor, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: _primaryColor, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: _primaryColor, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  Widget _buildFieldError(String? error) {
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
    if (!_validateAllForSubmit()) {
      return;
    }
    if (_isSubmitting) {
      return;
    }
    setState(() {
      _isSubmitting = true;
    });

    AuthResult result;
    try {
      result = await widget.onSubmit(
        _accountCtrl.text.trim().toLowerCase(),
        _passwordCtrl.text,
        _safePasswordCtrl.text,
      );
    } catch (e) {
      result = AuthResult.failure(
          '${S.of(context).forgotResetFailedPrefix}${e.toString()}');
    }

    if (!mounted) {
      return;
    }

    if (result.success) {
      final account = _accountCtrl.text.trim().toLowerCase();
      setState(() {
        _isSubmitting = false;
      });
      Navigator.of(context).pop(account);
      return;
    }

    if (result.message?.isNotEmpty == true) {
      ChatToast.toast(result.message!);
    }

    setState(() {
      _isSubmitting = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = AuthPageContainer.isDesktop;
    return Scaffold(
      backgroundColor: isDesktop ? const Color(0xFFEFF1F4) : Colors.white,
      body: Column(
        children: [
          WindowsToolbar(title: S.of(context).appName),
          Expanded(
            child: SafeArea(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusScope.of(context).unfocus(),
                child: Column(
                  children: [
                    AuthHeader(
                      leading: IconButton(
                        onPressed: widget.onBack ??
                            () => Navigator.of(context).maybePop(),
                        splashRadius: 20,
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          color: _primaryColor,
                          size: 20,
                        ),
                      ),
                      actionText: S.of(context).forgotActionBackToLogin,
                      onActionTap: () => Navigator.of(context).maybePop(),
                    ),
                    Expanded(
                      child: AuthPageContainer(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 18,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 40),
                              const AuthLogo(),
                              const SizedBox(height: 24),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AuthClearTextField(
                                    controller: _accountCtrl,
                                    focusNode: _accountFocus,
                                    decoration: _inputDecoration(
                                      S.of(context).forgotHintAccount,
                                    ),
                                    textInputAction: Platform.isIOS
                                        ? TextInputAction.done
                                        : TextInputAction.none,
                                    onChanged: _onFormChanged,
                                    onSubmitted: (_) =>
                                        _safePasswordFocus.requestFocus(),
                                  ),
                                  _buildFieldError(_accountError),
                                  const SizedBox(height: 12),
                                  AuthObscuredTextField(
                                    controller: _safePasswordCtrl,
                                    focusNode: _safePasswordFocus,
                                    decoration: _inputDecoration(
                                      S.of(context).forgotHintSafePassword,
                                    ),
                                    textInputAction: Platform.isIOS
                                        ? TextInputAction.done
                                        : TextInputAction.none,
                                    inputFormatters: [
                                      AuthInputFormatters.safePassword,
                                    ],
                                    onChanged: _onFormChanged,
                                    onSubmitted: (_) =>
                                        _passwordFocus.requestFocus(),
                                  ),
                                  _buildFieldError(_safePasswordError),
                                  const SizedBox(height: 12),
                                  AuthObscuredTextField(
                                    controller: _passwordCtrl,
                                    focusNode: _passwordFocus,
                                    decoration: _inputDecoration(
                                      S.of(context).forgotHintNewPassword,
                                    ),
                                    textInputAction: Platform.isIOS
                                        ? TextInputAction.done
                                        : TextInputAction.none,
                                    onChanged: _onFormChanged,
                                    onSubmitted: (_) =>
                                        _confirmFocus.requestFocus(),
                                  ),
                                  _buildFieldError(_passwordError),
                                  const SizedBox(height: 12),
                                  AuthObscuredTextField(
                                    controller: _confirmCtrl,
                                    focusNode: _confirmFocus,
                                    decoration: _inputDecoration(
                                      S.of(context).forgotHintConfirmPassword,
                                    ),
                                    textInputAction: Platform.isIOS
                                        ? TextInputAction.done
                                        : TextInputAction.none,
                                    onChanged: _onFormChanged,
                                    onSubmitted: (_) => _handleSubmit(),
                                  ),
                                  _buildFieldError(_confirmError),
                                ],
                              ),
                              const SizedBox(height: 24),
                              ValueListenableBuilder<bool>(
                                valueListenable: _canSubmitNotifier,
                                builder: (context, canSubmit, _) {
                                  return SizedBox(
                                    height: 48,
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: (!canSubmit || _isSubmitting)
                                          ? null
                                          : _handleSubmit,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _primaryColor,
                                        disabledBackgroundColor:
                                            const Color(0xFFD5D8DC),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      child: _isSubmitting
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                        Color>(
                                                  Colors.white,
                                                ),
                                              ),
                                            )
                                          : Text(
                                              S.of(context).forgotButtonReset,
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
                              const SizedBox(height: 36),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
