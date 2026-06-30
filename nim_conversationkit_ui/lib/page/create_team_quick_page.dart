import 'dart:convert';

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:netease_common_ui/base/default_language.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_conversationkit_ui/l10n/S.dart';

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
    final l10n = S.of(context);
    final loginInfo = getIt<IMLoginService>().userInfo;
    final base = (loginInfo?.name?.isNotEmpty == true
            ? loginInfo!.name!
            : loginInfo?.accountId)
        ?.trim();
    if (base == null || base.isEmpty) {
      return l10n.teamCreateDefaultName;
    }
    return l10n.teamCreateDefaultNameWithBase(base);
  }

  Future<void> _createTeam() async {
    if (_creating) {
      return;
    }

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ChatToast.toast(S.of(context).teamCreateNameEmptyTip);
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
        String msg = ErrorCode.message(
          result.code,
          locale: CommonUIDefaultLanguage.commonDefaultLanguage,
        );
        // 20001：无权限创建(非内部账号)
        // 20002：只可创建高级群

        switch (result.code) {
          case 20002:
            msg = S.of(context).teamCreateNoPermission;
            break;
          case 20001:
            msg = S.of(context).teamCreateOnlyAdvanced;
            break;
          case 20099:
            msg = S.of(context).teamCreateServiceError;
            break;
        }
        ChatToast.toast(msg);
      }
    } catch (error) {
      ChatToast.toast(S.of(context).teamCreateFailed);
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
        title: Text(S.of(context).teamCreateTitle),
        actions: [
          TextButton(
            onPressed: _creating ? null : _createTeam,
            child: _creating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(S.of(context).sureTitle),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              S.of(context).teamCreateNameLabel,
              style: const TextStyle(fontSize: 14, color: Color(0xFF8F9399)),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              maxLength: 64,
              maxLengthEnforcement: MaxLengthEnforcement.none,
              inputFormatters: const [ComposingSafeLengthFormatter(64)],
              autofocus: true,
              decoration: _inputDecoration(S.of(context).teamCreateNameHint),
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
