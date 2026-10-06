import 'package:flutter/material.dart';

import 'package:laicai_chat/src/auth/auth_flow_actions.dart';
import 'package:laicai_chat/src/auth/auth_models.dart';
import 'package:laicai_chat/src/auth/login_page.dart';

import 'quick_account_model.dart';
import 'switch_account_manager.dart';

class SwitchAccountLoginPage extends StatefulWidget {
  const SwitchAccountLoginPage(
      {Key? key, this.initialAccount, this.initialPassword})
      : super(key: key);

  final String? initialAccount;
  final String? initialPassword;

  @override
  State<SwitchAccountLoginPage> createState() => _SwitchAccountLoginPageState();
}

class _SwitchAccountLoginPageState extends State<SwitchAccountLoginPage> {
  late final SwitchAccountManager _manager;
  bool _rememberPassword = false;

  @override
  void initState() {
    super.initState();
    _manager = SwitchAccountManager(context);
  }

  Future<AuthResult> _handleSubmit(
    String account,
    String password,
    bool rememberPassword, [
    String? safePassword,
    String? nickname,
  ]) async {
    _rememberPassword = rememberPassword;
    final QuickAccount? quickAccount = await _manager.loginAndCache(
      account,
      password,
      rememberPassword: rememberPassword,
    );
    if (quickAccount != null && mounted) {
      Navigator.of(context).pop(quickAccount);
      return const AuthResult(success: true);
    }
    return const AuthResult(success: false);
  }

  Future<AuthResult> _handleRegister(String account, String password,
      [String? safePassword, String? nickname, String? inviteCode]) {
    return registerAccount(
      context,
      account,
      password,
      safePassword,
      nickname,
      inviteCode,
    );
  }

  Future<AuthResult> _handleResetPassword(String account, String password,
      [String? safePassword, String? nickname, String? _]) {
    return resetPassword(
      context,
      account,
      password,
      safePassword,
      nickname,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LoginPage(
      initialAccount: widget.initialAccount,
      initialPassword: widget.initialPassword,
      onSubmit: (a, p, [s, n, _]) =>
          _handleSubmit(a, p, _rememberPassword, s, n),
      onSubmitWithRemember: _handleSubmit,
      onRegister: _handleRegister,
      onBack: () => Navigator.of(context).maybePop(),
      onResetPassword: _handleResetPassword,
      showServiceButton: false,
    );
  }
}
