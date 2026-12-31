// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:common/error_code.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:common/common.dart';

import 'package:intl/intl.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:netease_common_ui/widgets/update_text_info_page.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/repo/conversation_repo.dart';
import 'package:nim_conversationkit_ui/service/pin_manager.dart';
import 'package:nim_chatkit/repo/contact_repo.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_teamkit_ui/helper/team_member_message_helper.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/services/team/team_provider.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_teamkit_ui/helper/navigation_helper.dart';
import 'package:nim_teamkit_ui/helper/team_member_message_helper.dart';
import 'package:common/utils/copy_menu_helper.dart';
import 'package:netease_common_ui/base/default_language.dart';

import '../../l10n/S.dart';

class TeamKitMemberProfilePage extends StatefulWidget {
  final String teamId;
  final String accountId;
  final bool isGroupTeam;
  final UserInfoWithTeam? initialMember;

  const TeamKitMemberProfilePage({
    Key? key,
    required this.teamId,
    required this.accountId,
    this.isGroupTeam = false,
    this.initialMember,
  }) : super(key: key);

  @override
  State<TeamKitMemberProfilePage> createState() =>
      _TeamKitMemberProfilePageState();
}

class _TeamKitMemberProfilePageState extends State<TeamKitMemberProfilePage> {
  UserInfoWithTeam? _member;
  NIMTeam? _team;
  NIMUserInfo? _userInfo;
  bool _loading = true;
  bool _muteStatusLoaded = false;
  bool _isMuted = false;
  bool _muting = false;
  bool _managerProcessing = false;
  bool _removing = false;
  bool _isFriend = false;
  bool _friendshipChecked = false;
  bool _addFriendProcessing = false;
  bool _friendRequestSent = false;
  bool _friendSettingsLoaded = false;
  bool _stickTop = false;
  String? _conversationId;
  bool _stickTopProcessing = false;
  bool _blacklistProcessing = false;
  bool _clearHistoryProcessing = false;
  bool _deleteFriendProcessing = false;
  bool _updatingTeamNick = false;
  bool _isBlackList = false;
  StreamSubscription<List<UserInfoWithTeam>>? _memberSubscription;

  @override
  void initState() {
    super.initState();
    _member = widget.initialMember;
    _loadInitialData();
    _isBlackList = ContactRepo.isBlockList(widget.accountId);
    _checkFriendStatus();
    _memberSubscription =
        NIMChatCache.instance.teamMembersNotifier.listen((members) {
      if (!mounted) {
        return;
      }
      final updated = _findMember(members);
      if (updated != null) {
        setState(() {
          _member = updated;
        });
      }
    });
  }

  @override
  void dispose() {
    _memberSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final cached =
        NIMChatCache.instance.getTeamMember(widget.accountId, widget.teamId);
    if (mounted && cached != null) {
      setState(() {
        _member = cached;
        _loading = false;
      });
    }
    if (cached == null) {
      await NIMChatCache.instance.fetchTeamMember(widget.teamId);
    }

    final team =
        await TeamRepo.getTeamInfo(widget.teamId, NIMTeamType.typeNormal);
    final userResult =
        await NimCore.instance.userService.getUserList([widget.accountId]);
    final user = userResult.isSuccess && userResult.data?.isNotEmpty == true
        ? userResult.data!.first
        : null;

    final muted = await _queryMuteStatus(team);

    if (!mounted) {
      return;
    }

    setState(() {
      _team = team ?? _team;
      _userInfo = user ?? _userInfo;
      _isMuted = muted;
      _muteStatusLoaded = true;
      _loading = false;
    });
  }

