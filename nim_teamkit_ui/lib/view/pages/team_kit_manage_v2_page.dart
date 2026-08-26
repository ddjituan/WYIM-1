// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:common/common.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/services/team/team_provider.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_teamkit_ui/l10n/S.dart';
import 'package:nim_teamkit_ui/utils/team_extension_utils.dart';
import 'package:nim_teamkit_ui/helper/navigation_helper.dart';

import 'team_kit_manager_list_page.dart';
import 'team_kit_member_list_page.dart';
// import 'team_kit_sensitive_words_page.dart';

class TeamKitManageV2Page extends StatefulWidget {
  const TeamKitManageV2Page({Key? key, required this.team}) : super(key: key);

  final NIMTeam team;

  @override
  State<TeamKitManageV2Page> createState() => _TeamKitManageV2PageState();
}

class _TeamKitManageV2PageState extends State<TeamKitManageV2Page> {
  static const int _maxVirtualMemberCount = 99999;
  static const int _minTeamMemberLimit = 3000;
  static const int _maxTeamMemberLimit = 5000;
  late NIMTeam _team;
  late NIMTeamJoinMode _joinMode;
  late NIMTeamAgreeMode _agreeMode;
  late NIMTeamInviteMode _inviteMode;
  late NIMTeamUpdateInfoMode _updateInfoMode;
  // late String _sensitiveWords;
  String _aitPrivilege = aitPrivilegeAll;
  StreamSubscription<NIMTeam>? _teamInfoSubscription;
  bool _updatingJoinMode = false;
  bool _updatingInviteAgree = false;
  bool _updatingInviteMode = false;
  bool _updatingUpdateInfo = false;
  bool _updatingAitPrivilege = false;
  bool _updatingSpeakInterval = false;
  bool _updatingVirtualMemberCount = false;
  bool _updatingMemberLimit = false;

  @override
  void initState() {
    super.initState();
    _virtualCountController = TextEditingController();
    _virtualCountFocusNode = FocusNode();
    _memberLimitController = TextEditingController();
    _memberLimitFocusNode = FocusNode();
    super.dispose();
  }

  Future<void> _refreshTeamInfo() async {
    final latest = await TeamRepo.getTeamInfo(_team.teamId, _team.teamType);
    if (latest != null && mounted) {
      setState(() {
        _team = latest;
        _joinMode = latest.joinMode;
        _agreeMode = latest.agreeMode;
        _inviteMode = latest.inviteMode;
        _updateInfoMode = latest.updateInfoMode;
        // _sensitiveWords = latest.intro ?? _sensitiveWords;
        _applyServerExtension(latest.serverExtension);
        _muteAll = _isTeamMuted(latest);
        _syncMemberLimitFromTeam(latest);
      });
    }
  }

  void _syncMemberLimitFromTeam(NIMTeam team) {
    _memberLimit = team.memberLimit;
    if (!_memberLimitFocusNode.hasFocus) {
      _memberLimitController.text = _memberLimit.toString();
    }
  }

