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
import 'package:nim_chatkit_ui/l10n/S.dart' as chat_l10n;
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_send_page.dart';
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
  static const List<int> _speakIntervalOptions = <int>[
    0,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    20,
    30,
    40,
    50,
    60,
  ];

  bool _forbidMemberRecall = false;
  bool _forbidMemberAddFriend = false;
  bool _textOnlyMode = false;
  bool _announcePopupRemind = false;
  bool _muteAll = false;
  int _speakIntervalSeconds = 0;
  int _virtualMemberCount = 0;
  int _memberLimit = 0;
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
  bool _updatingForbidRecall = false;
  bool _updatingForbidAddFriend = false;
  bool _updatingTextOnlyMode = false;
  bool _updatingAnnouncePopup = false;
  bool _updatingMuteAll = false;
  String? _serverExtensionCache;
  int? _announcePopupTimestamp;
  List<UserInfoWithTeam> _mutedMembers = <UserInfoWithTeam>[];
  bool _loadingMutedMembers = false;
  bool _addingMutedMembers = false;
  final Set<String> _pendingUnmuteAccounts = <String>{};
  late final TextEditingController _virtualCountController;
  late final FocusNode _virtualCountFocusNode;
  late final TextEditingController _memberLimitController;
  late final FocusNode _memberLimitFocusNode;

  @override
  void initState() {
    super.initState();
    _virtualCountController = TextEditingController();
    _virtualCountFocusNode = FocusNode();
    _memberLimitController = TextEditingController();
    _memberLimitFocusNode = FocusNode();
    _team = widget.team;
    _syncMemberLimitFromTeam(_team);
    _joinMode = _team.joinMode;
    _agreeMode = _team.agreeMode;
    _inviteMode = _team.inviteMode;
    _updateInfoMode = _team.updateInfoMode;
    // _sensitiveWords = _team.intro ?? '';
    _applyServerExtension(_team.serverExtension);
    _muteAll = _isTeamMuted(_team);
    _teamInfoSubscription =
        NIMChatCache.instance.teamInfoNotifier.listen((teamInfo) {
      if (teamInfo.teamId == _team.teamId && mounted) {
        setState(() {
          _team = teamInfo;
          _joinMode = teamInfo.joinMode;
          _agreeMode = teamInfo.agreeMode;
          _inviteMode = teamInfo.inviteMode;
          _updateInfoMode = teamInfo.updateInfoMode;
          // _sensitiveWords = teamInfo.intro ?? _sensitiveWords;
          _applyServerExtension(teamInfo.serverExtension);
          _muteAll = _isTeamMuted(teamInfo);
          _syncMemberLimitFromTeam(teamInfo);
        });
      }
    });
    _fetchMutedMembers();
    _refreshTeamInfo();
  }

  @override
  void dispose() {
    _teamInfoSubscription?.cancel();
    _virtualCountController.dispose();
    _virtualCountFocusNode.dispose();
    _memberLimitController.dispose();
    _memberLimitFocusNode.dispose();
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

  Future<String?> _latestTeamExtension() async {
    final latest = await TeamRepo.getTeamInfo(_team.teamId, _team.teamType);
    return latest?.serverExtension ??
        _serverExtensionCache ??
        _team.serverExtension;
  }

  Future<void> _fetchMutedMembers() async {
    setState(() {
      _loadingMutedMembers = true;
    });

    final List<UserInfoWithTeam> collected = <UserInfoWithTeam>[];
    String? nextToken;
    bool finished = false;

    try {
      do {
        final option = NIMTeamMemberQueryOption(
          roleQueryType: NIMTeamMemberRoleQueryType.memberRoleQueryTypeAll,
          onlyChatBanned: true,
          limit: 100,
        );
        option.nextToken = nextToken;

        final result = await getIt<TeamProvider>().queryMemberList(
          _team.teamId,
          _team.teamType,
          option: option,
        );

        if (!result.isSuccess || result.data == null) {
          throw Exception('query mute member failed');
        }

        collected.addAll(result.data!.memberList);
        finished = result.data!.finished;
        nextToken = result.data!.nextToken;
      } while (!finished && (nextToken?.isNotEmpty ?? false));
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingMutedMembers = false;
        _mutedMembers = <UserInfoWithTeam>[];
      });
      ChatToast.toast(S.of(context).teamManageMutedLoadFailed);
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _loadingMutedMembers = false;
      _mutedMembers = sortList(collected) ?? <UserInfoWithTeam>[];
    });
  }

  Future<void> _openMuteMemberSelector() async {
    if (_addingMutedMembers) {
      return;
    }
    if (!_hasManagePrivilege) {
      ChatToast.toast(S.of(context).teamNoOperatePermission);
      return;
    }

    final myRole = NIMChatCache.instance.myTeamRole();
    final bool canPickManager = myRole == NIMTeamMemberRole.memberRoleOwner;

    final result = await NavigationHelper.pushPage<List<String>?>(
      context,
      (_) => TeamKitMemberListPage(
        tId: _team.teamId,
        showOwnerAndManager: canPickManager,
        hideOwner: true,
        isSelectModel: true,
        showAIMember: false,
      ),
    );

    if (!mounted || result == null || result.isEmpty) {
      return;
    }

    final filteredResult = result.where((account) {
      final member = NIMChatCache.instance.getTeamMember(account, _team.teamId);
      if (member == null) {
        return false;
      }
      if (myRole == NIMTeamMemberRole.memberRoleOwner) {
        return member.teamInfo.memberRole != NIMTeamMemberRole.memberRoleOwner;
      }
      return member.teamInfo.memberRole == NIMTeamMemberRole.memberRoleNormal;
    }).toList();

    if (filteredResult.isEmpty) {
      ChatToast.toast(S.of(context).teamManageNoOperableMember);
      return;
    }

    final existing =
        _mutedMembers.map((member) => member.teamInfo.accountId).toSet();
    final targets =
        filteredResult.where((account) => !existing.contains(account)).toList();

    if (targets.isEmpty) {
      ChatToast.toast(S.of(context).teamManageMutedAlready);
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }

    setState(() {
      _addingMutedMembers = true;
    });

    final List<String> failures = <String>[];

    for (final account in targets) {
      final muteResult =
          await NimCore.instance.teamService.setTeamMemberChatBannedStatus(
        _team.teamId,
        _team.teamType,
        account,
        true,
      );
      if (!muteResult.isSuccess) {
        failures.add(account);
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _addingMutedMembers = false;
    });

    if (failures.isEmpty) {
      ChatToast.toast(S.of(context).teamManageMutedSuccess);
    } else if (failures.length == targets.length) {
      ChatToast.toast(S.of(context).teamManageMutedFailed);
    } else {
      ChatToast.toast(S.of(context).teamManageMutedPartialFailed);
    }

    await _fetchMutedMembers();
  }

  Future<bool> _handleUnmuteMember(UserInfoWithTeam member) async {
    final accountId = member.teamInfo.accountId;
    if (_pendingUnmuteAccounts.contains(accountId)) {
      return false;
    }
    if (!_hasManagePrivilege) {
      ChatToast.toast(S.of(context).teamNoOperatePermission);
      return false;
    }
    if (!await haveConnectivity()) {
      return false;
    }

    setState(() {
      _pendingUnmuteAccounts.add(accountId);
    });

    final result =
        await NimCore.instance.teamService.setTeamMemberChatBannedStatus(
      _team.teamId,
      _team.teamType,
      accountId,
      false,
    );

    if (!mounted) {
      return false;
    }

    setState(() {
      _pendingUnmuteAccounts.remove(accountId);
    });

    if (!result.isSuccess) {
      ChatToast.toast(S.of(context).teamManageUnmuteFailed);
      return false;
    }

    setState(() {
      _mutedMembers
          .removeWhere((element) => element.teamInfo.accountId == accountId);
    });
    ChatToast.toast(S.of(context).teamManageUnmuteSuccess);
    return true;
  }

  void _showUnmuteConfirmDialog(BuildContext context, UserInfoWithTeam member) {
    showCommonDialog(
      context: context,
      content: S.of(context).teamUnmuteConfirmContent(
          member.getName(needAlias: false, needTeamNick: false)),
      positiveContent: S.of(context).teamManageUnmuteAction,
      navigateContent: S.of(context).teamCancel,
    ).then((value) {
      if (value == true) {
        _handleUnmuteMember(member);
      }
    });
  }

  Widget _buildMutedMembersSection() {
    if (_loadingMutedMembers) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                S.of(context).teamManageMutedLoading,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF8F9399),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_mutedMembers.isEmpty) {
      return const SizedBox.shrink();
    }

    const double itemEstimatedHeight = 66;
    const double itemDividerHeight = 1;
    const double maxListHeight = 360;
    final double estimatedHeight =
        _mutedMembers.length * (itemEstimatedHeight + itemDividerHeight);
    final double listHeight =
        estimatedHeight.clamp(0, maxListHeight).toDouble();

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        color: Colors.white,
        child: SizedBox(
          height: listHeight,
          child: ListView.separated(
            primary: false,
            itemCount: _mutedMembers.length,
            itemBuilder: (_, index) {
              return _buildMutedMemberItem(_mutedMembers[index]);
            },
            separatorBuilder: (_, __) => const Divider(
              height: 1,
              indent: 72,
              color: Color(0xFFE5E6EB),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMutedMemberItem(UserInfoWithTeam member) {
    final accountId = member.teamInfo.accountId;
    final processing = _pendingUnmuteAccounts.contains(accountId);
    final role = member.teamInfo.memberRole;
    final bool isPrivileged = role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager;
    final Color nameColor =
        isPrivileged ? const Color(0xFFE6605C) : CommonColors.color_333333;
    String? roleLabel;
    if (role == NIMTeamMemberRole.memberRoleOwner) {
      roleLabel = S.of(context).teamOwner;
    } else if (role == NIMTeamMemberRole.memberRoleManager) {
      roleLabel = S.of(context).teamManager;
    }

    final content = Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          CustomAvatar(
            width: 42,
            height: 42,
            avatar: member.getAvatar(),
            name: member.getName(needAlias: false, needTeamNick: false),
            bgCode: CustomAvatarColor.avatarColor(content: accountId),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.getName(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    color: nameColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  accountId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8F9399),
                  ),
                ),
              ],
            ),
          ),
          if (roleLabel != null)
            Container(
              margin: const EdgeInsets.only(left: 12),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0x14337EFF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                roleLabel,
                style: const TextStyle(
                  fontSize: 12,
                  color: CommonColors.color_337eff,
                ),
              ),
            ),
          TextButton(
            onPressed: () {
              _showUnmuteConfirmDialog(context, member);
            },
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              margin: const EdgeInsets.only(right: 14),
              decoration: BoxDecoration(
                  border: Border.all(color: '#E6605C'.toColor(), width: 1),
                  borderRadius: BorderRadius.circular(10)),
              child: Text(
                S.of(context).teamManageUnmuteAction,
                maxLines: 1,
                style: TextStyle(fontSize: 12, color: '#E6605C'.toColor()),
              ),
            ),
          ),
          if (processing)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );

    return Dismissible(
      key: ValueKey('muted-$accountId'),
      direction: _hasManagePrivilege
          ? DismissDirection.endToStart
          : DismissDirection.none,
      confirmDismiss: (direction) => _handleUnmuteMember(member),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: const Color(0xFFE6605C),
        child: Text(
          S.of(context).teamManageUnmuteAction,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.white,
          ),
        ),
      ),
      child: content,
    );
  }

  void _applyServerExtension(String? extension) {
    _serverExtensionCache = extension;
    _forbidMemberRecall =
        readTeamExtensionFlag(extension, kTeamExtensionForbidRecall);
    _forbidMemberAddFriend =
        readTeamExtensionFlag(extension, kTeamExtensionForbidAddFriend);
    _textOnlyMode =
        readTeamExtensionFlag(extension, kTeamExtensionTextOnlyMode);
    _announcePopupRemind =
        readTeamExtensionFlag(extension, kTeamExtensionAnnouncePopupRemind);
    _announcePopupTimestamp =
        readTeamExtensionInt(extension, kTeamExtensionAnnounceTimestamp);
    _speakIntervalSeconds =
        readTeamExtensionInt(extension, kTeamExtensionSpeakInterval) ?? 0;
    _virtualMemberCount =
        readTeamExtensionInt(extension, kTeamExtensionVirtualMemberCount) ?? 0;
    _virtualMemberCount = _virtualMemberCount.clamp(0, _maxVirtualMemberCount);
    if (!_virtualCountFocusNode.hasFocus) {
      _virtualCountController.text =
          _virtualMemberCount == 0 ? '' : _virtualMemberCount.toString();
    }
    _aitPrivilege =
        readTeamExtensionString(extension, aitPrivilegeKey) ?? aitPrivilegeAll;
  }

  bool get _hasManagePrivilege {
    final role = NIMChatCache.instance.myTeamRole();
    return role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager;
  }

  bool get _isTeamOwner {
    return NIMChatCache.instance.myTeamRole() ==
        NIMTeamMemberRole.memberRoleOwner;
  }

  bool _isTeamMuted(NIMTeam team) {
    final mode = team.chatBannedMode;
    return mode == NIMTeamChatBannedMode.chatBannedModeBannedNormal ||
        mode == NIMTeamChatBannedMode.chatBannedModeBannedAll;
  }

  String get _joinModeLabel {
    final strings = S.of(context);
    switch (_joinMode) {
      case NIMTeamJoinMode.joinModeApply:
        return strings.teamManageOptionAdminReview;
      case NIMTeamJoinMode.joinModeInvite:
        return strings.teamManageOptionRejectJoin;
      case NIMTeamJoinMode.joinModeFree:
      default:
        return strings.teamManageOptionAutoApprove;
    }
  }

  String get _inviteModelLabel {
    final strings = S.of(context);
    switch (_inviteMode) {
      case NIMTeamInviteMode.inviteModeManager:
        return strings.teamManageOptionOnlyManagers;
      case NIMTeamInviteMode.inviteModeAll:
      case NIMTeamInviteMode.unknown:
        return strings.teamManageOptionAllInvite;
    }
  }

  String get _speakIntervalLabel {
    final strings = S.of(context);
    if (_speakIntervalSeconds <= 0) {
      return strings.teamManageSpeakIntervalOff;
    }
    return strings.teamManageSpeakIntervalValue(_speakIntervalSeconds);
  }

  List<int> get _resolvedSpeakIntervalOptions {
    if (_speakIntervalOptions.contains(_speakIntervalSeconds)) {
      return _speakIntervalOptions;
    }
    final List<int> resolved = List<int>.from(_speakIntervalOptions);
    resolved.add(_speakIntervalSeconds);
    resolved.sort();
    return resolved;
  }

  String get _inviteAgreeLabel {
    final strings = S.of(context);
    switch (_agreeMode) {
      case NIMTeamAgreeMode.agreeModeAuth:
        return strings.teamManageOptionNeedInviteeAgree;
      case NIMTeamAgreeMode.agreeModeNoAuth:
      default:
        return strings.teamManageOptionNoInviteeAgree;
    }
  }

  String get _updateInfoLabel {
    final strings = S.of(context);
    return _updateInfoMode == NIMTeamUpdateInfoMode.updateInfoModeAll
        ? strings.teamAllMember
        : strings.teamManageOptionOnlyManagers;
  }

  String get _aitPrivilegeLabel {
    final strings = S.of(context);
    return _aitPrivilege == aitPrivilegeAll
        ? strings.teamAllMember
        : strings.teamManageOptionOnlyManagers;
  }

  Future<void> _onSelectJoinMode() async {
    if (_updatingJoinMode) {
      return;
    }
    final strings = S.of(context);
    final selected = await _showOptionSheet(
      options: [
        strings.teamManageOptionAutoApprove,
        strings.teamManageOptionAdminReview,
        strings.teamManageOptionRejectJoin,
      ],
      currentIndex: _joinMode == NIMTeamJoinMode.joinModeInvite
          ? 2
          : _joinMode == NIMTeamJoinMode.joinModeApply
              ? 1
              : 0,
    );
    if (selected == null) {
      return;
    }

    final targetMode = {
      0: NIMTeamJoinMode.joinModeFree,
      1: NIMTeamJoinMode.joinModeApply,
      2: NIMTeamJoinMode.joinModeInvite,
    }[selected]!;
    if (_joinMode == targetMode) {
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
      _updatingJoinMode = true;
    });

    final params = NIMUpdateTeamInfoParams()..joinMode = targetMode;
    final result = await NimCore.instance.teamService.updateTeamInfo(
        _team.teamId, _team.teamType, params, NIMAntispamConfig());
    final bool success = result.isSuccess;

    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _updatingJoinMode = false;
      });
      ChatToast.toast(S.of(context).teamSettingFailed);
      return;
    }

    setState(() {
      _updatingJoinMode = false;
      _joinMode = targetMode;
    });

    _refreshTeamInfo();
  }

  Future<void> _onSelectInviteMode() async {
    if (_updatingInviteMode) {
      return;
    }
    final strings = S.of(context);

    final selected = await _showOptionSheet(
      options: [
        strings.teamManageOptionAllInvite,
        strings.teamManageOptionOnlyManagers,
      ],
      currentIndex: _inviteMode == NIMTeamInviteMode.inviteModeManager ? 1 : 0,
    );
    if (selected == null) {
      return;
    }

    final targetMode = selected == 1
        ? NIMTeamInviteMode.inviteModeManager
        : NIMTeamInviteMode.inviteModeAll;
    if (_inviteMode == targetMode) {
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
      _updatingInviteMode = true;
    });

    final success = await TeamRepo.updateInviteMode(
      _team.teamId,
      _team.teamType,
      targetMode,
    );

    if (!mounted) {
      return;
    }

    if (!success) {
      setState(() {
        _updatingInviteMode = false;
      });
      ChatToast.toast(S.of(context).teamSettingFailed);
      return;
    }

    setState(() {
      _updatingInviteMode = false;
      _inviteMode = targetMode;
    });

    _refreshTeamInfo();
  }

  Future<void> _applySpeakIntervalUpdate(int targetSeconds) async {
    if (_updatingSpeakInterval || targetSeconds == _speakIntervalSeconds) {
      return;
    }
    final strings = S.of(context);
    if (!_hasManagePrivilege) {
      ChatToast.toast(strings.teamNoOperatePermission);
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }

    setState(() {
      _updatingSpeakInterval = true;
    });

    final latestExtension = await _latestTeamExtension();
    final extension = writeTeamExtensionValue(
      latestExtension,
      kTeamExtensionSpeakInterval,
      targetSeconds == 0 ? null : targetSeconds,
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
        _updatingSpeakInterval = false;
      });
      ChatToast.toast(strings.teamSettingFailed);
      return;
    }

    setState(() {
      _updatingSpeakInterval = false;
      _speakIntervalSeconds = targetSeconds;
    });
    _serverExtensionCache = extension;
    _refreshTeamInfo();
  }

  Future<void> _applyVirtualMemberCountUpdate(String rawValue) async {
    if (_updatingVirtualMemberCount) {
      return;
    }

    final trimmed = rawValue.trim();
    final int targetValue = (trimmed.isEmpty ? 0 : (int.tryParse(trimmed) ?? 0))
        .clamp(0, _maxVirtualMemberCount);
    if (targetValue == _virtualMemberCount) {
      return;
    }

    final strings = S.of(context);
    if (!_hasManagePrivilege) {
      ChatToast.toast(strings.teamNoOperatePermission);
      _virtualCountController.text =
          _virtualMemberCount == 0 ? '' : _virtualMemberCount.toString();
      return;
    }
    if (!await haveConnectivity()) {
      _virtualCountController.text =
          _virtualMemberCount == 0 ? '' : _virtualMemberCount.toString();
      return;
    }

    final previous = _virtualMemberCount;
    setState(() {
      _updatingVirtualMemberCount = true;
      _virtualMemberCount = targetValue;
    });

    final latestExtension = await _latestTeamExtension();
    final extension = writeTeamExtensionValue(
      latestExtension,
      kTeamExtensionVirtualMemberCount,
      targetValue <= 0 ? null : targetValue,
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
        _updatingVirtualMemberCount = false;
        _virtualMemberCount = previous;
      });
      _virtualCountController.text = previous == 0 ? '' : previous.toString();
      ChatToast.toast(strings.teamSettingFailed);
      return;
    }

    setState(() {
      _updatingVirtualMemberCount = false;
    });

    _serverExtensionCache = extension;
    _refreshTeamInfo();
  }

  Future<void> _applyMemberLimitUpdate(String rawValue) async {
    if (_updatingMemberLimit) {
      return;
    }

    final strings = S.of(context);
    final trimmed = rawValue.trim();
    final targetValue = int.tryParse(trimmed);

    if (!_hasManagePrivilege) {
      ChatToast.toast(strings.teamNoOperatePermission);
      _memberLimitController.text = _memberLimit.toString();
      return;
    }
    if (!await haveConnectivity()) {
      _memberLimitController.text = _memberLimit.toString();
      return;
    }

    if (targetValue == null ||
        targetValue < _minTeamMemberLimit ||
        targetValue > _maxTeamMemberLimit) {
      _memberLimitController.text = _memberLimit.toString();
      ChatToast.toast(strings.teamManageMemberLimitRangeInvalid);
      return;
    }
    if (targetValue == _memberLimit) {
      return;
    }

    final previous = _memberLimit;
    setState(() {
      _updatingMemberLimit = true;
      _memberLimit = targetValue;
    });

    final params = NIMUpdateTeamInfoParams()..memberLimit = targetValue;
    final result = await NimCore.instance.teamService.updateTeamInfo(
      _team.teamId,
      _team.teamType,
      params,
      NIMAntispamConfig(),
    );

    if (!mounted) {
      return;
    }

    if (!result.isSuccess) {
      setState(() {
        _updatingMemberLimit = false;
        _memberLimit = previous;
      });
      _memberLimitController.text = previous.toString();
      ChatToast.toast(strings.teamSettingFailed);
      return;
    }

    setState(() {
      _updatingMemberLimit = false;
    });

    _refreshTeamInfo();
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
            // if (_isTeamOwner) ...[
            //   _buildCard([
            //     _buildNavTile(
            //       title: chat_l10n.S.of(context).luckyBagSendTitle,
            //       onTap: () {
            //         NavigationHelper.pushPage(
            //           context,
            //           (_) => LuckyBagSendPage(teamId: _team.teamId),
            //         );
            //       },
            //     ),
            //   ]),
            //   const SizedBox(height: 12),
            // ],
            _buildCard([
              if (_isTeamOwner)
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
              if (_isTeamOwner) _buildDivider(),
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
              _buildSpeakIntervalTile(),
              _buildDivider(),
              _buildSwitchTile(
                title: strings.teamManageForbidRecall,
                value: _forbidMemberRecall,
                onChanged: (value) {
                  if (_updatingForbidRecall) {
                    return;
                  }
                  _handleForbidRecallToggle(value);
                },
              ),
              _buildDivider(),
              _buildSwitchTile(
                title: strings.teamManageForbidAddFriend,
                value: _forbidMemberAddFriend,
                onChanged: (value) {
                  if (_updatingForbidAddFriend) {
                    return;
                  }
                  _handleForbidAddFriendToggle(value);
                },
              ),
              _buildDivider(),
              _buildSwitchTile(
                title: strings.teamManageTextOnly,
                value: _textOnlyMode,
                onChanged: (value) {
                  if (_updatingTextOnlyMode) {
                    return;
                  }
                  _handleTextOnlyModeToggle(value);
                },
              ),
              _buildDivider(),
              _buildSwitchTile(
                title: strings.teamManageAnnouncePopup,
                value: _announcePopupRemind,
                onChanged: (value) {
                  if (_updatingAnnouncePopup) {
                    return;
                  }
                  _handleAnnouncePopupToggle(value);
                },
              ),
              _buildDivider(),
              _buildSwitchTile(
                title: strings.teamManageMuteAll,
                value: _muteAll,
                onChanged: (value) {
                  if (_updatingMuteAll) {
                    return;
                  }
                  _handleMuteAllToggle(value);
                },
              ),
            ]),
            const SizedBox(height: 8),
            Center(
              child: Text(
                strings.teamManageMuteAllHint,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF8F9399),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
              ),
              child: InkWell(
                onTap: _openMuteMemberSelector,
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    const Icon(Icons.add_circle_outline,
                        color: Color(0xFF337EFF), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        strings.teamManageAddMuted,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF337EFF),
                        ),
                      ),
                    ),
                    if (_addingMutedMembers)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      const Icon(Icons.chevron_right, color: Color(0xFFCACDD4)),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
            if (_loadingMutedMembers || _mutedMembers.isNotEmpty)
              const SizedBox(height: 12),
            _buildMutedMembersSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, indent: 16, color: Color(0xFFE5E6EB));
  }

  Widget _buildNavTile({
    required String title,
    String? value,
    VoidCallback? onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  color: CommonColors.color_333333,
                ),
              ),
            ),
            if (value != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF8F9399),
                  ),
                ),
              ),
            const Icon(Icons.chevron_right, color: Color(0xFFCACDD4)),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                color: CommonColors.color_333333,
              ),
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeColor: CommonColors.color_337eff,
            onChanged: onChanged,
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  Widget _buildSpeakIntervalTile() {
    final strings = S.of(context);
    final List<int> options = _resolvedSpeakIntervalOptions;
    final bool menuEnabled = _hasManagePrivilege && !_updatingSpeakInterval;

    return SizedBox(
      height: 52,
      child: Row(
        children: [
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              strings.teamManageSpeakInterval,
              style: const TextStyle(
                fontSize: 16,
                color: CommonColors.color_333333,
              ),
            ),
          ),
          PopupMenuButton<int>(
            enabled: menuEnabled,
            tooltip: '',
            position: PopupMenuPosition.under,
            constraints: const BoxConstraints(maxHeight: 200),
            clipBehavior: Clip.hardEdge,
            onSelected: (value) {
              _applySpeakIntervalUpdate(value);
            },
            itemBuilder: (_) => [
              for (final seconds in options)
                PopupMenuItem<int>(
                  value: seconds,
                  child: Text(seconds == 0
                      ? strings.teamManageSpeakIntervalOff
                      : strings.teamManageSpeakIntervalValue(seconds)),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.transparent,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _updatingSpeakInterval
                        ? const SizedBox(
                            key: ValueKey('speak-interval-loading'),
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            _speakIntervalLabel,
                            key: ValueKey(
                                'speak-interval-$_speakIntervalSeconds'),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF8F9399),
                            ),
                          ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 20,
                    color: menuEnabled
                        ? const Color(0xFF8F9399)
                        : const Color(0xFFBDC1C9),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  Widget _buildVirtualMemberCountTile() {
    final strings = S.of(context);
    final bool enabled = _hasManagePrivilege && !_updatingVirtualMemberCount;

    return SizedBox(
      height: 52,
      child: Row(
        children: [
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              strings.teamManageVirtualMemberCount,
              style: TextStyle(
                fontSize: 16,
                color: CommonColors.color_333333,
              ),
            ),
          ),
          SizedBox(
            width: 100,
            child: TextField(
              controller: _virtualCountController,
              focusNode: _virtualCountFocusNode,
              enabled: enabled,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(5),
              ],
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF8F9399),
              ),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: '0',
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: Color(0xFFBDC1C9),
                ),
              ),
              onSubmitted: _applyVirtualMemberCountUpdate,
              onEditingComplete: () {
                _applyVirtualMemberCountUpdate(_virtualCountController.text);
                FocusScope.of(context).unfocus();
              },
            ),
          ),
          if (_updatingVirtualMemberCount)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  Widget _buildMemberLimitTile() {
    final strings = S.of(context);
    final bool enabled = _hasManagePrivilege && !_updatingMemberLimit;

    return SizedBox(
      height: 52,
      child: Row(
        children: [
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              strings.teamManageMemberLimit,
              style: const TextStyle(
                fontSize: 16,
                color: CommonColors.color_333333,
              ),
            ),
          ),
          SizedBox(
            width: 100,
            child: TextField(
              controller: _memberLimitController,
              focusNode: _memberLimitFocusNode,
              enabled: enabled,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF8F9399),
              ),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: '3000-5000',
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: Color(0xFFBDC1C9),
                ),
              ),
              onSubmitted: _applyMemberLimitUpdate,
              onEditingComplete: () {
                _applyMemberLimitUpdate(_memberLimitController.text);
                FocusScope.of(context).unfocus();
              },
            ),
          ),
          if (_updatingMemberLimit)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }
}
