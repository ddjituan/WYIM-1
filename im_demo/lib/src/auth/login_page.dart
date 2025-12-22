import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:im_demo/src/mine/setting/language_setting.dart';
import 'package:im_demo/src/home/splash_page.dart';
import 'package:im_demo/src/mine/service/service_list_page.dart';
import 'package:im_demo/src/mine/service/service_repository.dart';
import 'package:nim_chatkit/repo/config_repo.dart';
import 'package:nim_searchkit_ui/helper/navigation_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:netease_common_ui/base/default_language.dart';

import 'package:im_demo/desktop/windows_toolbar.dart';
import 'package:im_demo/l10n/S.dart';
import 'package:tray_manager/tray_manager.dart';

import 'auth_input_formatters.dart';
import 'auth_models.dart';
import 'auth_validators.dart';
import 'auth_widgets.dart';
import 'forgot_password_page.dart';
import 'register_page.dart';

const String languageSystem = 'system';

class LoginPage extends StatefulWidget {
  const LoginPage({
    Key? key,
    required this.onSubmit,
    required this.onRegister,
    this.onBack,
    this.onResetPassword,
    this.initialAccount,
    this.initialPassword,
    this.showServiceButton = true,
  }) : super(key: key);

  final AuthSubmitCallback onSubmit;
  final AuthSubmitCallback onRegister;
  final VoidCallback? onBack;
  final AuthSubmitCallback? onResetPassword;
  final String? initialAccount;
  final String? initialPassword;
  final bool showServiceButton;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const String _rememberKey = 'auth_remember_password';
  static const String _accountKey = 'auth_saved_account';
  static const String _passwordKey = 'auth_saved_password';

  final TextEditingController _accountCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _accountFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  String? _accountError;
  String? _passwordError;

  static const Color _primaryColor = Color(0xFF337EFF);
  bool _rememberPassword = false;
  bool _isSubmitting = false;
  bool _canSubmit = false;
  bool _showPassword = false;
  static const double _footerScrollPadding = 96.0;

  String selectedLanguage = languageSystem;
  String? _serviceRemark;

  @override
  void initState() {
    super.initState();
    initLanguage();
    _loadCurrentService();
    _accountCtrl.addListener(_updateSubmitState);
    _passwordCtrl.addListener(_updateSubmitState);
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
    if (widget.initialAccount != null) {
      _accountCtrl.text = widget.initialAccount!;
    }
    if (widget.initialPassword != null) {
      _passwordCtrl.text = widget.initialPassword!;
    }
    if (widget.initialAccount != null || widget.initialPassword != null) {
      _updateSubmitState();
    } else {
      _loadRememberedCredentials();
    }
  }

