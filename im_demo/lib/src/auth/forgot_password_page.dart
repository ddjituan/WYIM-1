import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:im_demo/desktop/windows_toolbar.dart';
import 'package:im_demo/l10n/S.dart';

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
  static final RegExp _safePasswordRegex = RegExp(r'^\d{8}$');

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

  bool _showSafePassword = false;
  bool _showPassword = false;
  bool _showConfirmPassword = false;

  bool _isSubmitting = false;
  bool _canSubmit = false;

  @override
  void initState() {
    super.initState();
    _accountCtrl.addListener(_updateSubmitState);
    _safePasswordCtrl.addListener(_updateSubmitState);
    _passwordCtrl.addListener(_updateSubmitState);
    _confirmCtrl.addListener(_updateSubmitState);
    _accountFocus.addListener(() {
      if (_accountFocus.hasFocus) {
        _validateAccount();
      }
    });
    _safePasswordFocus.addListener(() {
      if (_safePasswordFocus.hasFocus) {
        _validateSafePassword();
      }
    });
    _passwordFocus.addListener(() {
      if (_passwordFocus.hasFocus) {
        _validatePassword();
      }
    });
    _confirmFocus.addListener(() {
      if (_confirmFocus.hasFocus) {
        _validateConfirm();
      }
    });
    _updateSubmitState();
  }

  @override
  void dispose() {
    _accountCtrl.removeListener(_updateSubmitState);
    _safePasswordCtrl.removeListener(_updateSubmitState);
    _passwordCtrl.removeListener(_updateSubmitState);
    _confirmCtrl.removeListener(_updateSubmitState);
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

  void _updateSubmitState() {
    final accountValid = AuthValidators.isAccountValid(
      context,
      _accountCtrl.text.trim(),
    );
    final safeValid = _isSafePasswordValid(_safePasswordCtrl.text);
    final passwordValid =
        AuthValidators.isPasswordValid(context, _passwordCtrl.text);
    final confirmValid =
        _confirmCtrl.text.isNotEmpty && _confirmCtrl.text == _passwordCtrl.text;
    if (!mounted) {
      return;
    }
    setState(() {
      _canSubmit = accountValid && safeValid && passwordValid && confirmValid;
    });
    if (_accountFocus.hasFocus) {
      _validateAccount();
    }
    if (_safePasswordFocus.hasFocus) {
      _validateSafePassword();
    }
    if (_passwordFocus.hasFocus) {
      _validatePassword();
    }
    if (_confirmFocus.hasFocus) {
      _validateConfirm();
    }
  }

  bool _validateAccount({bool force = false}) {
    final account = _accountCtrl.text.trim();
    final error =
        AuthValidators.validateAccount(context, account, allowEmpty: !force);
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _accountError = error;
    });
    return error == null;
  }

  bool _validateSafePassword({bool force = false}) {
    final safePassword = _safePasswordCtrl.text;
    String? error;
    if (safePassword.isEmpty) {
      error = force ? S.of(context).forgotSafePasswordRequired : null;
    } else if (!_safePasswordRegex.hasMatch(safePassword)) {
      error = S.of(context).forgotSafePasswordDigitsOnly;
    } else if (_isRepeatedDigits(safePassword) ||
        _isSequentialDigits(safePassword)) {
      error = S.of(context).forgotSafePasswordDigitsRule;
    }
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _safePasswordError = error;
    });
    return error == null;
  }

  bool _validatePassword({bool force = false}) {
    final password = _passwordCtrl.text;
    final error =
        AuthValidators.validatePassword(context, password, allowEmpty: !force);
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _passwordError = error;
    });
    return error == null;
  }

  bool _validateConfirm({bool force = false}) {
    final confirm = _confirmCtrl.text;
    String? error;
    if (confirm.isEmpty) {
      error = force ? S.of(context).forgotConfirmRequired : null;
    } else if (confirm != _passwordCtrl.text) {
      error = S.of(context).forgotConfirmMismatch;
    }
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _confirmError = error;
    });
    return error == null;
  }

  bool _isSafePasswordValid(String value) {
    if (!_safePasswordRegex.hasMatch(value)) {
      return false;
    }
    if (_isRepeatedDigits(value) || _isSequentialDigits(value)) {
      return false;
    }
    return true;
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

  Widget _buildPasswordSuffix({
    required bool isVisible,
    required VoidCallback onToggle,
    required TextEditingController controller,
    required BuildContext context,
  }) {
    if (controller.text.isEmpty) {
      return const SizedBox.shrink();
    }
    final widgets = <Widget>[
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
            color: isVisible
                ? Theme.of(context).primaryColor
                : const Color(0xFFB8BCC4),
          ),
        ),
      ),
      const SizedBox(width: 12),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        ...widgets,
        const SizedBox(width: 4),
      ],
    );
  }

  Widget? _buildClearSuffix(TextEditingController controller) {
    if (controller.text.isEmpty) {
      return null;
    }
    return IconButton(
      splashRadius: 18,
      onPressed: () {
        controller.clear();
        _updateSubmitState();
      },
      icon: const Icon(Icons.close, size: 18, color: Color(0xFFB8BCC4)),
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
    final accountValid = _validateAccount(force: true);
    final safeValid = _validateSafePassword(force: true);
    final passwordValid = _validatePassword(force: true);
    final confirmValid = _validateConfirm(force: true);
    if (!accountValid || !safeValid || !passwordValid || !confirmValid) {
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
                                  TextField(
                                    controller: _accountCtrl,
                                    focusNode: _accountFocus,
                                    decoration: _inputDecoration(
                                      S.of(context).forgotHintAccount,
                                    ).copyWith(
                                      suffixIcon:
                                          _buildClearSuffix(_accountCtrl),
                                    ),
                                    textInputAction: Platform.isIOS
                                        ? TextInputAction.done
                                        : TextInputAction.none,
                                    // inputFormatters: [
                                    //   AuthInputFormatters.account,
                                    // ],
                                    onSubmitted: (_) =>
                                        _safePasswordFocus.requestFocus(),
                                  ),
                                  _buildFieldError(_accountError),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _safePasswordCtrl,
                                    focusNode: _safePasswordFocus,
                                    decoration: _inputDecoration(
                                      S.of(context).forgotHintSafePassword,
                                    ).copyWith(
                                      suffixIcon: _buildPasswordSuffix(
                                        isVisible: _showSafePassword,
                                        onToggle: () {
                                          _showSafePassword =
                                              !_showSafePassword;
                                        },
                                        controller: _safePasswordCtrl,
                                        context: context,
                                      ),
                                    ),
                                    obscureText: !_showSafePassword,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: false,
                                      signed: false,
                                    ),
                                    textInputAction: Platform.isIOS
                                        ? TextInputAction.done
                                        : TextInputAction.none,
                                    inputFormatters: [
                                      AuthInputFormatters.safePassword,
                                    ],
                                    onSubmitted: (_) =>
                                        _passwordFocus.requestFocus(),
                                  ),
                                  _buildFieldError(_safePasswordError),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _passwordCtrl,
                                    focusNode: _passwordFocus,
                                    decoration: _inputDecoration(
                                      S.of(context).forgotHintNewPassword,
                                    ).copyWith(
                                      suffixIcon: _buildPasswordSuffix(
                                        isVisible: _showPassword,
                                        onToggle: () {
                                          _showPassword = !_showPassword;
                                        },
                                        controller: _passwordCtrl,
                                        context: context,
                                      ),
                                    ),
                                    obscureText: !_showPassword,
                                    textInputAction: Platform.isIOS
                                        ? TextInputAction.done
                                        : TextInputAction.none,
                                    onSubmitted: (_) =>
                                        _confirmFocus.requestFocus(),
                                  ),
                                  _buildFieldError(_passwordError),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _confirmCtrl,
                                    focusNode: _confirmFocus,
                                    decoration: _inputDecoration(
                                      S.of(context).forgotHintConfirmPassword,
                                    ).copyWith(
                                      suffixIcon: _buildPasswordSuffix(
                                        isVisible: _showConfirmPassword,
                                        onToggle: () {
                                          _showConfirmPassword =
                                              !_showConfirmPassword;
                                        },
                                        controller: _confirmCtrl,
                                        context: context,
                                      ),
                                    ),
                                    obscureText: !_showConfirmPassword,
                                    textInputAction: Platform.isIOS
                                        ? TextInputAction.done
                                        : TextInputAction.none,
                                    onSubmitted: (_) => _handleSubmit(),
                                  ),
                                  _buildFieldError(_confirmError),
                                ],
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                height: 48,
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: (!_canSubmit || _isSubmitting)
                                      ? null
                                      : _handleSubmit,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _primaryColor,
                                    disabledBackgroundColor:
                                        const Color(0xFFD5D8DC),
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
                                                AlwaysStoppedAnimation<Color>(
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
