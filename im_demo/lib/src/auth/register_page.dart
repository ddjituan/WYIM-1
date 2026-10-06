import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:laicai_chat/desktop/windows_toolbar.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:laicai_chat/src/auth/auto_login_storage.dart';
import 'package:laicai_chat/src/mine/switch_account/quick_account_model.dart';
import 'package:laicai_chat/src/mine/switch_account/quick_account_storage.dart';

import 'auth_form_fields.dart';
import 'auth_form_helpers.dart';
import 'auth_input_formatters.dart';
import 'auth_models.dart';
import 'auth_validators.dart';
import 'auth_widgets.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    Key? key,
    this.initialAccount,
    required this.onSubmit,
    this.onBack,
  }) : super(key: key);

  final String? initialAccount;
  final AuthSubmitCallback onSubmit;
  final VoidCallback? onBack;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _accountCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _safePasswordCtrl = TextEditingController();
  final TextEditingController _nicknameCtrl = TextEditingController();
  final TextEditingController _inviteCodeCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _accountFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _safePasswordFocus = FocusNode();
  final FocusNode _nicknameFocus = FocusNode();
  final FocusNode _inviteCodeFocus = FocusNode();
  String? _accountError;
  String? _passwordError;
  String? _safePasswordError;
  String? _nicknameError;
  String? _inviteCodeError;

  static const Color _primaryColor = Color(0xFF337EFF);
  final ValueNotifier<bool> _canSubmitNotifier = ValueNotifier(false);
  final AuthFormDebouncer _formDebouncer = AuthFormDebouncer();
  bool _agreed = true;
  bool _isSubmitting = false;
  static const double _footerScrollPadding = 96.0;

  static const bool _autoFillOnBackToLogin = true;
  String? _lastRegisteredAccount;
  String? _lastRegisteredPassword;

  @override
  void initState() {
    super.initState();
    _accountFocus.addListener(() => _onFieldFocusChanged(_accountFocus));
    _passwordFocus.addListener(() => _onFieldFocusChanged(_passwordFocus));
    _safePasswordFocus.addListener(() => _onFieldFocusChanged(_safePasswordFocus));
    _nicknameFocus.addListener(() => _onFieldFocusChanged(_nicknameFocus));
    _inviteCodeFocus.addListener(() => _onFieldFocusChanged(_inviteCodeFocus));
    _onFormChanged();
  }

  @override
  void dispose() {
    _formDebouncer.dispose();
    _canSubmitNotifier.dispose();
    _accountCtrl.dispose();
    _passwordCtrl.dispose();
    _safePasswordCtrl.dispose();
    _nicknameCtrl.dispose();
    _inviteCodeCtrl.dispose();
    _scrollController.dispose();
    _accountFocus.dispose();
    _passwordFocus.dispose();
    _safePasswordFocus.dispose();
    _nicknameFocus.dispose();
    _inviteCodeFocus.dispose();
    super.dispose();
  }

  void _onFieldFocusChanged(FocusNode node) {
    _formDebouncer.cancel();
    _refreshFieldErrors();
    if (node.hasFocus) {
      _ensureFieldVisible(node);
    }
  }

  void _onFormChanged() {
    _refreshCanSubmit();
    _formDebouncer.run(_refreshFieldErrors);
  }

  void _refreshCanSubmit() {
    final next = AuthFormReadiness.register(
      account: _accountCtrl.text,
      password: _passwordCtrl.text,
      safePassword: _safePasswordCtrl.text,
      nickname: _nicknameCtrl.text,
      needInviteCode: Global.useInviteCode,
      inviteCode: _inviteCodeCtrl.text,
      agreed: _agreed,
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
    final password = _passwordCtrl.text;
    final safePassword = _safePasswordCtrl.text;
    final nickname = _nicknameCtrl.text;
    final inviteCode = _inviteCodeCtrl.text.trim();

    String? accountError = _accountError;
    String? passwordError = _passwordError;
    String? safePasswordError = _safePasswordError;
    String? nicknameError = _nicknameError;
    String? inviteCodeError = _inviteCodeError;

    final accountFocused = _accountFocus.hasFocus || force;
    final passwordFocused = _passwordFocus.hasFocus || force;
    final safePasswordFocused = _safePasswordFocus.hasFocus || force;
    final nicknameFocused = _nicknameFocus.hasFocus || force;
    final inviteCodeFocused = _inviteCodeFocus.hasFocus || force;

    final shouldValidateAccount =
        accountFocused || force || _accountError != null;
    final shouldValidatePassword = passwordFocused ||
        force ||
        _passwordError != null ||
        (account.isNotEmpty &&
            (accountFocused || force || _accountError != null));
    final shouldValidateSafePassword = safePasswordFocused ||
        force ||
        _safePasswordError != null ||
        (password.isNotEmpty &&
            (passwordFocused || force || _passwordError != null)) ||
        (account.isNotEmpty &&
            (accountFocused || force || _accountError != null));
    final shouldValidateNickname =
        nicknameFocused || force || _nicknameError != null;
    final shouldValidateInviteCode =
        inviteCodeFocused || force || _inviteCodeError != null;

    if (shouldValidateAccount) {
      accountError = AuthValidators.validateAccount(
        context,
        account,
        allowEmpty: !force && !accountFocused && _accountError == null,
      );
    }
    if (shouldValidatePassword) {
      passwordError = AuthValidators.validatePassword(
        context,
        password,
        allowEmpty: !force && !passwordFocused && _passwordError == null,
        account: account,
      );
    }
    if (shouldValidateSafePassword) {
      safePasswordError = AuthValidators.validateSafePassword(
        context,
        safePassword,
        allowEmpty: !force && !safePasswordFocused && _safePasswordError == null,
        account: account,
        loginPassword: password,
      );
    }
    if (shouldValidateNickname) {
      nicknameError = AuthValidators.validateNickname(
        context,
        nickname,
        allowEmpty: !force && !nicknameFocused && _nicknameError == null,
      );
    }
    if (shouldValidateInviteCode) {
      if (!Global.useInviteCode) {
        inviteCodeError = null;
      } else if (inviteCode.isEmpty) {
        inviteCodeError = S.of(context).registerInviteCodeRule;
      } else {
        inviteCodeError = AuthValidators.validateInviteCode(
          context,
          inviteCode,
          allowEmpty: false,
        );
      }
    }

    if (accountError == _accountError &&
        passwordError == _passwordError &&
        safePasswordError == _safePasswordError &&
        nicknameError == _nicknameError &&
        inviteCodeError == _inviteCodeError) {
      return;
    }
    setState(() {
      _accountError = accountError;
      _passwordError = passwordError;
      _safePasswordError = safePasswordError;
      _nicknameError = nicknameError;
      _inviteCodeError = inviteCodeError;
    });
  }

  bool _validateAllForSubmit() {
    final account = _accountCtrl.text.trim();
    final password = _passwordCtrl.text;
    final safePassword = _safePasswordCtrl.text;
    final nickname = _nicknameCtrl.text;
    final inviteCode = _inviteCodeCtrl.text.trim();

    String? inviteCodeError;
    if (!Global.useInviteCode) {
      inviteCodeError = null;
    } else if (inviteCode.isEmpty) {
      inviteCodeError = S.of(context).registerInviteCodeRule;
    } else {
      inviteCodeError = AuthValidators.validateInviteCode(
        context,
        inviteCode,
        allowEmpty: false,
      );
    }

    final accountError = AuthValidators.validateAccount(
      context,
      account,
      allowEmpty: false,
    );
    final passwordError = AuthValidators.validatePassword(
      context,
      password,
      allowEmpty: false,
      account: account,
    );
    final safePasswordError = AuthValidators.validateSafePassword(
      context,
      safePassword,
      allowEmpty: false,
      account: account,
      loginPassword: password,
    );
    final nicknameError = AuthValidators.validateNickname(
      context,
      nickname,
      allowEmpty: false,
    );

    setState(() {
      _accountError = accountError;
      _passwordError = passwordError;
      _safePasswordError = safePasswordError;
      _nicknameError = nicknameError;
      _inviteCodeError = inviteCodeError;
    });

    return accountError == null &&
        passwordError == null &&
        safePasswordError == null &&
        nicknameError == null &&
        inviteCodeError == null &&
        _agreed;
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
      if (!_agreed) {
        ChatToast.toast(S.of(context).registerAgreementToast);
      }
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final account = _accountCtrl.text.trim().toLowerCase();
    final password = _passwordCtrl.text;
    final safePassword = _safePasswordCtrl.text;
    final nickname = _nicknameCtrl.text.trim();
    final inviteCode =
        Global.useInviteCode ? _inviteCodeCtrl.text.trim() : null;
    late AuthResult result;
    try {
      result = await widget.onSubmit(
        account,
        password,
        safePassword,
        nickname,
        inviteCode,
      );
    } catch (e) {
      result = AuthResult.failure(
        '${S.of(context).registerErrorPrefix}${e.toString()}',
      );
    }

    if (!mounted) {
      return;
    }

    if (result.success) {
      ChatToast.toast(S.of(context).registerSuccess);
      if (Platform.isIOS || Platform.isAndroid) {
        Navigator.of(context).pop({
          'account': account,
          'password': password,
        });
      } else {
        await AutoLoginStorage.save(
          account,
          password,
          rememberPassword: true,
        );
        final quickAccount = QuickAccount(
          account: account,
          password: password,
          rememberPassword: true,
          nickname: nickname,
          avatar: null,
          groupId: null,
          remark: null,
        );
        await QuickAccountStorage.upsertAccount(
          quickAccount,
          moveToTop: true,
        );
        if (_autoFillOnBackToLogin) {
          setState(() {
            _lastRegisteredAccount = account;
            _lastRegisteredPassword = password;
          });
        }
      }
    } else if (result.message != null && result.message!.isNotEmpty) {
      ChatToast.toast(result.message!);
    }

    setState(() {
      _isSubmitting = false;
    });
  }

  void _toggleAgreement(bool? value) {
    setState(() {
      _agreed = value ?? false;
    });
    _refreshCanSubmit();
  }

  void _handleBackToLogin() {
    if ((Platform.isWindows || Platform.isMacOS) &&
        _autoFillOnBackToLogin &&
        _lastRegisteredAccount != null) {
      Navigator.of(context).pop({
        'account': _lastRegisteredAccount!,
        'password': _lastRegisteredPassword ?? '',
      });
    } else {
      if (widget.onBack != null) {
        widget.onBack!();
      } else {
        Navigator.of(context).maybePop();
      }
    }
  }

  void _ensureFieldVisible(FocusNode node) {
    final context = node.context;
    if (context == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients || !node.hasFocus) {
        return;
      }
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        alignment: 0.3,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final bool isDesktop = AuthPageContainer.isDesktop;
    final double keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final bool isKeyboardVisible = keyboardInset > 0;
    final Widget content = SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Container(
          color: Colors.white,
          child: Column(
            children: [
              AuthHeader(
                leading: GestureDetector(
                  onTap: () => _handleBackToLogin(),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Color(0xFF337EFF),
                    size: 20,
                  ),
                ),
                actionText: s.registerActionHasAccount,
                onActionTap: () => _handleBackToLogin(),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: EdgeInsets.fromLTRB(
                    28,
                    6,
                    28,
                    6 + _footerScrollPadding + keyboardInset,
                  ),
                  child: AuthPageContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 30),
                        const AuthLogo(),
                        const SizedBox(height: 24),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AuthClearTextField(
                              controller: _accountCtrl,
                              focusNode: _accountFocus,
                              decoration: _inputDecoration(s.registerHintAccount),
                              textInputAction: Platform.isIOS
                                  ? TextInputAction.done
                                  : TextInputAction.none,
                              inputFormatters: [AuthInputFormatters.account],
                              onChanged: _onFormChanged,
                              onSubmitted: (_) => _passwordFocus.requestFocus(),
                            ),
                            _buildFieldError(_accountError),
                            const SizedBox(height: 12),
                            AuthObscuredTextField(
                              controller: _passwordCtrl,
                              focusNode: _passwordFocus,
                              decoration:
                                  _inputDecoration(s.registerHintPassword),
                              textInputAction: Platform.isIOS
                                  ? TextInputAction.done
                                  : TextInputAction.none,
                              onChanged: _onFormChanged,
                              onSubmitted: (_) =>
                                  _safePasswordFocus.requestFocus(),
                            ),
                            _buildFieldError(_passwordError),
                            const SizedBox(height: 12),
                            AuthObscuredTextField(
                              controller: _safePasswordCtrl,
                              focusNode: _safePasswordFocus,
                              decoration:
                                  _inputDecoration(s.registerHintSafePassword),
                              textInputAction: Platform.isIOS
                                  ? TextInputAction.done
                                  : TextInputAction.none,
                              inputFormatters: [
                                AuthInputFormatters.safePassword,
                              ],
                              onChanged: _onFormChanged,
                              onSubmitted: (_) => _nicknameFocus.requestFocus(),
                            ),
                            // Padding(
                            //   padding: const EdgeInsets.only(
                            //     left: 4.0,
                            //     top: 12,
                            //   ),
                            //   child: Text(s.registerSafeNote),
                            // ),
                            _buildFieldError(_safePasswordError),
                            const SizedBox(height: 12),
                            AuthClearTextField(
                              controller: _nicknameCtrl,
                              focusNode: _nicknameFocus,
                              maxLength: 64,
                              maxLengthEnforcement: MaxLengthEnforcement.none,
                              inputFormatters: const [
                                ComposingSafeLengthFormatter(64),
                              ],
                              decoration:
                                  _inputDecoration(s.registerNicknameHint),
                              textInputAction: Platform.isIOS
                                  ? TextInputAction.done
                                  : TextInputAction.none,
                              onChanged: _onFormChanged,
                              onSubmitted: (_) => Global.useInviteCode
                                  ? _inviteCodeFocus.requestFocus()
                                  : _handleSubmit(),
                            ),
                            _buildFieldError(_nicknameError),
                            if (Global.useInviteCode) ...[
                              const SizedBox(height: 12),
                              AuthClearTextField(
                                controller: _inviteCodeCtrl,
                                focusNode: _inviteCodeFocus,
                                decoration: _inputDecoration(
                                  S.of(context).registerInviteCode,
                                ),
                                textInputAction: Platform.isIOS
                                    ? TextInputAction.done
                                    : TextInputAction.none,
                                inputFormatters: [
                                  AuthInputFormatters.account,
                                ],
                                onChanged: _onFormChanged,
                                onSubmitted: (_) => _handleSubmit(),
                              ),
                              _buildFieldError(_inviteCodeError),
                            ],
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Row(
                        //   children: [
                        //     Checkbox(
                        //       value: _agreed,
                        //       onChanged: _toggleAgreement,
                        //       shape: RoundedRectangleBorder(
                        //         borderRadius: BorderRadius.circular(4),
                        //       ),
                        //       activeColor: const Color(0xFF337EFF),
                        //       materialTapTargetSize:
                        //           MaterialTapTargetSize.shrinkWrap,
                        //       visualDensity: const VisualDensity(
                        //           horizontal: -4, vertical: -4),
                        //     ),
                        //     Expanded(
                        //       child: Text.rich(
                        //         TextSpan(
                        //           text: s.registerAgreementPrefix,
                        //           style: const TextStyle(
                        //             fontSize: 13,
                        //             color: Color(0xFF4F5460),
                        //           ),
                        //           children: [
                        //             TextSpan(
                        //               text: s.registerAgreementLink,
                        //               style: const TextStyle(
                        //                 color: Color(0xFF337EFF),
                        //               ),
                        //             ),
                        //           ],
                        //         ),
                        //       ),
                        //     ),
                        //   ],
                        // ),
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
                                  backgroundColor: const Color(0xFF337EFF),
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
                                        s.registerButtonText,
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
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: isDesktop ? const Color(0xFFEFF1F4) : Colors.white,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Column(
            children: [
              WindowsToolbar(title: s.appName),
              Expanded(child: content),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: IgnorePointer(
              ignoring: true,
              child: AnimatedOpacity(
                opacity: isKeyboardVisible ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 200),
                child: Center(
                  child: Text(
                    s.loginVersionLabel('1.0.0'),
                    style: const TextStyle(
                      color: Color(0xFF9AA0A9),
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