  void initLanguage() async {
    final saveLanguage = await ConfigRepo.getLanguage();
    if (!mounted) {
      return;
    }
    if (saveLanguage?.isNotEmpty == true) {
      selectedLanguage = saveLanguage!;
    } else {
      selectedLanguage = languageSystem;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _accountCtrl.removeListener(_updateSubmitState);
    _passwordCtrl.removeListener(_updateSubmitState);
    _accountCtrl.dispose();
    _passwordCtrl.dispose();
    _scrollController.dispose();
    _accountFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _updateSubmitState() {
    final account = _accountCtrl.text.trim();
    final password = _passwordCtrl.text;
    final valid = AuthValidators.isAccountValid(context, account) &&
        AuthValidators.isPasswordValid(context, password);
    if (!mounted) {
      return;
    }
    setState(() {
      _canSubmit = valid;
    });
    if (_accountFocus.hasFocus) {
      _validateAccount();
    }
    if (_passwordFocus.hasFocus) {
      _validatePassword();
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

  Future<void> _loadRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool(_rememberKey) ?? false;
    final account = remember ? prefs.getString(_accountKey) : null;
    final password = remember ? prefs.getString(_passwordKey) : null;
    if (!mounted) {
      return;
    }
    setState(() {
      _rememberPassword = remember;
      if (account != null) {
        _accountCtrl.text = account;
      }
      if (password != null) {
        _passwordCtrl.text = password;
      }
    });
    _updateSubmitState();
  }

  Future<void> _saveRememberedCredentials(
      String account, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberKey, true);
    await prefs.setString(_accountKey, account);
    await prefs.setString(_passwordKey, password);
  }

  Future<void> _clearRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberKey, false);
    await prefs.remove(_accountKey);
    await prefs.remove(_passwordKey);
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    final accountValid = _validateAccount(force: true);
    final passwordValid = _validatePassword(force: true);
    if (!accountValid || !passwordValid) {
      return;
    }
    setState(() {
      _isSubmitting = true;
    });
    final account = _accountCtrl.text.trim().toLowerCase();
    final password = _passwordCtrl.text;

    late AuthResult result;
    try {
      result = await widget.onSubmit(account, password);
    } catch (e) {
      print("ddd==$e");
      result = AuthResult.failure(
        '${S.of(context).loginErrorPrefix}${e.toString()}',
      );
    }
    if (!mounted) {
      return;
    }
    if (result.success) {
      if (_rememberPassword) {
        await _saveRememberedCredentials(account, password);
      } else {
        await _clearRememberedCredentials();
      }
    } else if (result.message != null && result.message!.isNotEmpty) {
      ChatToast.toast(result.message!);
    }
    if (mounted) {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  Future<void> _openRegister() async {
    final account = _accountCtrl.text.trim();
    final resultAccount = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => RegisterPage(
          initialAccount: account,
          onBack: widget.onBack,
          onSubmit: widget.onRegister,
        ),
      ),
    );
    if (resultAccount != null && resultAccount.isNotEmpty) {
      setState(() {
        _accountCtrl.text = resultAccount;
        if (_rememberPassword) {
          _passwordCtrl.clear();
        }
      });
      _updateSubmitState();
    }
  }