  Future<void> _onSelectUpdateInfoMode() async {
    if (_updatingUpdateInfo) {
      return;
    }
    final strings = S.of(context);

    final selected = await _showOptionSheet(
      options: [
        strings.teamManageOptionAllEdit,
        strings.teamManageOptionOnlyManagers,
      ],
      currentIndex:
          _updateInfoMode == NIMTeamUpdateInfoMode.updateInfoModeAll ? 0 : 1,
    );
    if (selected == null) {
      return;
    }

    final targetMode = selected == 0
        ? NIMTeamUpdateInfoMode.updateInfoModeAll
        : NIMTeamUpdateInfoMode.updateInfoModeManager;
    if (_updateInfoMode == targetMode) {
      return;
    }

    if (!_hasManagePrivilege) {
      ChatToast.toast(S.of(context).teamNoOperatePermission);
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }

    setState(() {
      _updatingUpdateInfo = true;
    });

    final success = await TeamRepo.updateTeamInfoPrivilege(
      _team.teamId,
      _team.teamType,
      targetMode,
    );

    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _updatingUpdateInfo = false;
      });
      ChatToast.toast(S.of(context).teamSettingFailed);
      return;
    }

    setState(() {
      _updatingUpdateInfo = false;
      _updateInfoMode = targetMode;
    });

    _refreshTeamInfo();
  }

  Future<void> _onSelectAitPrivilege() async {
    if (_updatingAitPrivilege) {
      return;
    }
    final strings = S.of(context);

    final selected = await _showOptionSheet(
      options: [
        strings.teamManageOptionAllMention,
        strings.teamManageOptionOnlyManagersMention,
      ],
      currentIndex: _aitPrivilege == aitPrivilegeAll ? 0 : 1,
    );
    if (selected == null) {
      return;
    }

    final targetPrivilege =
        selected == 0 ? aitPrivilegeAll : aitPrivilegeManager;
    if (_aitPrivilege == targetPrivilege) {
      return;
    }

    if (!_hasManagePrivilege) {
      ChatToast.toast(S.of(context).teamNoOperatePermission);
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }

    setState(() {
      _updatingAitPrivilege = true;
    });

    final latestExtension = await _latestTeamExtension();
    final extension = writeTeamExtensionValue(
        latestExtension, aitPrivilegeKey, targetPrivilege);
    final success = await TeamRepo.updateTeamExtension(
      _team.teamId,
      _team.teamType,
      extension,
    );

    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _updatingAitPrivilege = false;
      });
      ChatToast.toast(S.of(context).teamSettingFailed);
      return;
    }

    setState(() {
      _updatingAitPrivilege = false;
      _aitPrivilege = targetPrivilege;
      _serverExtensionCache = extension;
    });

    _refreshTeamInfo();
  }

  Future<void> _handleForbidRecallToggle(bool value) async {
    if (_updatingForbidRecall) {
      return;
    }
    if (!_hasManagePrivilege) {
      ChatToast.toast(S.of(context).teamNoOperatePermission);
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }

    final previous = _forbidMemberRecall;

    setState(() {
      _updatingForbidRecall = true;
      _forbidMemberRecall = value;
    });

    final latestExtension = await _latestTeamExtension();
    final extension = writeTeamExtensionFlag(
      latestExtension,
      kTeamExtensionForbidRecall,
      value,
    );

    final success = await TeamRepo.updateTeamExtension(
      _team.teamId,
      _team.teamType,
      extension,
    );

    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _updatingForbidRecall = false;
        _forbidMemberRecall = previous;
      });
      ChatToast.toast(S.of(context).teamSettingFailed);
      return;
    }

    setState(() {
      _updatingForbidRecall = false;
    });

    _serverExtensionCache = extension;

    _refreshTeamInfo();
  }

  Future<void> _handleForbidAddFriendToggle(bool value) async {
    if (_updatingForbidAddFriend) {
      return;
    }
    if (!_hasManagePrivilege) {
      ChatToast.toast(S.of(context).teamNoOperatePermission);
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }

    final previous = _forbidMemberAddFriend;

    setState(() {
      _updatingForbidAddFriend = true;
      _forbidMemberAddFriend = value;
    });

    final latestExtension = await _latestTeamExtension();
    final extension = writeTeamExtensionFlag(
      latestExtension,
      kTeamExtensionForbidAddFriend,
      value,
    );

    final success = await TeamRepo.updateTeamExtension(
      _team.teamId,
      _team.teamType,
      extension,
    );

    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _updatingForbidAddFriend = false;
        _forbidMemberAddFriend = previous;
      });
      ChatToast.toast(S.of(context).teamSettingFailed);
      return;
    }

    setState(() {
      _updatingForbidAddFriend = false;
    });

    _serverExtensionCache = extension;

    _refreshTeamInfo();
  }

  Future<void> _handleAnnouncePopupToggle(bool value) async {
    if (_updatingAnnouncePopup) {
      return;
    }
    if (!_hasManagePrivilege) {
      ChatToast.toast(S.of(context).teamNoOperatePermission);
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }

    final previousEnabled = _announcePopupRemind;
    final previousTimestamp = _announcePopupTimestamp;

    setState(() {
      _updatingAnnouncePopup = true;
      _announcePopupRemind = value;
    });

    final int timestampToPersist = _announcePopupTimestamp ?? 0;
    final latestExtension = await _latestTeamExtension();

    var extension = writeTeamExtensionValue(
      latestExtension,
      kTeamExtensionAnnounceTimestamp,
      timestampToPersist,
    );

    extension = writeTeamExtensionFlag(
      extension,
      kTeamExtensionAnnouncePopupRemind,
      value,
    );

    final success = await TeamRepo.updateTeamExtension(
      _team.teamId,
      _team.teamType,
      extension,
    );

    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _updatingAnnouncePopup = false;
        _announcePopupRemind = previousEnabled;
        _announcePopupTimestamp = previousTimestamp;
      });
      ChatToast.toast(S.of(context).teamSettingFailed);
      return;
    }

    setState(() {
      _updatingAnnouncePopup = false;
      _announcePopupTimestamp = timestampToPersist;
    });

    _serverExtensionCache = extension;

    _refreshTeamInfo();
  }

  Future<void> _handleTextOnlyModeToggle(bool value) async {
    if (_updatingTextOnlyMode) {
      return;
    }
    if (!_hasManagePrivilege) {
      ChatToast.toast(S.of(context).teamNoOperatePermission);
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }

    final previous = _textOnlyMode;

    setState(() {
      _updatingTextOnlyMode = true;
      _textOnlyMode = value;
    });

    final latestExtension = await _latestTeamExtension();
    final extension = writeTeamExtensionFlag(
      latestExtension,
      kTeamExtensionTextOnlyMode,
      value,
    );

    final success = await TeamRepo.updateTeamExtension(
      _team.teamId,
      _team.teamType,
      extension,
    );

    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _updatingTextOnlyMode = false;
        _textOnlyMode = previous;
      });
      ChatToast.toast(S.of(context).teamSettingFailed);
      return;
    }

    setState(() {
      _updatingTextOnlyMode = false;
    });

    _serverExtensionCache = extension;

    _refreshTeamInfo();
  }

  Future<void> _handleMuteAllToggle(bool value) async {
    if (_updatingMuteAll) {
      return;
    }
    if (!_hasManagePrivilege) {
      ChatToast.toast(S.of(context).teamNoOperatePermission);
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }

    final previous = _muteAll;
    setState(() {
      _updatingMuteAll = true;
      _muteAll = value;
    });

    final success = await TeamRepo.muteAllMembers(_team.teamId, value);

    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _updatingMuteAll = false;
        _muteAll = previous;
      });
      ChatToast.toast(S.of(context).teamSettingFailed);
      return;
    }

    setState(() {
      _updatingMuteAll = false;
    });

    _refreshTeamInfo();
  }

  Future<void> _onSelectInviteAgree() async {
    if (_updatingInviteAgree) {
      return;
    }
    final strings = S.of(context);
    final selected = await _showOptionSheet(
      options: [
        strings.teamManageOptionAutoPass,
        strings.teamManageOptionNeedMemberAgree,
      ],
      currentIndex: _agreeMode == NIMTeamAgreeMode.agreeModeAuth ? 1 : 0,
    );
    if (selected == null) {
      return;
    }

    final needAgree = selected == 1;
    final targetMode = needAgree
        ? NIMTeamAgreeMode.agreeModeAuth
        : NIMTeamAgreeMode.agreeModeNoAuth;
    if (_agreeMode == targetMode) {
      return;
    }

    if (!_hasManagePrivilege) {
      ChatToast.toast(S.of(context).teamNoOperatePermission);
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }

    setState(() {
      _updatingInviteAgree = true;
    });

    final bool success = await TeamRepo.updateBeInviteMode(
      _team.teamId,
      _team.teamType,
      needAgree,
    );

    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _updatingInviteAgree = false;
      });
      ChatToast.toast(S.of(context).teamSettingFailed);
      return;
    }

    setState(() {
      _updatingInviteAgree = false;
      _agreeMode = targetMode;
    });

    _refreshTeamInfo();
  }

  Future<int?> _showOptionSheet({
    required List<String> options,
    int? currentIndex,
  }) {
    const style = TextStyle(fontSize: 16, color: CommonColors.color_333333);
    return showCupertinoModalPopup<int>(
      context: context,
      builder: (_) => CupertinoActionSheet(
        actions: [
          for (var i = 0; i < options.length; i++)
            CupertinoActionSheetAction(
              isDefaultAction: currentIndex == i,
              onPressed: () => Navigator.of(context).pop(i),
              child: Text(options[i], style: style),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(S.of(context).teamCancel),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = S.of(context);
    return TransparentScaffold(
      title: strings.teamManage,
      body: Container(
        color: const Color(0xFFF5F6FA),
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
          children: [
            _buildCard([
              _buildNavTile(
                title: strings.teamManageSetManager,
                onTap: () {
                  NavigationHelper.pushPage(
                    context,
                    (_) => TeamKitManagerListPage(
                      tId: _team.teamId,
                    ),
                  );
                },
              ),
              // _buildDivider(),
              // _buildNavTile(
              //   title: strings.teamManageSensitiveWords,
              //   value: '',
              //   onTap: () {
              //     NavigationHelper.pushPage<Map<String, dynamic>?>(
              //       context,
              //       (_) => TeamKitSensitiveWordsPage(
              //         team: _team,
              //       ),
              //     ).then((value) {
              //       if (value != null) {
              //         setState(() {
              //           final NIMTeam? refreshed = value['team'] as NIMTeam?;
              //           final String? intro = value['intro'] as String?;
              //           if (refreshed != null) {
              //             _team = refreshed;
              //             _applyServerExtension(refreshed.serverExtension);
              //           }
              //           if (intro != null) {
              //             _sensitiveWords = intro;
              //           } else if (refreshed != null) {
              //             _sensitiveWords = refreshed.intro ?? '';
              //           }
              //         });
              //       }
              //     });
              //   },
              // ),
              _buildDivider(),
              _buildNavTile(
                title: strings.teamManageJoinVerify,
                value: _joinModeLabel,
                onTap: _onSelectJoinMode,
              ),
              _buildDivider(),
              _buildNavTile(
                title: strings.teamManageInviteMembers,
                value: _inviteModelLabel,
                onTap: _onSelectInviteMode,
              ),
              _buildDivider(),
              _buildNavTile(
                title: strings.teamManageBeInvitedVerify,
                value: _inviteAgreeLabel,
                onTap: _onSelectInviteAgree,
              ),
              _buildDivider(),
              _buildNavTile(
                title: strings.teamAitPermission,
                value: _updatingAitPrivilege
                    ? strings.teamManageUpdating
                    : _aitPrivilegeLabel,
                onTap: _onSelectAitPrivilege,
              ),
              _buildDivider(),
              _buildNavTile(
                title: strings.teamManageUpdateProfilePermission,
                value: _updatingUpdateInfo
                    ? strings.teamManageUpdating
                    : _updateInfoLabel,
                onTap: _onSelectUpdateInfoMode,
              ),
            ]),
            const SizedBox(height: 16),
            _buildCard([
              _buildVirtualMemberCountTile(),
              _buildDivider(),
              _buildMemberLimitTile(),
              _buildDivider(),
}
