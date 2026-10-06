import 'package:flutter/material.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:laicai_chat/src/mine/security/security_change_password_page.dart';
import 'package:nim_core_v2/nim_core.dart';

import 'package:laicai_chat/src/mine/device_managment/device_management.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';

import 'change_password_verify_select.dart';
import 'widgets.dart';

class SecuritySettingsPage extends StatefulWidget {
  final NIMUserInfo? userInfo;

  const SecuritySettingsPage({Key? key, this.userInfo}) : super(key: key);

  @override
  State<SecuritySettingsPage> createState() => _SecuritySettingsPageState();
}

class _SecuritySettingsPageState extends State<SecuritySettingsPage> {
  String? _phone;
  String? _mail;
  // ignore: unused_field
  bool _googleEnabled = false;
  // ignore: unused_field
  bool _safePasswordEnabled = false;

  @override
  void initState() {
    super.initState();
    final info = widget.userInfo;
    _phone = info?.mobile;
    _mail = info?.email;
    _googleEnabled = false;
    _loadSecuritySettings();
  }

  Future<void> _loadSecuritySettings() async {
    // TODO
  }

  Future<void> _onPasswordTap() async {
    if (!mounted) return;
    await NavigationHelper.pushPage(
      context,
      (context) => ChangePasswordVerifySelect(
        mobile: _phone,
        email: _mail,
      ),
    );
  }

  Future<void> _onSafePasswordTap() async {
    if (!mounted) return;
    final result = await NavigationHelper.pushPage<String?>(
      context,
      (context) => const SecurityChangeSafePasswordPage(),
    );
    final sanitized = result?.trim();
    if (sanitized != null &&
        RegExp(r'^[0-9]{8}$').hasMatch(sanitized) &&
        mounted) {
      setState(() {
        _safePasswordEnabled = true;
      });
    }
  }

  Future<void> _onDeviceManagementTap() async {
    if (!mounted) return;
    await NavigationHelper.pushPage(
      context,
      (context) => const DeviceManagementPage(),
    );
  }

  Widget _buildPasswordGroup() {
    final s = S.of(context);
    return SecurityTabsGroup(children: [
      SecurityTab(
        text: s.securitySettingsLoginPassword,
        onTap: _onPasswordTap,
        position: SecurityTabPosition.first,
        rightWidget: Text(s.securitySettingsChangeLoginPassword,
            style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280))),
        forceShowArrow: true,
      ),
      SecurityTab(
        text: s.securitySettingsSafePassword,
        onTap: _onSafePasswordTap,
        rightWidget: Text(s.securitySettingsChangeSafePassword,
            style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280))),
        forceShowArrow: true,
        position: SecurityTabPosition.last,
      ),
    ]);
  }

  Widget _buildDeviceGroup() {
    final s = S.of(context);
    return SecurityTabsGroup(children: [
      SecurityTab(
        text: s.securitySettingsDeviceManagement,
        onTap: _onDeviceManagementTap,
        position: SecurityTabPosition.singleInGroup,
      ),
    ]);
  }

  Future<void> _onPopInvoked(bool didPop, Object? result) async {
    // TODO
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return PopScope(
      onPopInvokedWithResult: _onPopInvoked,
      child: TransparentScaffold(
        title: s.securitySettingsTitle,
        body: SingleChildScrollView(
          child: Column(
            children: [
              _buildPasswordGroup(),
              // _buildPhonesGroup(),
              _buildDeviceGroup(),
            ],
          ),
        ),
      ),
    );
  }
}