  Future<void> _checkFriendStatus() async {
    Future<void> applyFriendStatus(bool isFriend) async {
      if (!mounted) {
        return;
      }
      setState(() {
        _isFriend = isFriend;
        _friendshipChecked = true;
        if (isFriend) {
          _friendRequestSent = false;
        }
        _isBlackList = ContactRepo.isBlockList(widget.accountId);
        _friendSettingsLoaded = false;
      });
      if (isFriend) {
        await _initFriendSettings();
      }
    }

    if (_isSelf) {
      await applyFriendStatus(true);
      return;
    }

    final contactProvider = getIt<ContactProvider>();
    final cachedContact = contactProvider.getContactInCache(widget.accountId);
    bool? cachedFriend;
    if (cachedContact != null) {
      final cachedFriendValue = cachedContact.friend != null;
      cachedFriend = cachedFriendValue;
      await applyFriendStatus(cachedFriendValue);
      if (cachedFriendValue) {
        return;
      }
    }

    if (!await haveConnectivity()) {
      if (!mounted) {
        return;
      }
      if (!_friendshipChecked) {
        await applyFriendStatus(cachedFriend ?? false);
      }
      return;
    }

    try {
      final result = await ContactRepo.isFriend(widget.accountId);
      if (!mounted) {
        return;
      }
      await applyFriendStatus(result);
    } catch (_) {
      await applyFriendStatus(cachedFriend ?? false);
    }
  }

