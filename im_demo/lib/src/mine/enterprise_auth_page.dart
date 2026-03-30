// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:math';

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:im_demo/l10n/S.dart';
import 'package:netease_common_ui/ui/background.dart';
import 'package:netease_common_ui/widgets/common_list_tile.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/user_info/user_info_provider.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:netease_common_ui/base/default_language.dart';

class EnterpriseAuthPage extends StatefulWidget {
  const EnterpriseAuthPage({Key? key}) : super(key: key);

  @override
  State<EnterpriseAuthPage> createState() => _EnterpriseAuthPageState();
}

class _EnterpriseAuthPageState extends State<EnterpriseAuthPage> {
  bool _enabled = false;
  late final TextEditingController _shortNameController;
  late final TextEditingController _realNameController;
  late final TextEditingController _codeController;
  Enterprise _enterpriseType = Enterprise.jd;

  EnterpriseAccount? enterpriseAccount;

  IMLoginService loginService = getIt<IMLoginService>();
  UserInfoProvider userInfoProvider = getIt<UserInfoProvider>();

  @override
  void initState() {
    super.initState();
    _shortNameController = TextEditingController();
    _realNameController = TextEditingController();
    _codeController = TextEditingController();
    enterpriseAccount = EnterpriseAccount.fromJson(
        jsonDecode(loginService.userInfo?.email.or('{}') ?? '{}'));
    if (enterpriseAccount != null) {
      _enabled = true;
      _shortNameController.text = enterpriseAccount!.enterprise;
      _realNameController.text = enterpriseAccount!.realName;
      _codeController.text = enterpriseAccount!.number;
      _enterpriseType = enterpriseAccount!.type ?? Enterprise.jd;
    }
  }

  @override
  void dispose() {
    _shortNameController.dispose();
    _realNameController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  String _generateCode() {
    const prefix = 'v54a4';
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rand = Random.secure();
    final buffer = StringBuffer(prefix);
    for (int i = 0; i < 7; i++) {
      buffer.write(chars[rand.nextInt(chars.length)]);
    }
    return buffer.toString();
  }

  void _onToggle(bool value) {
    if (value == _enabled) {
      return;
    }
    setState(() {
      _enabled = value;
      if (_enabled && _codeController.text.isEmpty) {
        _codeController.text = _generateCode();
      }
    });
  }

  void _onSave() {
    final enabled = _enabled;
    final shortName = _shortNameController.text.trim();
    final realName = _realNameController.text.trim();
    final code = _codeController.text;

    final updateParams = NIMUserUpdateParam();
    if (enabled) {
      if (shortName.isEmpty) {
        ChatToast.toast(S.of(context).enterpriseAuthShortNameHint);
        return;
      }
      if (realName.isEmpty) {
        ChatToast.toast(S.of(context).enterpriseAuthRealNameHint);
        return;
      }
      final enterpriseAccount = EnterpriseAccount(
        enterprise: shortName,
        realName: realName,
        number: code,
        type: _enterpriseType,
      );
      updateParams.email = jsonEncode(enterpriseAccount.toJson());
    } else {
      updateParams.email = '{}';
    }
    _updateInfo(updateParams);
  }

  Widget _buildEnterpriseDropdown() {
    return CardBackground(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(
              width: 70,
              child: Text(
                '企业',
                style: TextStyle(fontSize: 16, color: Color(0xff333333)),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: 200,
              child: DropdownButton<Enterprise>(
                isExpanded: true,
                value: _enterpriseType,
                underline: const SizedBox.shrink(),
                items: Enterprise.values
                    .map((e) => DropdownMenuItem<Enterprise>(
                          value: e,
                          child: Text(e.label),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _enterpriseType = value;
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateInfo(NIMUserUpdateParam params) async {
    final value = await userInfoProvider.updateUserInfo(params);
    if (value.isSuccess) {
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

  Widget _buildSwitchCard() {
    return CardBackground(
      child: CommonListTile(
        title: S.of(context).enterpriseAuthTitle,
        trailingType: TrailingType.onOff,
        switchValue: _enabled,
        onSwitchChanged: _onToggle,
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    bool readOnly = false,
    int? maxLength,
  }) {
    return CardBackground(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 70,
              child: Text(
                label,
                style: const TextStyle(fontSize: 16, color: Color(0xff333333)),
              ),
            ),
            SizedBox(
              width: 16,
            ),
            Expanded(
              child: TextField(
                controller: controller,
                readOnly: readOnly,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 0, vertical: 10),
                ),
                onChanged: (_) {
                  if (!mounted) {
                    return;
                  }
                  setState(() {});
                },
                inputFormatters: [
                  if (readOnly)
                    FilteringTextInputFormatter.deny(RegExp('.*'))
                  else ...[
                    if (maxLength != null)
                      LengthLimitingTextInputFormatter(maxLength),
                  ],
                ],
              ),
            ),
            if (!readOnly)
              Padding(
                padding: const EdgeInsets.only(left: 4, right: 4),
                child: Text(
                  '${controller.text.length}${maxLength != null ? '/$maxLength' : ''}',
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xff999999)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fields = <Widget>[];
    if (_enabled) {
      fields.addAll([
        const SizedBox(height: 12),
        _buildTextField(
          label: S.of(context).enterpriseAuthShortNameLabel,
          controller: _shortNameController,
          maxLength: 10,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          label: S.of(context).enterpriseAuthRealNameLabel,
          controller: _realNameController,
          maxLength: 4,
        ),
        const SizedBox(height: 12),
        _buildTextField(
            label: S.of(context).enterpriseAuthCodeLabel,
            controller: _codeController,
            readOnly: true),
        const SizedBox(height: 12),
        _buildEnterpriseDropdown(),
      ]);
    }

    return TransparentScaffold(
      title: S.of(context).enterpriseAuthTitle,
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
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSwitchCard(),
              ...fields,
            ],
          ),
        ),
      ),
    );
  }
}
