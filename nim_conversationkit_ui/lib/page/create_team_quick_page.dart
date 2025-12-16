import 'dart:convert';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_core_v2/nim_core.dart';

class CreateTeamQuickPage extends StatefulWidget {
  const CreateTeamQuickPage({Key? key}) : super(key: key);

  @override
  State<CreateTeamQuickPage> createState() => _CreateTeamQuickPageState();
}

class _CreateTeamQuickPageState extends State<CreateTeamQuickPage> {
  late final TextEditingController _nameController;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: _defaultGroupName());
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String _defaultGroupName() {
    final loginInfo = getIt<IMLoginService>().userInfo;
    final base = (loginInfo?.name?.isNotEmpty == true
            ? loginInfo!.name!
            : loginInfo?.accountId)
        ?.trim();
    if (base == null || base.isEmpty) {
      return '我的群组';
    }
    return base.endsWith('的群组') ? base : '$base的群组';
  }

  Future<void> _createTeam() async {
    if (_creating) {
      return;
    }

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ChatToast.toast('请输入群名称');
      return;
    }

    if (!await haveConnectivity()) {
      return;
    }

    setState(() {
      _creating = true;
    });

    final params = NIMCreateTeamParams(
      name: name,
      teamType: NIMTeamType.typeNormal,
      updateInfoMode: NIMTeamUpdateInfoMode.updateInfoModeManager,
      updateExtensionMode:
          NIMTeamUpdateExtensionMode.updateExtensionModeManager,
      joinMode: NIMTeamJoinMode.joinModeInvite,
      inviteMode: NIMTeamInviteMode.inviteModeManager,
      agreeMode: NIMTeamAgreeMode.agreeModeNoAuth,
      serverExtension: jsonEncode({
        kTeamExtensionForbidAddFriend: true,
        kTeamExtensionAnnouncePopupRemind: true,
        aitPrivilegeKey: aitPrivilegeManager,
      }),
    );

    try {
      final result = await NimCore.instance.teamService
          .createTeam(params, null, null, NIMAntispamConfig());

      if (!mounted) {
        return;
      }

      if (result.isSuccess && result.data?.team != null) {
        Navigator.of(context).pop<NIMTeam>(result.data!.team);
      } else {
        String msg = result.errorDetails ?? '创建群组失败';
        // 20001：无权限创建(非内部账号)
        // 20002：只可创建高级群

        switch (result.code) {
          case 20002:
            msg = '无权限创建群组';
            break;
          case 20001:
            msg = '只可创建高级群';
            break;
          case 20099:
            msg = '服务异常';
            break;
        }
        ChatToast.toast(msg);
      }
    } catch (error) {
      ChatToast.toast('创建群组失败');
    } finally {
      if (mounted) {
        setState(() {
          _creating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('创建群组'),
        actions: [
          TextButton(
            onPressed: _creating ? null : _createTeam,
            child: _creating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('确定'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '群组名称',
              style: TextStyle(fontSize: 14, color: Color(0xFF8F9399)),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              maxLength: 50,
              autofocus: true,
              decoration: _inputDecoration('请输入群名称'),
            ),
          ],
        ),
      ),
    );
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
    );
  }
}