  Future<void> _initFriendSettings() async {
    if (!mounted) {
      return;
    }
    setState(() {
      _friendSettingsLoaded = false;
    });
    final convResult =
        await NimCore.instance.conversationIdUtil.p2pConversationId(
      widget.accountId,
    );
    final convId = convResult.data;
    bool stick = false;
    if (convId != null) {
      final conversation = await ConversationRepo.getConversation(convId);
      if (conversation.data != null) {
        stick = conversation.data!.stickTop;
      }
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _conversationId = convId;
      _stickTop = stick;
      _friendSettingsLoaded = true;
    });
  }

  UserInfoWithTeam? _findMember(List<UserInfoWithTeam> members) {
    for (final item in members) {
      if (item.teamInfo.accountId == widget.accountId) {
        return item;
      }
    }
    return null;
  }

  Future<bool> _queryMuteStatus(NIMTeam? team) async {
    if (widget.isGroupTeam) {
      return false;
    }
    bool found = false;
    String? nextToken;
    final teamType = team?.teamType ?? NIMTeamType.typeNormal;
    try {
      do {
        final option = NIMTeamMemberQueryOption(
          roleQueryType: NIMTeamMemberRoleQueryType.memberRoleQueryTypeAll,
          onlyChatBanned: true,
          limit: 100,
        );
        option.nextToken = nextToken;
        final result = await getIt<TeamProvider>()
            .queryMemberList(widget.teamId, teamType, option: option);
        if (!result.isSuccess || result.data == null) {
          break;
        }
        final list = result.data!.memberList;
        for (final member in list) {
          if (member.teamInfo.accountId == widget.accountId) {
            found = true;
            return true;
          }
        }
        if (result.data!.finished ||
            result.data!.nextToken == null ||
            result.data!.nextToken!.isEmpty) {
          break;
        }
        nextToken = result.data!.nextToken;
      } while (true);
    } catch (_) {
      return _isMuted;
    }
    return found;
  }

  bool get _isSelf =>
      widget.accountId == getIt<IMLoginService>().userInfo?.accountId;

  NIMTeamMemberRole? get _targetRole => _member?.teamInfo.memberRole;

  bool get _canMuteMember {
    if (widget.isGroupTeam || _isSelf) {
      return false;
    }
    final myRole = NIMChatCache.instance.myTeamRole();
    if (myRole != NIMTeamMemberRole.memberRoleOwner &&
        myRole != NIMTeamMemberRole.memberRoleManager) {
      return false;
    }
    if (_targetRole == NIMTeamMemberRole.memberRoleOwner) {
      return false;
    }
    return true;
  }

  // ignore: unused_element
  bool get _canToggleManager {
    if (widget.isGroupTeam || _isSelf) {
      return false;
    }
    if (_targetRole == NIMTeamMemberRole.memberRoleOwner) {
      return false;
    }
    final myRole = NIMChatCache.instance.myTeamRole();
    return myRole == NIMTeamMemberRole.memberRoleOwner;
  }

  bool get _canEditTeamNick {
    if (widget.isGroupTeam || _isSelf) {
      return false;
    }
    final myRole = NIMChatCache.instance.myTeamRole();
    final targetRole = _targetRole;
    if (myRole == null || targetRole == null) {
      return false;
    }
    if (myRole == NIMTeamMemberRole.memberRoleOwner) {
      return targetRole != NIMTeamMemberRole.memberRoleOwner;
    }
    if (myRole == NIMTeamMemberRole.memberRoleManager) {
      return targetRole == NIMTeamMemberRole.memberRoleNormal;
    }
    return false;
  }

  bool get _canRemoveMember {
    if (widget.isGroupTeam || _isSelf) {
      return false;
    }
    final targetRole = _targetRole;
    if (targetRole == NIMTeamMemberRole.memberRoleOwner) {
      return false;
    }
    final myRole = NIMChatCache.instance.myTeamRole();
    if (myRole == NIMTeamMemberRole.memberRoleOwner) {
      return true;
    }
    if (myRole == NIMTeamMemberRole.memberRoleManager &&
        targetRole == NIMTeamMemberRole.memberRoleNormal) {
      return true;
    }
    return false;
  }

  String? get _avatarUrl {
    if (_member != null) {
      return _member!.getAvatar();
    }
    return _userInfo?.avatar;
  }

  String? get _alias {
    final contact =
        getIt<ContactProvider>().getContactInCache(widget.accountId);
    final alias = contact?.friend?.alias?.trim();
    if (alias != null && alias.isNotEmpty) {
      return alias;
    }
    return null;
  }

  String get _nickname {
    final name = _userInfo?.name?.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    try {
      final memberName =
          _member?.getName(needAlias: false, needTeamNick: false);
      if (memberName != null && memberName.isNotEmpty) {
        return memberName;
      }
    } catch (_) {
      // ignore and fall back to account id
    }
    return widget.accountId;
  }

  String get _displayName {
    if (_member != null) {
      final value = _member!.getName();
      if (value.isNotEmpty) {
        return value;
      }
    }
    if (_userInfo?.name?.isNotEmpty == true) {
      return _userInfo!.name!;
    }
    return widget.accountId;
  }

  String get _teamNickLabel {
    final nick = _member?.teamInfo.teamNick;
    if (nick?.isNotEmpty == true) {
      return nick!;
    }
    return _member?.getName() ?? widget.accountId;
  }

  String get _joinTimeLabel {
    final joinTime = _member?.teamInfo.joinTime;
    if (joinTime == null || joinTime <= 0) {
      return S.of(context).teamMemberProfileNicknameUnset;
    }
    final date = DateTime.fromMillisecondsSinceEpoch(joinTime);
    return DateFormat('yyyy-MM-dd HH:mm').format(date);
  }

  String get _roleLabel {
    final role = _targetRole;
    if (role == NIMTeamMemberRole.memberRoleOwner) {
      return S.of(context).teamOwner;
    }
    if (role == NIMTeamMemberRole.memberRoleManager) {
      return S.of(context).teamManager;
    }
    return S.of(context).teamMemberTitle;
  }

  void _openTeamNickEditor() {
    if (!_canEditTeamNick) {
      return;
    }
    final currentNick = _member?.teamInfo.teamNick;
    NavigationHelper.pushPage(
      context,
      (context) => UpdateTextInfoPage(
        title: S.of(context).teamMemberProfileTeamNick,
        content: currentNick,
        maxLength: 64,
        maxLines: 1,
        privilege: true,
        onSave: _updateMemberTeamNick,
        sureStr: S.of(context).teamSave,
      ),
    );
  }

  Future<bool> _updateMemberTeamNick(String nickname) async {
    if (!_canEditTeamNick || _updatingTeamNick) {
      return false;
    }
    final trimmed = nickname.trim();
    final currentNick = _member?.teamInfo.teamNick ?? '';
    if (trimmed == currentNick) {
      return true;
    }
    if (!await haveConnectivity()) {
      ChatToast.toast(S.of(context).teamSettingFailed);
      return false;
    }
    if (mounted) {
      setState(() {
        _updatingTeamNick = true;
      });
    }
    final teamType = _team?.teamType ?? NIMTeamType.typeNormal;
    final success = await TeamRepo.updateMemberNick(
      widget.teamId,
      teamType,
      widget.accountId,
      trimmed,
    );
    if (success) {
      await NIMChatCache.instance.fetchTeamMember(widget.teamId);
    } else {
      ChatToast.toast(S.of(context).teamSettingFailed);
    }
    if (mounted) {
      setState(() {
        _updatingTeamNick = false;
      });
    }
    return success;
  }

  Future<void> _openAliasEditor() async {
    if (!_isFriend) {
      return;
    }

    final contact =
        getIt<ContactProvider>().getContactInCache(widget.accountId);
    final currentAlias = contact?.friend?.alias;

    Future<bool> saveAlias(String alias) async {
      if (!await haveConnectivity()) {
        return false;
      }
      final trimmed = alias.trim();
      final result = await ContactRepo.updateAlias(widget.accountId, trimmed);
      if (!result.isSuccess) {
        ChatToast.toast(ErrorCode.message(
          result.code,
          locale: CommonUIDefaultLanguage.commonDefaultLanguage,
        ));
      }
      return result.isSuccess;
    }

    await NavigationHelper.pushPage(
      context,
      (context) => UpdateTextInfoPage(
        title: S.of(context).teamMemberProfileRemark,
        content: currentAlias,
        maxLength: 128,
        maxLines: 1,
        privilege: true,
        onSave: saveAlias,
        sureStr: S.of(context).teamSave,
      ),
    );

    if (!mounted) {
      return;
    }
    await NIMChatCache.instance.fetchTeamMember(widget.teamId);
    _loadInitialData();
  }

  Future<void> _sendMessage() async {
    goToP2pChat(context, widget.accountId);
  }

  Future<void> _addFriend({NIMFriendAddMode? mode}) async {
    if (_addFriendProcessing || _friendRequestSent || _isSelf) {
      return;
    }

    if (!await haveConnectivity()) {
      return;
    }

    setState(() {
      _addFriendProcessing = true;
    });

    if (ContactRepo.isBlockList(widget.accountId)) {
      await ContactRepo.removeBlocklist(widget.accountId);
    }

    final result = await ContactRepo.addFriend(
      widget.accountId,
      mode ?? NIMFriendAddMode.nimFriendModeTypeApply,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _addFriendProcessing = false;
      if (result.isSuccess) {
        _friendRequestSent = true;
      }
    });

    if (result.isSuccess) {
      ChatToast.toast(
        S.of(context).teamMemberProfileFriendRequestSent,
      );
      await _checkFriendStatus();
    } else {
      ChatToast.toast(ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      ));
    }
  }

  Future<void> _toggleMute(bool value) async {
    if (_muting) {
      return;
    }
    if (!(await haveConnectivity())) {
      return;
    }
    setState(() {
      _muting = true;
    });
    final result = await NimCore.instance.teamService
        .setTeamMemberChatBannedStatus(widget.teamId,
            _team?.teamType ?? NIMTeamType.typeNormal, widget.accountId, value);
    if (!mounted) {
      return;
    }
    setState(() {
      _muting = false;
    });
    if (result.isSuccess) {
      setState(() {
        _isMuted = value;
      });
    } else {
      ChatToast.toast(S.of(context).teamSettingFailed);
    }
  }

  Future<void> _toggleManager() async {
    if (_managerProcessing) {
      return;
    }
    if (!(await haveConnectivity())) {
      return;
    }
    final isManager = _targetRole == NIMTeamMemberRole.memberRoleManager;
    setState(() {
      _managerProcessing = true;
    });
    NIMResult<void> result;
    if (isManager) {
      result = await TeamRepo.removeTeamManager(
        widget.teamId,
        NIMTeamType.typeNormal,
        [widget.accountId],
      );
    } else {
      result = await TeamRepo.addTeamManager(
        widget.teamId,
        NIMTeamType.typeNormal,
        [widget.accountId],
      );
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _managerProcessing = false;
    });
    if (result.isSuccess) {
      await NIMChatCache.instance.fetchTeamMember(widget.teamId);
    } else {
      ChatToast.toast(S.of(context).teamSettingFailed);
    }
  }

  Future<void> _removeMember() async {
    if (_removing) {
      return;
    }

    bool deleteMessages = false;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(S.of(dialogContext).teamRemoveConfirm),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.of(dialogContext).teamMemberRemoveContent),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () {
                      setState(() {
                        deleteMessages = !deleteMessages;
                      });
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: deleteMessages,
                          onChanged: (value) {
                            setState(() {
                              deleteMessages = value ?? false;
                            });
                          },
                        ),
                        Flexible(
                          child: Text(
                            S.of(dialogContext).teamRemoveRecent50Messages,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(S.of(dialogContext).teamCancel),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(S.of(dialogContext).teamMemberRemove),
                ),
              ],
            );
          },
        );
      },
    );
    if (confirmed != true) {
      return;
    }
    if (!(await haveConnectivity())) {
      return;
    }
    setState(() {
      _removing = true;
    });
    final removeResult =
        await TeamMemberMessageHelper.removeTeamMembersAndDeleteMessages(
      teamId: widget.teamId,
      teamType: NIMTeamType.typeNormal,
      memberAccountIds: [widget.accountId],
      deleteMessages: deleteMessages,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _removing = false;
    });
    if (removeResult.isSuccess) {
      Navigator.of(context).pop(true);
    } else {
      ChatToast.toast(S.of(context).teamMemberRemoveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool showModerationRow = _canMuteMember || _canRemoveMember;
    return TransparentScaffold(
      title: S.of(context).teamMemberProfileTitle,
      actions: _isFriend
          ? [
              TextButton(
                onPressed: _openAliasEditor,
                child: Text(
                  S.of(context).teamManageEditButton,
                  style: const TextStyle(
                    fontSize: 16,
                    color: CommonColors.color_337eff,
                  ),
                ),
              ),
            ]
          : null,
      backgroundColor: const Color(0xFFF5F8FC),
      elevation: 0,
      body: _loading && _member == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 0, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildProfileSection(),
                    if (showModerationRow) ...[
                      const SizedBox(height: 16),
                      _buildModerationRow(),
                    ],
                    // const SizedBox(height: 16),
                    // _buildBasicInfoSection(),
                    const SizedBox(height: 16),
                    _buildGroupInfoSection(),
                    if (_showFriendControls) ...[
                      _buildFriendSwitchSection(),
                      _buildFriendDangerSection(),
                    ],
                    if (_shouldShowAddFriendButton) ...[
                      const SizedBox(height: 24),
                      _buildAddFriendButton(),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildProfileSection() {
    final showId =
        getIt<IMLoginService>().userInfo?.gender != CustomUserType.normal;
    final alias = _alias;
    final hasAlias = alias != null;
    final primaryName = alias ?? _nickname;
    final primaryLabel = hasAlias
        ? S.of(context).teamMemberProfileRemarkLabel(primaryName)
        : S.of(context).teamMemberProfileNicknameLabel(_nickname);
    final secondaryLabel = hasAlias
        ? S.of(context).teamMemberProfileNicknameLabel(_nickname)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CustomAvatar(
                width: 80,
                height: 80,
                avatar: _avatarUrl,
                name: primaryName,
                fontSize: 32,
                bgCode: CustomAvatarColor.avatarColor(
                  content: widget.accountId,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: CopyMenuHelper.wrapWithCopyMenu(
                  name: primaryName,
                  id: widget.accountId,
                  canCopyId: showId,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        primaryLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF666666),
                        ),
                      ),
                      if (hasAlias) ...[
                        const SizedBox(height: 4),
                        Text(
                          secondaryLabel ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xFF666666),
                          ),
                        ),
                      ],
                      if (showId) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${S.of(context).teamMemberProfileAccount}: ${widget.accountId}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF909399),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_showSendMessageButton) ...[
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _sendMessage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: '#337EFF'.toColor(),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: Text(S.of(context).teamMemberProfileSendMessage),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildModerationRow() {
    if (!_canMuteMember && !_canRemoveMember) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          if (_canMuteMember)
            Expanded(
              child: SizedBox(
                height: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E6EB)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Text(
                          S.of(context).teamMemberProfileMuteMember,
                          style: const TextStyle(
                            fontSize: 15,
                            color: Color(0xFF1D2129),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        if (!_muteStatusLoaded)
                          const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          IgnorePointer(
                            ignoring: _muting,
                            child: Opacity(
                              opacity: _muting ? 0.6 : 1,
                              child: CupertinoSwitch(
                                value: _isMuted,
                                activeColor: '#337EFF'.toColor(),
                                onChanged: (value) => _toggleMute(value),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (_canMuteMember && _canRemoveMember) const SizedBox(width: 12),
          if (_canRemoveMember)
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _removing ? null : _removeMember,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE6605C),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: _removing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(S.of(context).teamMemberProfileRemoveFromTeam),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBasicInfoSection() {
    final nickname = _userInfo?.name?.trim();
    // ignore: unused_local_variable
    final signature = _userInfo?.sign?.trim();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabeledText(
            S.of(context).teamMemberProfileNickname,
            nickname?.isNotEmpty == true ? nickname! : _displayName,
          ),
          // const SizedBox(height: 20),
          // _buildLabeledText(
          //   "个性签名",
          //   signature?.isNotEmpty == true
          //       ? signature!
          //       : S.of(context).teamMemberProfileNicknameUnset,
          // ),
        ],
      ),
    );
  }

  Widget _buildLabeledText(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF8F9399),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF1D2129),
          ),
        ),
      ],
    );
  }

  bool get _showSendMessageButton =>
      !_isSelf && _friendshipChecked && _isFriend;

  bool get _shouldShowAddFriendButton =>
      !_isSelf && _friendshipChecked && (!_isFriend || _friendRequestSent);

  bool get _showFriendControls => !_isSelf && _friendshipChecked && _isFriend;

  Widget _buildAddFriendButton() {
    final isInternal =
        getIt<IMLoginService>().userInfo?.gender == CustomUserType.admin;
    if (isInternal && !_friendRequestSent && !_isFriend) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: _addFriendProcessing
                          ? null
                          : () => _addFriend(
                              mode: NIMFriendAddMode.nimFriendModeTypeApply),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CommonColors.color_337eff,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _addFriendProcessing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              S.of(context).teamMemberProfileRequestAddFriend),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: _addFriendProcessing
                          ? null
                          : () => _addFriend(
                              mode: NIMFriendAddMode.nimFriendModeTypeAdd),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CommonColors.color_337eff,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _addFriendProcessing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              S.of(context).teamMemberProfileDirectAddFriend),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final buttonText = _friendRequestSent
        ? S.of(context).teamMemberProfileRequestSent
        : S.of(context).teamMemberProfileAddFriend;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton(
          onPressed: (_friendRequestSent || _isFriend || _addFriendProcessing)
              ? null
              : _addFriend,
          style: ElevatedButton.styleFrom(
            backgroundColor: CommonColors.color_337eff,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _addFriendProcessing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(buttonText),
        ),
      ),
    );
  }

  Widget _buildGroupInfoSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
      ),
      child: Column(
        children: [
          _buildInfoRow(
            S.of(context).teamMemberProfileTeamNick,
            _teamNickLabel,
            onTap: _canEditTeamNick ? _openTeamNickEditor : null,
            allowWrap: true,
          ),
          _buildInfoRow(
            S.of(context).teamRoleLabel,
            _roleLabel,
          ),
          _buildInfoRow(
            S.of(context).teamMemberProfileJoinTime,
            _joinTimeLabel,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    String title,
    String value, {
    VoidCallback? onTap,
    bool allowWrap = false,
  }) {
    final child = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF1D2129),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF8F9399),
                ),
                textAlign: TextAlign.right,
                maxLines: allowWrap ? null : 1,
                overflow:
                    allowWrap ? TextOverflow.visible : TextOverflow.ellipsis,
                softWrap: allowWrap,
              ),
            ),
          ),
          if (onTap != null)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(
                Icons.keyboard_arrow_right_outlined,
                color: Color(0xFF8F9399),
              ),
            ),
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: child,
      );
    }
    return child;
  }

  Widget _buildFriendSwitchSection() {
    final bool stickEnabled = _friendSettingsLoaded &&
        !_stickTopProcessing &&
        _conversationId != null;
    final bool blockEnabled = !_blacklistProcessing;
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          _buildFriendSwitchRow(
            S.of(context).teamMemberProfileStickTop,
            _stickTop,
            stickEnabled,
            (value) => _toggleStickTop(value),
          ),
          _buildFriendSwitchRow(
            S.of(context).teamMemberProfileBlockUser,
            _isBlackList,
            blockEnabled,
            (value) => _toggleBlackList(value),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendDangerSection() {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          _buildFriendDangerRow(
            S.of(context).teamMemberProfileClearHistory,
            _clearHistoryProcessing,
            _confirmClearChatHistory,
          ),
          _buildFriendDangerRow(
            S.of(context).teamMemberProfileDeleteFriend,
            _deleteFriendProcessing,
            _deleteFriend,
          ),
        ],
      ),
    );
  }

  Widget _buildFriendSwitchRow(
    String label,
    bool value,
    bool enabled,
    ValueChanged<bool> onChanged,
  ) {
    return IgnorePointer(
      ignoring: !enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF1D2129),
                ),
              ),
              const Spacer(),
              CupertinoSwitch(
                value: value,
                activeColor: '#337EFF'.toColor(),
                onChanged: enabled ? onChanged : (_) {},
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFriendDangerRow(
    String title,
    bool processing,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: processing ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFFE6605C),
              ),
            ),
            const Spacer(),
            if (processing)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
      ),
    );
  }

  // ignore: unused_element
  Widget _friendDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      color: Color(0xFFE5E6EB),
      indent: 16,
      endIndent: 16,
    );
  }

  Future<void> _toggleStickTop(bool value) async {
    if (_stickTopProcessing) {
      return;
    }
    if (_conversationId == null) {
      ChatToast.toast(S.of(context).teamMemberProfileNoConversation);
      return;
    }
    final previous = _stickTop;
    setState(() {
      _stickTopProcessing = true;
      _stickTop = value;
    });
    if (!await haveConnectivity()) {
      setState(() {
        _stickTopProcessing = false;
        _stickTop = previous;
      });
      return;
    }
    final result = value
        ? await PinManager.instance.pin(_conversationId!)
        : await PinManager.instance.unpin(_conversationId!);
    if (!mounted) {
      return;
    }
    if (!result.isSuccess) {
      ChatToast.toast(ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      ));
    }
    await Global.conversationViewModel?.refreshConversationById(
      _conversationId!,
      notify: true,
      sort: true,
    );
    final latest = await ConversationRepo.getConversation(_conversationId!);
    if (!mounted) {
      return;
    }
    setState(() {
      _stickTop =
          latest.data?.stickTop ?? (result.isSuccess ? value : previous);
    });
    setState(() {
      _stickTopProcessing = false;
    });
  }

  Future<void> _toggleBlackList(bool value) async {
    if (_blacklistProcessing) {
      return;
    }
    final previous = _isBlackList;
    setState(() {
      _blacklistProcessing = true;
      _isBlackList = value;
    });
    if (!await haveConnectivity()) {
      setState(() {
        _blacklistProcessing = false;
        _isBlackList = previous;
      });
      return;
    }
    final result = value
        ? await ContactRepo.addBlocklist(widget.accountId)
        : await ContactRepo.removeBlocklist(widget.accountId);
    if (!mounted) {
      return;
    }
    if (!result.isSuccess) {
      setState(() {
        _isBlackList = previous;
      });
      ChatToast.toast(ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      ));
    }
    setState(() {
      _blacklistProcessing = false;
    });
  }

  void _confirmClearChatHistory() {
    showCommonDialog(
      context: context,
      title: S.of(context).teamMemberProfileClearHistory,
      content: S.of(context).teamMemberProfileClearHistoryConfirm,
      positiveContent: S.of(context).teamConfirm,
      navigateContent: S.of(context).teamCancel,
    ).then((confirmed) {
      if (confirmed == true) {
        _clearChatHistory();
      }
    });
  }

  Future<void> _clearChatHistory() async {
    if (_clearHistoryProcessing) {
      return;
    }
    final conversationId = _conversationId ??
        ChatKitUtils.conversationId(widget.accountId, NIMConversationType.p2p);
    if (conversationId == null) {
      ChatToast.toast(S.of(context).teamMemberProfileNoConversation);
      return;
    }
    setState(() {
      _clearHistoryProcessing = true;
    });
    final option = NIMClearHistoryMessageOption(
        conversationId: conversationId,
        clearMode: NIMClearHistoryMode.V2NIM_CLEAR_HISTORY_MODE_LOCAL);
    final result = await NimCore.instance.messageService
        .clearHistoryMessage(option: option);
    if (!mounted) {
      return;
    }
    setState(() {
      _clearHistoryProcessing = false;
    });
    ChatToast.toast(
      result.isSuccess
          ? S.of(context).teamMemberProfileClearHistorySuccess
          : S.of(context).teamMemberProfileClearHistoryFailed,
    );
  }

  Future<void> _deleteFriend() async {
    if (_deleteFriendProcessing) {
      return;
    }
    final confirm = await showCommonDialog(
      context: context,
      title: S.of(context).teamMemberProfileDeleteFriend,
      content: S.of(context).teamMemberProfileDeleteFriendConfirm(_displayName),
      positiveContent: S.of(context).teamMemberProfileDeleteFriend,
      navigateContent: S.of(context).teamCancel,
    );
    if (confirm != true) {
      return;
    }
    if (!await haveConnectivity()) {
      return;
    }
    setState(() {
      _deleteFriendProcessing = true;
    });
    final result = await ContactRepo.deleteFriend(widget.accountId);
    if (!mounted) {
      return;
    }
    setState(() {
      _deleteFriendProcessing = false;
    });
    if (result.isSuccess) {
      ChatToast.toast(S.of(context).teamMemberProfileDeleteFriendSuccess);
      await _checkFriendStatus();
    } else {
      ChatToast.toast(ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      ));
    }
  }

  // ignore: unused_element
  Widget _buildManagerCard() {
    final isManager = _targetRole == NIMTeamMemberRole.memberRoleManager;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        title: Text(
          isManager
              ? S.of(context).teamMemberProfileManagerUnset
              : S.of(context).teamMemberProfileManagerSet,
          style: const TextStyle(
            fontSize: 15,
            color: Color(0xFF1D2129),
          ),
        ),
        trailing: _managerProcessing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.keyboard_arrow_right_outlined,
                color: Color(0xFFB0B3BA)),
        onTap: _managerProcessing ? null : _toggleManager,
      ),
    );
  }
}
