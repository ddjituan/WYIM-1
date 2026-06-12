// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/material.dart';
import 'package:im_demo/l10n/S.dart';
import 'package:netease_common_ui/base/default_language.dart';
import 'package:netease_common_ui/ui/background.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/user_info/user_info_provider.dart';
import 'package:nim_core_v2/nim_core.dart';

class RoleLevelPage extends StatefulWidget {
  const RoleLevelPage({Key? key}) : super(key: key);

  @override
  State<RoleLevelPage> createState() => _RoleLevelPageState();
}

class _RoleLevelPageState extends State<RoleLevelPage> {
  final IMLoginService loginService = getIt<IMLoginService>();
  final UserInfoProvider userInfoProvider = getIt<UserInfoProvider>();

  String _selectedLevel = '';

  @override
  void initState() {
    super.initState();
    print("ddd==${loginService.userInfo?.toJson()}");
    _selectedLevel = _normalizeLevel(loginService.userInfo?.mobile);
  }

  String _normalizeLevel(String? mobile) {
    switch (mobile) {
      case '${MemberLevel.l0}':
      case '${MemberLevel.l1}':
      case '${MemberLevel.l2}':
      case '${MemberLevel.l3}':
        return mobile ?? '0';
      case '10000000003':
      default:
        return '0';
    }
  }

  String _levelLabel(String value) {
    switch (value) {
      case '${MemberLevel.l0}':
        return MemberLevel.l0Label;
      case '${MemberLevel.l1}':
        return MemberLevel.l1Label;
      case '${MemberLevel.l2}':
        return MemberLevel.l2Label;
      case '${MemberLevel.l3}':
        return MemberLevel.l3Label;
      default:
        return '无';
    }
  }

  Future<void> _onSave() async {
    if (!await haveConnectivity()) {
      return;
    }
    final updateParams = NIMUserUpdateParam(
        mobile: _selectedLevel.isEmpty ? null : _selectedLevel);
    final value = await userInfoProvider.updateUserInfo(updateParams);
    if (!mounted) {
      return;
    }
    if (value.isSuccess) {
      final result = await loginService.getUserInfo();
      if (result != null) {
        setState(() {
          _selectedLevel = _normalizeLevel(result.mobile);
        });
      }
      Navigator.pop(context);
      return;
    }
    final s = S.of(context);
    String msg = ErrorCode.message(
      value.code,
      locale: CommonUIDefaultLanguage.commonDefaultLanguage,
    );
    switch (value.code) {
      case 20099:
        msg = s.commonServiceExceptionShort;
        break;
    }
    ChatToast.toast(msg);
  }

  Widget _buildLevelDropdown() {
    return CardBackground(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(
              width: 70,
              child: Text(
                '角色等级',
                style: TextStyle(fontSize: 16, color: Color(0xff333333)),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: 200,
              child: DropdownButton<String>(
                isExpanded: true,
                value: _selectedLevel,
                underline: const SizedBox.shrink(),
                items: <String>[
                  '0',
                  '${MemberLevel.l0}',
                  '${MemberLevel.l1}',
                  '${MemberLevel.l2}',
                  '${MemberLevel.l3}'
                ]
                    .map(
                      (value) => DropdownMenuItem<String>(
                        value: value,
                        child: Text(_levelLabel(value)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _selectedLevel = value;
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TransparentScaffold(
      title: '角色等级',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextButton(
            onPressed: _onSave,
            child: Text(
              S.of(context).enterpriseAuthSave,
              style: const TextStyle(fontSize: 16, color: Color(0xff666666)),
            ),
          ),
        )
      ],
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLevelDropdown(),
          ],
        ),
      ),
    );
  }
}