  Future<void> _openForgotPassword() async {
    FocusScope.of(context).unfocus();
    final resetCallback = widget.onResetPassword ?? _defaultResetPassword;
    final resultAccount = await Navigator.of(context).push<String?>(
      MaterialPageRoute(
        builder: (_) => ForgotPasswordPage(
          onSubmit: resetCallback,
          onBack: widget.onBack,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    if (resultAccount != null && resultAccount.isNotEmpty) {
      setState(() {
        _accountCtrl.text = resultAccount;
        _passwordCtrl.clear();
      });
      _updateSubmitState();
      ChatToast.toast(S.of(context).loginResetSuccess);
    }
  }

  Future<AuthResult> _defaultResetPassword(
    String account,
    String password, [
    String? safePassword,
    String? _nickname,
  ]) async {
    return AuthResult(
      success: false,
      message: S.of(context).loginResetUnsupported,
    );
  }

  void _toggleRemember(bool? value) {
    final newValue = value ?? false;
    setState(() {
      _rememberPassword = newValue;
    });
    if (!newValue) {
      _clearRememberedCredentials();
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

  Widget _buildPasswordSuffix() {
    final List<Widget> actions = [
      SizedBox(
        width: 4,
      ),
      InkWell(
        onTap: () {
          setState(() {
            _showPassword = !_showPassword;
          });
        },
        child: Container(
          color: Colors.transparent,
          height: 40,
          child: Icon(
            Icons.visibility_outlined,
            size: 20,
            color: _showPassword
                ? Theme.of(context).primaryColor
                : const Color(0xFFB8BCC4),
          ),
        ),
      ),
      SizedBox(
        width: 12,
      ),
    ];
    if (_passwordCtrl.text.isNotEmpty) {
      actions.insert(
        0,
        InkWell(
          onTap: () {
            _passwordCtrl.clear();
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
      );
    }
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

  String _getSelectedLanguageText() {
    if (selectedLanguage == languageSystem) {
      return S.of(context).languageFollowSystem;
    } else if (selectedLanguage == languageZh) {
      return S.of(context).languageChinese;
    } else if (selectedLanguage == 'vi') {
      return S.of(context).languageVietnamese;
    } else {
      return S.of(context).languageEnglish;
    }
  }

  Future<void> _openLanguageSetting() async {
    await NavigationHelper.pushPage(
      context,
      (context) => LanguageSettingPage(
        backPageBuilder: (_) => const SplashPage(),
      ),
    );
  }

  Future<void> _openServiceSetting() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ServiceListPage(),
      ),
    );
    await _loadCurrentService();
  }

  Future<void> _loadCurrentService() async {
    final service = await ServiceRepository.currentService();
    if (!mounted) {
      return;
    }
    setState(() {
      _serviceRemark =
          (service?.remark.isNotEmpty == true) ? service!.remark : null;
    });
  }

  Locale? _trayLocale;
  bool get _isDesktop => !kIsWeb && (Platform.isWindows || Platform.isMacOS);

  Future<void> _refreshTrayMenu(BuildContext context) async {
    if (!_isDesktop) {
      return;
    }
    final locale = Localizations.localeOf(context);
    if (_trayLocale == locale) {
      return;
    }
    _trayLocale = locale;
    final s = S.of(context);
    await trayManager.setToolTip(s.appName);
    final menu = Menu(
      items: [
        MenuItem(key: 'show', label: s.trayMenuShow),
        MenuItem.separator(),
        MenuItem(key: 'exit', label: s.trayMenuExit),
      ],
    );
    await trayManager.setContextMenu(menu);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refreshTrayMenu(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final bool isDesktop = AuthPageContainer.isDesktop;
    final double keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final bool isKeyboardVisible = keyboardInset > 0;
    final languageText = _getSelectedLanguageText();
    final Widget content = SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Container(
          color: Colors.white,
          child: Column(
            children: [
              AuthHeader(
                leading: widget.onBack != null
                    ? IconButton(
                        onPressed: widget.onBack,
                        splashRadius: 20,
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          color: Color(0xFF337EFF),
                          size: 20,
                        ),
                      )
                    : null,
                actionText: s.loginActionNoAccount,
                onActionTap: _openRegister,
                actions: [
                  if (widget.showServiceButton && isDesktop)
                    GestureDetector(
                      onTap: _openServiceSetting,
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        constraints: BoxConstraints(
                          maxWidth: 130,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SvgPicture.asset(
                              'assets/ic_language.svg',
                              width: 24,
                              colorFilter: const ColorFilter.mode(
                                Colors.indigoAccent,
                                BlendMode.srcIn,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _serviceRemark ?? s.serviceButtonLabel,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  GestureDetector(
                    onTap: _openLanguageSetting,
                    child: Container(
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          SvgPicture.asset(
                            'assets/ic_language.svg',
                            width: 24,
                            colorFilter: ColorFilter.mode(
                              Colors.indigoAccent,
                              BlendMode.srcIn,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(languageText)
                        ],
                      ),
                    ),
                  )
                ],
              ),
              Expanded(
                child: AuthPageContainer(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: EdgeInsets.fromLTRB(
                      28,
                      18,
                      28,
                      18 + _footerScrollPadding + keyboardInset,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 40),
                        const AuthLogo(),
                        const SizedBox(height: 24),
                        Column(
                          children: [
                            TextField(
                              controller: _accountCtrl,
                              focusNode: _accountFocus,
                              decoration: _inputDecoration(
                                s.loginHintAccount,
                              ).copyWith(
                                suffixIcon: _buildClearSuffix(_accountCtrl),
                              ),
                              textInputAction: TextInputAction.next,
                              keyboardType: TextInputType.text,
                              inputFormatters: [AuthInputFormatters.account],
                              onSubmitted: (_) => _passwordFocus.requestFocus(),
                            ),
                            _buildFieldError(_accountError),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _passwordCtrl,
                              focusNode: _passwordFocus,
                              decoration: _inputDecoration(
                                s.loginHintPassword,
                              ).copyWith(
                                suffixIcon: _buildPasswordSuffix(),
                              ),
                              obscureText: !_showPassword,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _handleSubmit(),
                            ),
                            _buildFieldError(_passwordError),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Checkbox(
                              value: _rememberPassword,
                              onChanged: _toggleRemember,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              activeColor: const Color(0xFF337EFF),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              visualDensity: const VisualDensity(
                                  horizontal: -4, vertical: -4),
                            ),
                            Text(
                              s.loginRememberPassword,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF4F5460),
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: _openForgotPassword,
                              child: Text(
                                s.loginForgotPassword,
                                style:
                                    const TextStyle(color: Color(0xFF337EFF)),
                              ),
                            ),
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
                                    s.loginButtonText,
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
