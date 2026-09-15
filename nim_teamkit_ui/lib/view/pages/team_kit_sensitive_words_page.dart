// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:netease_common_ui/ui/background.dart';
import 'package:common/common.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_teamkit_ui/l10n/S.dart';
import 'package:nim_teamkit_ui/utils/team_extension_utils.dart';

class TeamKitSensitiveWordsPage extends StatefulWidget {
  const TeamKitSensitiveWordsPage({Key? key, required this.team})
      : super(key: key);

  final NIMTeam team;

  @override
  State<TeamKitSensitiveWordsPage> createState() =>
      _TeamKitSensitiveWordsPageState();
}

class _TeamKitSensitiveWordsPageState extends State<TeamKitSensitiveWordsPage> {
  late final TextEditingController _controller;
  late String _initialText;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _initialText = (readTeamExtensionString(
              widget.team.serverExtension, kTeamExtensionSensitiveWords) ??
          '')
        .trim();
    _controller = TextEditingController(text: _initialText)
      ..addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  bool get _canSave => !_isSaving && _controller.text.trim() != _initialText;

  Future<void> _handleSave() async {
    if (!_canSave) {
      return;
    }
    if (!NIMChatCache.instance.hasPrivilegeToModify()) {
      ChatToast.toast(S.of(context).teamManageSensitiveWordsNoPermission);
      return;
    }
    if (!(await haveConnectivity())) {
      return;
    }

    final content = _controller.text.trim();

    setState(() {
      _isSaving = true;
    });

    var latestTeam = await TeamRepo.getTeamInfo(
      widget.team.teamId,
      widget.team.teamType,
    );
    var currentExtension =
        latestTeam?.serverExtension ?? widget.team.serverExtension;
    final clearStep =
        teamSensitiveWordsClearTopStepExtension(currentExtension, content);

    bool success;
    if (clearStep == null) {
      success = await TeamRepo.updateTeamExtension(
        widget.team.teamId,
        widget.team.teamType,
        buildTeamSensitiveWordsExtension(currentExtension, content),
      );
    } else {
      final cleared = await TeamRepo.updateTeamExtension(
        widget.team.teamId,
        widget.team.teamType,
        clearStep,
      );
      if (!cleared) {
        success = false;
      } else {
        latestTeam = await TeamRepo.getTeamInfo(
          widget.team.teamId,
          widget.team.teamType,
        );
        currentExtension =
            latestTeam?.serverExtension ?? clearStep;
        success = await TeamRepo.updateTeamExtension(
          widget.team.teamId,
          widget.team.teamType,
          buildTeamSensitiveWordsExtension(currentExtension, content),
        );
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaving = false;
    });

    if (success) {
      await NIMChatCache.instance
          .fetchTeamMember(widget.team.teamId, loadMore: false);
      final updatedTeam = await TeamRepo.getTeamInfo(
        widget.team.teamId,
        widget.team.teamType,
      );
      final savedText = (readTeamExtensionString(
                updatedTeam?.serverExtension, kTeamExtensionSensitiveWords) ??
            content)
          .trim();
      _initialText = savedText;
      ChatToast.toast(S.of(context).teamManageSensitiveWordsSaveSuccess);
      Navigator.of(context).pop({
        'team': updatedTeam,
        'sensitiveWords': savedText,
      });
    } else {
      ChatToast.toast(S.of(context).teamManageSensitiveWordsSaveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TransparentScaffold(
      leading: TextButton(
        onPressed: () => Navigator.of(context).maybePop(),
        child: Text(
          S.of(context).teamCancel,
          style: TextStyle(fontSize: 16, color: '#666666'.toColor()),
        ),
      ),
      leadingWidth: 70,
      title: S.of(context).teamManageSensitiveWords,
      centerTitle: true,
      actions: [
        TextButton(
          onPressed: _canSave ? _handleSave : null,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  S.of(context).teamSave,
                  style: TextStyle(fontSize: 16, color: '#337EFF'.toColor()),
                ),
        ),
      ],
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: CardBackground(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _controller,
              maxLines: 6,
              maxLength: kTeamExtensionSensitiveWordsMaxLength,
              maxLengthEnforcement: MaxLengthEnforcement.none,
              inputFormatters: const [
                ComposingSafeLengthFormatter(kTeamExtensionSensitiveWordsMaxLength),
              ],
              minLines: 1,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                  hintText: S.of(context).teamManageSensitiveWordsHint,
                  border: InputBorder.none,
                  suffixIcon: IconButton(
                    alignment: Alignment.centerRight,
                    padding: EdgeInsets.zero,
                    iconSize: 16,
                    onPressed: () {
                      _controller.clear();
                    },
                    icon: CommonSvgPicture.asset(
                      'images/ic_clear.svg',
                      package: 'netease_common_ui',
                    ),
                  )),
            ),
          ),
        ),
      ),
    );
  }
}
