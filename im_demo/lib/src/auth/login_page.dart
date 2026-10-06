import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:laicai_chat/desktop/desktop_settings.dart';
import 'package:laicai_chat/src/mine/setting/language_setting.dart';
import 'package:laicai_chat/src/home/splash_page.dart';
import 'package:laicai_chat/src/mine/service/service_list_page.dart';
import 'package:laicai_chat/src/mine/service/service_repository.dart';
import 'package:laicai_chat/desktop/quick_switch/quick_account_store.dart';
import 'package:laicai_chat/src/mine/switch_account/quick_account_model.dart';
import 'package:laicai_chat/src/mine/switch_account/quick_account_storage.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/repo/config_repo.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_searchkit_ui/helper/navigation_helper.dart';
import 'package:netease_common_ui/base/default_language.dart';

import 'package:laicai_chat/desktop/windows_toolbar.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:tray_manager/tray_manager.dart';

import 'auth_models.dart';
import 'auth_validators.dart';
import 'auth_widgets.dart';
import 'forgot_password_page.dart';
import 'register_page.dart';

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
    this.onSubmitWithRemember,
  }) : super(key: key);

  final AuthSubmitCallback onSubmit;
  final AuthSubmitWithRememberCallback? onSubmitWithRemember;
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
  bool _showCopyDeviceIdButtonOnMobile = false;
  bool _isCopyingDeviceId = false;
  static const double _footerScrollPadding = 96.0;
  static const List<String> _deviceIdAccounts = [
    'shebeiid1',
    'shebeiid2',
    'shebeiid3',
    'shebeiid4',
    'shebeiid5',
  ];

  QuickAccountStore? _quickAccountStore;
  OverlayEntry? _accountOverlayEntry;
  final LayerLink _accountFieldLink = LayerLink();
  final GlobalKey _accountFieldKey = GlobalKey();
  Size? _accountFieldSize;
  QuickAccount? _matchedAccount;
  bool _hasInitialPrefill = false;

  String selectedLanguage = languageEn;
  String? _serviceRemark;
  String? _currentServiceId;

  @override
  void initState() {
    super.initState();
    initLanguage();
    _loadCurrentService();
    _accountCtrl.addListener(_updateSubmitState);
    _accountCtrl.addListener(_handleAccountTextChanged);
    _passwordCtrl.addListener(_updateSubmitState);
    _accountFocus.addListener(() {
      if (_accountFocus.hasFocus) {
        _validateAccount();
        _ensureFieldVisible(_accountFocus);
        _showAccountOverlay();
      }
    });
    _passwordFocus.addListener(() {
      if (_passwordFocus.hasFocus) {
        _validatePassword();
        _ensureFieldVisible(_passwordFocus);
        _hideAccountOverlay();
      }
    });
    _initQuickAccountStore();
    _hasInitialPrefill =
        widget.initialAccount != null || widget.initialPassword != null;
    if (widget.initialAccount != null) {
      _accountCtrl.text = widget.initialAccount!;
    }
    if (widget.initialPassword != null) {
      _passwordCtrl.text = widget.initialPassword!;
      _rememberPassword = widget.initialPassword!.isNotEmpty;
    }
    if (_hasInitialPrefill) {
      _updateSubmitState();
    } else {
      _loadLatestAccountForService(clearOnEmpty: true);
    }
  }

  @override
  void didUpdateWidget(covariant LoginPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newAccount = widget.initialAccount;
    final newPassword = widget.initialPassword;
    final accountChanged =
        newAccount != null && newAccount != oldWidget.initialAccount;
    final passwordChanged =
        newPassword != null && newPassword != oldWidget.initialPassword;
    if (accountChanged && _accountCtrl.text.isEmpty) {
      _accountCtrl.text = newAccount;
    }
    if (passwordChanged && _passwordCtrl.text.isEmpty) {
      _passwordCtrl.text = newPassword;
      _rememberPassword = newPassword.isNotEmpty;
    }
    if (accountChanged || passwordChanged) {
      _hasInitialPrefill = true;
      _updateSubmitState();
    }
  }

  void initLanguage() async {
    final saveLanguage = await ConfigRepo.getLanguage();
    if (!mounted) {
      return;
    }
    if (saveLanguage == languageZh ||
        saveLanguage == languageEn ||
        saveLanguage == 'vi') {
      selectedLanguage = saveLanguage!;
    } else {
      selectedLanguage = _resolveCurrentLanguage();
    }
    setState(() {});
  }

  String _resolveCurrentLanguage() {
    final current = CommonUIDefaultLanguage.commonDefaultLanguage;
    if (current == languageZh || current == languageEn || current == 'vi') {
      return current!;
    }
    final localeCode =
        Localizations.localeOf(context).languageCode.toLowerCase();
    if (localeCode == languageZh || localeCode == 'vi') {
      return localeCode;
    }
    return languageEn;
  }

  @override
  void dispose() {
    _accountCtrl.removeListener(_updateSubmitState);
    _accountCtrl.removeListener(_handleAccountTextChanged);
    _passwordCtrl.removeListener(_updateSubmitState);
    _hideAccountOverlay();
    _quickAccountStore?.removeListener(_onQuickAccountsChanged);
    _quickAccountStore?.dispose();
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
        AuthValidators.isPasswordLegacyValid(context, password);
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

  void _initQuickAccountStore() {
    if (!_isDesktop) {
      return;
    }
    _quickAccountStore = QuickAccountStore()
      ..addListener(_onQuickAccountsChanged);
    _quickAccountStore!.refresh();
  }

  void _onQuickAccountsChanged() {
    if (!mounted) {
      return;
    }
    final hasAccounts = (_quickAccountStore?.accounts.isNotEmpty ?? false) &&
        (_quickAccountStore?.isReady ?? false);
    if (!hasAccounts) {
      _hideAccountOverlay();
      _refreshMatchedAccount();
      return;
    }
    _refreshMatchedAccount();
    if (_accountFocus.hasFocus) {
      _showAccountOverlay();
    } else {
      _hideAccountOverlay();
    }
  }

  void _handleAccountTextChanged() {
    _refreshMatchedAccount();
    if (_accountOverlayEntry != null) {
      _accountOverlayEntry!.markNeedsBuild();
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
        AuthValidators.validatePasswordLegacy(context, password, allowEmpty: !force);
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _passwordError = error;
    });
    return error == null;
  }

  Future<void> _loadLatestAccountForService({bool clearOnEmpty = false}) async {
    if (Platform.isAndroid || Platform.isIOS) {
      return;
    }
    final accounts = await QuickAccountStorage.loadAccounts();
    if (!mounted) {
      return;
    }
    if (accounts.isEmpty) {
      if (clearOnEmpty) {
        setState(() {
          _accountCtrl.clear();
          _passwordCtrl.clear();
          _rememberPassword = false;
          _matchedAccount = null;
        });
        _updateSubmitState();
      }
      return;
    }
    final latest = accounts.first;
    setState(() {
      _accountCtrl.text = latest.account;
      _passwordCtrl.text = latest.rememberPassword ? latest.password : '';
      _rememberPassword = latest.rememberPassword;
      _matchedAccount = latest;
    });
    _updateSubmitState();
  }

  List<QuickAccount> _sortedQuickAccounts() {
    final store = _quickAccountStore;
    if (store == null || !store.isReady) {
      return const [];
    }
    final keyword = _accountCtrl.text.trim().toLowerCase();
    final list = List<QuickAccount>.from(store.accounts)..toList();
    if (keyword.isEmpty) {
      return list;
    }
    return list
        .where(
          (e) =>
              e.account.toLowerCase().contains(keyword) ||
              (e.nickname?.toLowerCase().contains(keyword) ?? false) ||
              (e.remark?.toLowerCase().contains(keyword) ?? false),
        )
        .toList();
  }

  void _updateAccountFieldSize() {
    final renderBox =
        _accountFieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      _accountFieldSize = renderBox.size;
    }
  }

  void _refreshMatchedAccount() {
    if (!_isDesktop) {
      if (_matchedAccount != null) {
        setState(() => _matchedAccount = null);
      }
      return;
    }
    final store = _quickAccountStore;
    if (store == null || !store.isReady) {
      if (_matchedAccount != null) {
        setState(() => _matchedAccount = null);
      }
      return;
    }
    final input = _accountCtrl.text.trim().toLowerCase();
    QuickAccount? match;
    if (input.isNotEmpty) {
      for (final item in store.accounts) {
        if (item.account.toLowerCase() == input) {
          match = item;
          break;
        }
      }
    }
    final current = _matchedAccount;
    final isSame = (current == null && match == null) ||
        (current != null &&
            match != null &&
            current.account.toLowerCase() == match.account.toLowerCase());
    if (isSame) {
      return;
    }
    setState(() {
      _matchedAccount = match;
    });
  }

  OverlayEntry _createAccountOverlay() {
    return OverlayEntry(
      builder: (context) {
        final accounts = _sortedQuickAccounts();
        if (accounts.isEmpty) {
          return const SizedBox.shrink();
        }
        final width = _accountFieldSize?.width ?? 320;
        final yOffset = (_accountFieldSize?.height ?? 56) + 4;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _hideAccountOverlay,
              ),
            ),
            CompositedTransformFollower(
              link: _accountFieldLink,
              offset: Offset(0, yOffset),
              showWhenUnlinked: false,
              child: Material(
                color: Colors.white,
                elevation: 8,
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: SizedBox(
                    width: width,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shrinkWrap: true,
                      itemCount: accounts.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        thickness: 0.5,
                        color: Color(0xFFE5E7EB),
                      ),
                      itemBuilder: (context, index) {
                        final account = accounts[index];
                        return InkWell(
                          onTap: () {
                            _handleSelectQuickAccount(account);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                CustomAvatar(
                                  width: 32,
                                  height: 32,
                                  avatar: account.avatar,
                                  name: account.displayName,
                                  bgCode: CustomAvatarColor.avatarColor(
                                    content: account.account,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        account.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFF111927),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        account.account,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF6B7280),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  iconSize: 18,
                                  splashRadius: 18,
                                  icon: const Icon(
                                    Icons.close,
                                    color: Color(0xFF9CA3AF),
                                    size: 18,
                                  ),
                                  onPressed: () => _deleteQuickAccount(account),
                                  tooltip:
                                      S.of(context).switchAccountRemoveTitle,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showAccountOverlay() {
    if (!_isDesktop) {
      return;
    }
    final store = _quickAccountStore;
    final overlay = Overlay.of(context);
    if (store == null || !store.isReady) {
      return;
    }
    if (store.accounts.isEmpty) {
      _hideAccountOverlay();
      return;
    }
    _updateAccountFieldSize();
    if (_accountOverlayEntry == null) {
      _accountOverlayEntry = _createAccountOverlay();
      overlay.insert(_accountOverlayEntry!);
    } else {
      _accountOverlayEntry!.markNeedsBuild();
    }
  }

  void _hideAccountOverlay() {
    _accountOverlayEntry?.remove();
    _accountOverlayEntry = null;
  }

  Widget _buildLogo() {
    if (_isDesktop && _matchedAccount != null) {
      final account = _matchedAccount!;
      return Center(
        child: Column(
          children: [
            CustomAvatar(
              width: 120,
              height: 120,
              avatar: account.avatar,
              name: account.displayName,
              bgCode: CustomAvatarColor.avatarColor(
                content: account.account,
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      );
    }
    return const AuthLogo();
  }

  void _handleSelectQuickAccount(QuickAccount account) {
    _accountCtrl.text = account.account;
    _passwordCtrl.text = account.rememberPassword ? account.password : '';
    _rememberPassword = account.rememberPassword;
    if (mounted) {
      setState(() {
        _accountError = null;
        _passwordError = null;
      });
    }
    _refreshMatchedAccount();
    _updateSubmitState();
    _hideAccountOverlay();
    _passwordFocus.requestFocus();
  }

  Future<void> _deleteQuickAccount(QuickAccount account) async {
    await _quickAccountStore?.deleteAccount(account.account);
    if (_accountCtrl.text.trim() == account.account) {
      _accountCtrl.clear();
      _passwordCtrl.clear();
      _updateSubmitState();
    }
    _refreshMatchedAccount();
    _accountOverlayEntry?.markNeedsBuild();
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
      if (widget.onSubmitWithRemember != null) {
        result = await widget.onSubmitWithRemember!(
          account,
          password,
          _rememberPassword,
        );
      } else {
        result = await widget.onSubmit(account, password);
      }
    } catch (e) {
      result = AuthResult.failure(
        '${S.of(context).loginErrorPrefix}${e.toString()}',
      );
    }
    if (!mounted) {
      return;
    }
    final shouldShowCopyDeviceIdButtonOnMobile =
        !_isDesktop && !result.success && _isNonInternalDeviceAuthError(result);
    if (result.success) {
    } else if (result.message != null && result.message!.isNotEmpty) {
      ChatToast.toast(result.message!);
    }
    if (mounted) {
      setState(() {
        _isSubmitting = false;
        if (!_isDesktop) {
          _showCopyDeviceIdButtonOnMobile =
              shouldShowCopyDeviceIdButtonOnMobile;
        }
      });
    }
  }

  bool _isNonInternalDeviceAuthError(AuthResult result) {
    final message = result.message?.trim();
    if (message == null || message.isEmpty) {
      return false;
    }
    final localized = S.of(context).loginErrorNonInternalDevice;
    return message == localized || message.contains('20096');
  }

  bool get _showCopyDeviceIdButton =>
      _isDesktop || _showCopyDeviceIdButtonOnMobile;

  Future<void> _copyDeviceId() async {
    if (_isCopyingDeviceId) {
      return;
    }
    setState(() {
      _isCopyingDeviceId = true;
    });

    try {
      final result = await _loginForDeviceId();
      if (!mounted) {
        return;
      }
      final deviceId = result.data?.clientId?.trim() ?? '';
      if (result.isSuccess && deviceId.isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: deviceId));
        ChatToast.toast(S.of(context).loginDeviceIdCopied);
      } else if (result.code != 0) {
        ChatToast.toast(ErrorCode.message(
          result.code,
          locale: CommonUIDefaultLanguage.commonDefaultLanguage,
        ));
      } else {
        ChatToast.toast(S.of(context).commonServiceExceptionShort);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCopyingDeviceId = false;
        });
      }
    }
  }

  Future<NIMResult<NIMLoginClient>> _loginForDeviceId() async {
    final account =
        _deviceIdAccounts[Random().nextInt(_deviceIdAccounts.length)];
    final loginService = NimCore.instance.loginService;

    loginService.loginExtensionProvider = (String _) async {
      final payload = <String, String>{
        'app_name': Global.appName,
        'app_version': Global.appVersion,
        'app_bundle_id': Global.appBundleId,
        'lt': 'shebeiid',
      };
      return jsonEncode(payload);
    };
    loginService.tokenProvider = (String _) async => account;

    try {
      final result = await loginService.login(
        account,
        account,
        NIMLoginOption(
          authType: NIMLoginAuthType.authTypeThirdParty,
          retryCount: 0,
        ),
      );
      ErrorCode.exitIfForceExit(result.code);
      if (!result.isSuccess) {
        return NIMResult<NIMLoginClient>.failure(
          code: result.code,
          message: result.errorDetails,
        );
      }

      final clientResult = await loginService.getCurrentLoginClient();
      if (!clientResult.isSuccess || clientResult.data == null) {
        return NIMResult<NIMLoginClient>.failure(
          code: clientResult.code,
          message: clientResult.errorDetails,
        );
      }
      return NIMResult<NIMLoginClient>.success(data: clientResult.data!);
    } finally {
      try {
        await IMKitClient.logoutIM();
      } catch (_) {}
      loginService.loginExtensionProvider = null;
      loginService.tokenProvider = null;
    }
  }

  Future<void> _openRegister() async {
    final account = _accountCtrl.text.trim();
    final result = await Navigator.of(context).push<Map<String, String>>(
      MaterialPageRoute(
        builder: (_) => RegisterPage(
          initialAccount: account,
          onBack: widget.onBack,
          onSubmit: widget.onRegister,
        ),
      ),
    );
    if (result != null &&
        result['account'] != null &&
        result['account']!.isNotEmpty) {
      final resultAccount = result['account']!;
      final resultPassword = result['password'] ?? '';

      setState(() {
        _accountCtrl.text = resultAccount;
        _passwordCtrl.text = resultPassword;

        if (Platform.isIOS || Platform.isAndroid) {
          _rememberPassword = true;
        } else {
          _rememberPassword = resultPassword.isNotEmpty;
        }
      });
      _updateSubmitState();

      if ((Platform.isIOS || Platform.isAndroid) && resultPassword.isNotEmpty) {
        await _handleSubmit();
      }

      if (Platform.isWindows || Platform.isMacOS) {
        _quickAccountStore?.refresh();
        _refreshMatchedAccount();
      }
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

  Future<AuthResult> _defaultResetPassword(String account, String password,
      [String? safePassword, String? _nickname, String? _]) async {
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
        if (identical(controller, _accountCtrl)) {
          _passwordCtrl.clear();
          setState(() {
            _matchedAccount = null;
          });
        }
        _updateSubmitState();
        if (_isDesktop && _accountFocus.hasFocus) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _showAccountOverlay();
            }
          });
        }
      },
      icon: const Icon(Icons.close, size: 18, color: Color(0xFFB8BCC4)),
    );
  }

  Widget _buildPasswordSuffix() {
    if (_passwordCtrl.text.isEmpty) {
      return const SizedBox.shrink();
    }
    final List<Widget> actions = [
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
      const SizedBox(width: 4),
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

  String _getSelectedLanguageText() {
    if (selectedLanguage == languageZh) {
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
    await NavigationHelper.pushPage(
      context,
      (context) => const ServiceListPage(),
    );
    await _loadCurrentService();
  }

  Future<void> _openSettings() async {
    await NavigationHelper.pushPage(
      context,
      (context) => const DesktopSettingsPage(),
    );
  }

  Future<void> _loadCurrentService() async {
    if (Platform.isAndroid || Platform.isIOS) {
      return;
    }
    final service = await ServiceRepository.currentService();
    if (!mounted) {
      return;
    }
    final prevServiceId = _currentServiceId;
    final nextServiceId = service?.id;

    if (service == null) {
      setState(() {
        _serviceRemark = null;
        _currentServiceId = null;
        _accountCtrl.clear();
        _passwordCtrl.clear();
        _matchedAccount = null;
        _accountError = null;
        _passwordError = null;
      });
      _hideAccountOverlay();
      _updateSubmitState();
      _quickAccountStore?.refresh();
      return;
    }

    setState(() {
      _serviceRemark = service.remark.isNotEmpty ? service.remark : null;
      _currentServiceId = nextServiceId;
    });
    if (prevServiceId != nextServiceId && !_hasInitialPrefill) {
      await _loadLatestAccountForService(clearOnEmpty: true);
      _quickAccountStore?.refresh();
    }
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
                  if (isDesktop)
                    GestureDetector(
                      onTap: _openServiceSetting,
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        constraints: BoxConstraints(
                          maxWidth: 150,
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
                            CommonSvgPicture.asset(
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
                          CommonSvgPicture.asset(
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
                  ),
                  if (widget.showServiceButton && isDesktop)
                    GestureDetector(
                      onTap: _openSettings,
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
                            CommonSvgPicture.asset(
                              'assets/ic_user_setting.svg',
                              width: 24,
                            ),
                            SizedBox(width: 8),
                            Text(S.of(context).mineSetting)
                          ],
                        ),
                      ),
                    ),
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
                        _buildLogo(),
                        const SizedBox(height: 24),
                        Column(
                          children: [
                            CompositedTransformTarget(
                              link: _accountFieldLink,
                              child: TextField(
                                key: _accountFieldKey,
                                controller: _accountCtrl,
                                focusNode: _accountFocus,
                                decoration: _inputDecoration(
                                  s.loginHintAccount,
                                ).copyWith(
                                  suffixIcon: _buildClearSuffix(_accountCtrl),
                                ),
                                textInputAction: Platform.isIOS
                                    ? TextInputAction.done
                                    : TextInputAction.none,
                                keyboardType: TextInputType.text,
                                // inputFormatters: [AuthInputFormatters.account],
                                onSubmitted: (_) =>
                                    _passwordFocus.requestFocus(),
                              ),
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
                              textInputAction: Platform.isIOS
                                  ? TextInputAction.done
                                  : TextInputAction.none,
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
                        if (_showCopyDeviceIdButton) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.center,
                            child: TextButton(
                              onPressed:
                                  _isCopyingDeviceId ? null : _copyDeviceId,
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF337EFF),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(s.loginCopyDeviceId),
                                  if (_isCopyingDeviceId) ...[
                                    const SizedBox(width: 8),
                                    const SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          Color(0xFF337EFF),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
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
