import 'package:flutter/material.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';

import 'change_password_by_pwd.dart';
import 'change_password_by_safe_password.dart';
import 'widgets.dart';

class ChangePasswordVerifySelect extends StatelessWidget {
  final String? mobile;
  final String? email;

  const ChangePasswordVerifySelect({Key? key, this.mobile, this.email})
      : super(key: key);

  SecurityTabPosition _positionFor(int index, int length) {
    if (length <= 1) {
      return SecurityTabPosition.single;
    }
    if (index == 0) {
      return SecurityTabPosition.first;
    }
    if (index == length - 1) {
      return SecurityTabPosition.last;
    }
    return SecurityTabPosition.middle;
  }

  void _toChangeByPwd(BuildContext context) {
    NavigationHelper.pushPage(
      context,
      (context) => SecurityChangePasswordByPwd(
        mobile: mobile,
        email: email,
      ),
    );
  }

  void _toChangeBySafe(BuildContext context) {
    NavigationHelper.pushPage(
      context,
      (context) => SecurityChangePasswordBySafe(
        mobile: mobile,
        email: email,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <SecurityTab>[];

    final s = S.of(context);

    final configs = <_TabConfig>[
      _TabConfig(
        text: s.changePasswordVerifyWithCurrent,
        onTap: () => _toChangeByPwd(context),
      ),
      _TabConfig(
        text: s.changePasswordVerifyWithSafe,
        onTap: () => _toChangeBySafe(context),
      ),
    ];

    for (var i = 0; i < configs.length; i++) {
      final config = configs[i];
      tabs.add(SecurityTab(
        text: config.text,
        onTap: config.onTap,
        position: _positionFor(i, configs.length),
      ));
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.changePasswordTitle)),
      body: SingleChildScrollView(
        child: SecurityTabsGroup(
          children: tabs,
        ),
      ),
    );
  }
}

class _TabConfig {
  const _TabConfig({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;
}
