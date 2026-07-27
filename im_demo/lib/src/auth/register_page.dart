import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:im_demo/desktop/windows_toolbar.dart';
import 'package:im_demo/l10n/S.dart';
import 'package:im_demo/src/auth/auto_login_storage.dart';
import 'package:im_demo/src/mine/switch_account/quick_account_model.dart';
import 'package:im_demo/src/mine/switch_account/quick_account_storage.dart';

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
  static final RegExp _safePasswordRegex = RegExp(r'^\d{8}$');
  bool _agreed = true;
  bool _isSubmitting = false;
  bool _canSubmit = false;
  bool _showPassword = false;
  bool _showSafePassword = false;
  static const double _footerScrollPadding = 96.0;

  static const bool _autoFillOnBackToLogin = true;
  String? _lastRegisteredAccount;
  String? _lastRegisteredPassword;

  @override
  void initState() {
    super.initState();
    _accountCtrl.addListener(_updateSubmitState);
    _passwordCtrl.addListener(_updateSubmitState);
    _safePasswordCtrl.addListener(_updateSubmitState);
    _nicknameCtrl.addListener(_updateSubmitState);
    _inviteCodeCtrl.addListener(_updateSubmitState);
    _accountFocus.addListener(() {
      if (_accountFocus.hasFocus) {
        _validateAccount();
        _ensureFieldVisible(_accountFocus);
      }
    });
    _passwordFocus.addListener(() {
      if (_passwordFocus.hasFocus) {
        _validatePassword();
        _ensureFieldVisible(_passwordFocus);
      }
    });
    _safePasswordFocus.addListener(() {
      if (_safePasswordFocus.hasFocus) {
        _validateSafePassword();
        _ensureFieldVisible(_safePasswordFocus);
      }
    });
    _nicknameFocus.addListener(() {
      if (_nicknameFocus.hasFocus) {
        _validateNickname();
        _ensureFieldVisible(_nicknameFocus);
      }
    });
    _inviteCodeFocus.addListener(() {
      if (_inviteCodeFocus.hasFocus) {
        _validateInviteCode();
        _ensureFieldVisible(_inviteCodeFocus);
      }
    });
    _updateSubmitState();
  }

  @override
  void dispose() {
    _accountCtrl.removeListener(_updateSubmitState);
    _passwordCtrl.removeListener(_updateSubmitState);
    _safePasswordCtrl.removeListener(_updateSubmitState);
    _nicknameCtrl.removeListener(_updateSubmitState);
    _inviteCodeCtrl.removeListener(_updateSubmitState);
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

  void _updateSubmitState() {
    final accountValid = AuthValidators.isAccountValid(
      context,
      _accountCtrl.text.trim(),
    );
    final passwordValid =
        AuthValidators.isPasswordValid(context, _passwordCtrl.text);
    final safePasswordValid = _isSafePasswordValid(_safePasswordCtrl.text);
    final nicknameValid = _nicknameCtrl.text.trim().isNotEmpty;
    final inviteCodeValid =
        !Global.useInviteCode || _inviteCodeCtrl.text.trim().isNotEmpty;
    final next = accountValid &&
        passwordValid &&
        safePasswordValid &&
        nicknameValid &&
        inviteCodeValid &&
        _agreed;
    if (!mounted) {
      return;
    }
    setState(() {
      _canSubmit = next;
    });
    if (_accountFocus.hasFocus) {
      _validateAccount();
    }
    if (_passwordFocus.hasFocus) {
      _validatePassword();
    }
    if (_safePasswordFocus.hasFocus) {
      _validateSafePassword();
    }
    if (_nicknameFocus.hasFocus) {
      _validateNickname();
    }
    if (_inviteCodeFocus.hasFocus) {
      _validateInviteCode();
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

  bool _validateSafePassword({bool force = false}) {
    final safePassword = _safePasswordCtrl.text;
    String? error;
    if (safePassword.isEmpty) {
      error = force ? S.of(context).forgotSafePasswordRequired : null;
    } else if (!_safePasswordRegex.hasMatch(safePassword)) {
      error = S.of(context).forgotSafePasswordDigitsOnly;
    } else if (!_isSafePasswordValid(safePassword)) {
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

  bool _validateNickname({bool force = false}) {
    final nickname = _nicknameCtrl.text.trim();
    String? error;
    if (nickname.isEmpty) {
      error = force ? S.of(context).registerNicknameHint : null;
    }
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _nicknameError = error;
    });
    return error == null;
  }

  bool _validateInviteCode({bool force = false}) {
    final inviteCode = _inviteCodeCtrl.text.trim();
    String? error;
    if (!Global.useInviteCode) {
      error = null;
    } else if (inviteCode.isEmpty) {
      error = force ? S.of(context).registerInviteCodeRule : null;
    } else {
      error = AuthValidators.validateInviteCode(
        context,
        inviteCode,
        allowEmpty: false,
      );
    }
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _inviteCodeError = error;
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

  Widget _buildPasswordSuffix({
    required bool isVisible,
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
      children: actions,
      mainAxisAlignment: MainAxisAlignment.end,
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
    final passwordValid = _validatePassword(force: true);
    final safePasswordValid = _validateSafePassword(force: true);
    final nicknameValid = _validateNickname(force: true);
    final inviteCodeValid = _validateInviteCode(force: true);
    if (!accountValid ||
        !passwordValid ||
        !safePasswordValid ||
        !nicknameValid ||
        !inviteCodeValid ||
        !_agreed) {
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
    _updateSubmitState();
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
                            TextField(
                              controller: _accountCtrl,
                              focusNode: _accountFocus,
                              decoration:
                                  _inputDecoration(s.registerHintAccount)
                                      .copyWith(
                                suffixIcon: _buildClearSuffix(_accountCtrl),
                              ),
                              textInputAction: Platform.isIOS
                                  ? TextInputAction.done
                                  : TextInputAction.none,
                              inputFormatters: [AuthInputFormatters.account],
                              onSubmitted: (_) => _passwordFocus.requestFocus(),
                            ),
                            _buildFieldError(_accountError),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _passwordCtrl,
                              focusNode: _passwordFocus,
                              decoration:
                                  _inputDecoration(s.registerHintPassword)
                                      .copyWith(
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
                                  _safePasswordFocus.requestFocus(),
                            ),
                            _buildFieldError(_passwordError),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _safePasswordCtrl,
                              focusNode: _safePasswordFocus,
                              decoration:
                                  _inputDecoration(s.registerHintSafePassword)
                                      .copyWith(
                                suffixIcon: _buildPasswordSuffix(
                                  isVisible: _showSafePassword,
                                  onToggle: () {
                                    _showSafePassword = !_showSafePassword;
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
                            TextField(
                              controller: _nicknameCtrl,
                              focusNode: _nicknameFocus,
                              maxLength: 64,
                              maxLengthEnforcement: MaxLengthEnforcement.none,
                              inputFormatters: const [
                                ComposingSafeLengthFormatter(64),
                              ],
                              decoration:
                                  _inputDecoration(s.registerNicknameHint)
                                      .copyWith(
                                suffixIcon: _buildClearSuffix(_nicknameCtrl),
                              ),
                              textInputAction: Platform.isIOS
                                  ? TextInputAction.done
                                  : TextInputAction.none,
                              onSubmitted: (_) => Global.useInviteCode
                                  ? _inviteCodeFocus.requestFocus()
                                  : _handleSubmit(),
                            ),
                            _buildFieldError(_nicknameError),
                            if (Global.useInviteCode) ...[
                              const SizedBox(height: 12),
                              TextField(
                                controller: _inviteCodeCtrl,
                                focusNode: _inviteCodeFocus,
                                decoration: _inputDecoration(
                                        S.of(context).registerInviteCode)
                                    .copyWith(
                                  suffixIcon:
                                      _buildClearSuffix(_inviteCodeCtrl),
                                ),
                                textInputAction: Platform.isIOS
                                    ? TextInputAction.done
                                    : TextInputAction.none,
                                inputFormatters: [
                                  AuthInputFormatters.account,
                                ],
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
                        SizedBox(
                          height: 48,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: (!_canSubmit || _isSubmitting)
                                ? null
                                : _handleSubmit,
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
                                      valueColor: AlwaysStoppedAnimation<Color>(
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
