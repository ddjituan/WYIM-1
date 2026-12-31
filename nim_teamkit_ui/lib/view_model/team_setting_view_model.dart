// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/services/team/team_provider.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/repo/conversation_repo.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_conversationkit_ui/service/pin_manager.dart';
import 'package:nim_teamkit_ui/helper/team_member_message_helper.dart';
import 'package:nim_teamkit_ui/utils/team_extension_utils.dart';

class TeamSettingViewModel extends ChangeNotifier {
  //当前用户在群里的身份
  TeamWithMember? teamWithMember;
  List<UserInfoWithTeam>? userInfoData;

  List<UserInfoWithTeam>? managersList;

  List<UserInfoWithTeam>? filterList;

  List<UserInfoWithTeam> selectedList = List.empty(growable: true);

  //群通知
  bool messageTip = true;
  bool muteAdmin = false;
  //置顶
  bool isStick = false;
  bool _stickProcessing = false;
  //禁言
  bool muteAllMember = false;
  //邀请
  NIMTeamInviteMode? inviteMode;
  //更改
  NIMTeamUpdateInfoMode? updateInfoMode;
  bool agreeMode = false;
  String? myTeamNickName;
  //搜索关键字
  String? _searchKey;

  bool forbidMemberAddFriend = false;

  /// 是否已经拉取了全量成员（用于搜索）
  bool _allMembersFetched = false;

  /// 正在拉取全量成员
  bool _fetchingAllMembers = false;

  /// 全量成员列表（搜索用）
  List<UserInfoWithTeam>? _allMembersForSearch;

  /// 是否正在加载全量成员（供 UI 展示 loading 状态）
  bool get isLoadingAllMembers => _fetchingAllMembers;

  bool get memberInfoRestricted {
    final role = teamWithMember?.teamMember?.memberRole;
    final isNormal = role == null || role == NIMTeamMemberRole.memberRoleNormal;
    return forbidMemberAddFriend && isNormal;
  }

  List<StreamSubscription> _teamSub = List.empty(growable: true);

  Future<bool> getTeamMuteAdmin(String teamId) async {
    var result = await NimCore.instance.settingsService.getTeamMessageMuteMode(
      teamId,
      NIMTeamType.typeNormal,
    );
    return result.data == NIMTeamMessageMuteMode.teamMessageMuteModeManagerOff;
  }

  Future<bool> getTeamNotify(String teamId) async {
    var result = await NimCore.instance.settingsService.getTeamMessageMuteMode(
      teamId,
      NIMTeamType.typeNormal,
    );
    return result.data == NIMTeamMessageMuteMode.teamMessageMuteModeOff;
  }

  void requestTeamData(String teamId) async {
    final teamInfo = await TeamRepo.getTeamInfo(teamId, NIMTeamType.typeNormal);
    if (teamInfo != null) {
      try {
        final teamMember = await NIMChatCache.instance.getMyTeamMember(teamId);
        teamWithMember = TeamWithMember(teamInfo, teamMember?.teamInfo);
      } catch (e) {
        Alog.e(
            tag: 'TeamSettingViewModel',
            moduleName: 'requestTeamData',
            content: 'get team member error $e');
      }
    }

    try {
      isStick = await TeamRepo.isStickTop(teamId, NIMTeamType.typeNormal);

      messageTip = await getTeamNotify(teamId);
      muteAdmin = await getTeamMuteAdmin(teamId);

      muteAllMember = (teamWithMember?.team.chatBannedMode ==
              NIMTeamChatBannedMode.chatBannedModeBannedNormal) ||
          (teamWithMember?.team.chatBannedMode ==
              NIMTeamChatBannedMode.chatBannedModeBannedAll);
      inviteMode = teamWithMember?.team.inviteMode;
      updateInfoMode = teamWithMember?.team.updateInfoMode;
      agreeMode =
          teamWithMember?.team.agreeMode == NIMTeamAgreeMode.agreeModeNoAuth;
      myTeamNickName = teamWithMember?.teamMember?.teamNick;
      _updateForbidAddFriend(teamWithMember?.team.serverExtension);
      notifyListeners();
    } catch (e) {
      LogUtils.instance.e('team_setting_view_model', e.toString());
    }
  }

  Future<void> requestTeamMembers(String teamId) async {
    // Enter page: always fetch all members by pagination first, then render.
    _searchKey = null;
    _allMembersFetched = false;
    _allMembersForSearch = null;
    userInfoData = const [];
    filterList = const [];
    notifyListeners();
    await _fetchAllMembersForSearch(teamId, forceRefresh: true);
  }

  /// 分页拉取全量群成员，供搜索使用
  Future<void> _fetchAllMembersForSearch(String teamId,
      {bool forceRefresh = false}) async {
    if (_fetchingAllMembers) return;
    if (_allMembersFetched && !forceRefresh) return;
    if (forceRefresh) {
      _allMembersFetched = false;
      _allMembersForSearch = null;
    }
    _fetchingAllMembers = true;
    notifyListeners();
    try {
      final allMembers = <UserInfoWithTeam>[];
      String? nextToken;
      bool finished = false;
      do {
        final option = NIMTeamMemberQueryOption(
          limit: 200,
          roleQueryType: NIMTeamMemberRoleQueryType.memberRoleQueryTypeAll,
          nextToken: nextToken,
        );
        final result = await getIt<TeamProvider>()
            .queryMemberList(teamId, NIMTeamType.typeNormal, option: option);
        if (result.isSuccess && result.data != null) {
          allMembers.addAll(result.data!.memberList);
          nextToken = result.data!.nextToken;
          finished = result.data!.finished;
        } else {
          break;
        }
      } while (!finished && (nextToken?.isNotEmpty ?? false));
      _allMembersForSearch = allMembers;
      _allMembersFetched = true;
      userInfoData = _allMembersForSearch;
      if (_searchKey == null || _searchKey!.isEmpty) {
        filterList = userInfoData;
      } else {
        _applyFilter(_searchKey!, notify: false);
      }
    } finally {
      _fetchingAllMembers = false;
      notifyListeners();
    }
  }

  void requestTeamManagers(String teamId) async {
    var option = NIMTeamMemberQueryOption(
      limit: 100,
      roleQueryType: NIMTeamMemberRoleQueryType.memberRoleQueryTypeManager,
    );

    //获取群成员
    var memberResult = await getIt<TeamProvider>()
        .queryMemberList(teamId, NIMTeamType.typeNormal, option: option);
    if (memberResult.isSuccess && memberResult.data != null) {
      managersList = memberResult.data!.memberList;
      notifyListeners();
    }
  }

  void addTeamSubscribe() {
    _teamSub.add(TeamRepo.registerTeamUpdateObserver().listen((team) {
      if (team.teamId == teamWithMember?.team.teamId) {
        teamWithMember?.team = team;
        _updateForbidAddFriend(team.serverExtension);
        notifyListeners();
      }
    }));

    _teamSub.addAll([
      NIMChatCache.instance.teamMembersNotifier.listen((event) {
        if (_fetchingAllMembers) {
          return;
        }
        userInfoData = event;
        _allMembersForSearch = event;
        _allMembersFetched = true;
        //更新完毕后重新排序,可能有新成员加入
        filterByText(_searchKey);
        //移除选择列表中不存在的成员
        if (selectedList.isNotEmpty) {
          var allMembers =
              userInfoData?.map((e) => e.teamInfo.accountId).toList();
          selectedList.removeWhere(
              (element) => !allMembers!.contains(element.teamInfo.accountId));
        }
        notifyListeners();
      }),
    ]);
  }

  void addSelected(UserInfoWithTeam userInfoWithTeam) {
    selectedList.add(userInfoWithTeam);
    notifyListeners();
  }

  void removeSelected(UserInfoWithTeam userInfoWithTeam) {
    selectedList.remove(userInfoWithTeam);
    notifyListeners();
  }

  bool isSelected(UserInfoWithTeam userInfoWithTeam) {
    return selectedList.contains(userInfoWithTeam);
  }

  void addTeamManager(String tid, List<String> accounts) {
    TeamRepo.addTeamManager(tid, NIMTeamType.typeNormal, accounts)
        .then((value) {});
  }

  Future<NIMResult<void>> removeTeamManager(String tid, String accId) {
    return TeamRepo.removeTeamManager(tid, NIMTeamType.typeNormal, [accId]);
  }

  Future<NIMResult<void>> removeTeamMember(
    String tid,
    String accId, {
    bool deleteMessages = false,
  }) {
    return TeamMemberMessageHelper.removeTeamMembersAndDeleteMessages(
      teamId: tid,
      teamType: NIMTeamType.typeNormal,
      memberAccountIds: [accId],
      deleteMessages: deleteMessages,
    );
  }

  void _updateForbidAddFriend(String? extension) {
    forbidMemberAddFriend =
        readTeamExtensionFlag(extension, kTeamExtensionForbidAddFriend);
  }

  void filterByText(String? filterStr, {String? teamId}) {
    _searchKey = filterStr;
    if (filterStr == null || filterStr.isEmpty) {
      //过滤关键字为空时显示所有成员
      filterList = _allMembersForSearch ?? userInfoData;
      notifyListeners();
      return;
    }
    // Search is local-only; filter from in-memory member list.
    _applyFilter(filterStr);
  }

  void _applyFilter(String filterStr, {bool notify = true}) {
    final sourceList =
        (_allMembersFetched ? _allMembersForSearch : userInfoData) ?? [];
    var filterResult = sourceList.where((member) {
      if (member.getName().contains(filterStr)) {
        member.searchPoint = member.getName().length;
        return true;
      } else if (member.userInfo?.accountId?.contains(filterStr) == true) {
        if (Platform.isWindows || Platform.isMacOS) {
          member.searchPoint = member.userInfo!.accountId?.length ?? 0;
          return true;
        }
      }
      return false;
    }).toList();
    filterResult.sort((a, b) {
      if (a.teamInfo.memberRole == NIMTeamMemberRole.memberRoleOwner) {
        return -1;
      } else if (b.teamInfo.memberRole == NIMTeamMemberRole.memberRoleOwner) {
        return 1;
      } else if (a.teamInfo.memberRole == NIMTeamMemberRole.memberRoleManager &&
          b.teamInfo.memberRole != NIMTeamMemberRole.memberRoleManager) {
        return -1;
      } else if (a.teamInfo.memberRole != NIMTeamMemberRole.memberRoleManager &&
          b.teamInfo.memberRole == NIMTeamMemberRole.memberRoleManager) {
        return 1;
      } else if (a.teamInfo.joinTime == 0) {
        return 1;
      } else if (b.teamInfo.joinTime == 0) {
        return -1;
      }
      return a.teamInfo.joinTime - b.teamInfo.joinTime;
    });
    filterList = filterResult;
    if (notify) {
      notifyListeners();
    }
  }

  Future<void> muteTeam(String teamId, bool mute) async {
    if (!(await haveConnectivity())) {
      return;
    }

    updateTeamNotify(teamId, mute).then((value) {
      if (!value) {
        messageTip = mute;
        muteAdmin = !mute;
        notifyListeners();
      }
    });
    messageTip = !mute;
    muteAdmin = mute;
    notifyListeners();
  }

  Future<bool> updateTeamNotify(String teamId, bool mute) async {
    var result = await NimCore.instance.settingsService.setTeamMessageMuteMode(
        teamId,
        NIMTeamType.typeNormal,
        mute
            ? NIMTeamMessageMuteMode.teamMessageMuteModeManagerOff
            : NIMTeamMessageMuteMode.teamMessageMuteModeOff);
    return result.isSuccess;
  }

  Future<void> updateTeamNotifyMuteAdmin(String teamId, bool mute) async {
    if (!(await haveConnectivity())) {
      return;
    }
    var mode = mute
        ? NIMTeamMessageMuteMode.teamMessageMuteModeManagerOff
        : NIMTeamMessageMuteMode.teamMessageMuteModeOn;
    NimCore.instance.settingsService
        .setTeamMessageMuteMode(
      teamId,
      NIMTeamType.typeNormal,
      mode,
    )
        .then((value) {
      if (!value.isSuccess) {
        muteAdmin = !mute;
        notifyListeners();
      }
    });
    muteAdmin = mute;
    notifyListeners();
  }

  Future<void> configStick(String teamId, bool stick) async {
    if (_stickProcessing) {
      return;
    }
    if (!(await haveConnectivity())) {
      return;
    }

    final conversationId =
        ChatKitUtils.conversationId(teamId, NIMConversationType.team);
    if (conversationId == null || conversationId.isEmpty) {
      return;
    }
    _stickProcessing = true;
    Future<bool> task;
    final viewModel = Global.conversationViewModel;
    if (viewModel != null) {
      task = viewModel.setConversationPinned(conversationId, stick);
    } else {
      task = PinManager.instance.setPinned(conversationId, stick).then(
            (result) => result.isSuccess,
          );
    }
    task.then((success) async {
      if (!success) {
        final latest = await ConversationRepo.getConversation(conversationId);
        isStick = latest.data?.stickTop ?? !stick;
        notifyListeners();
      }
    }).whenComplete(() {
      _stickProcessing = false;
    });
    isStick = stick;
    notifyListeners();
  }

  Future<void> muteTeamAllMember(String teamId, bool mute) async {
    if (!(await haveConnectivity())) {
      return;
    }

    TeamRepo.muteAllMembers(teamId, mute).then((value) {
      if (value) {
        muteAllMember = mute;
        notifyListeners();
      }
    });
  }

  void updateInvitePrivilege(String teamId, NIMTeamInviteMode modeEnum) {
    TeamRepo.updateInviteMode(teamId, NIMTeamType.typeNormal, modeEnum)
        .then((value) {
      if (value) {
        inviteMode = modeEnum;
        notifyListeners();
      }
    });
  }

  void updateInfoPrivilege(String teamId, NIMTeamUpdateInfoMode modeEnum) {
    TeamRepo.updateTeamInfoPrivilege(teamId, NIMTeamType.typeNormal, modeEnum)
        .then((value) {
      if (value) {
        updateInfoMode = modeEnum;
        notifyListeners();
      }
    });
  }

  void updateBeInviteMode(String teamId, bool needAgree) {
    TeamRepo.updateBeInviteMode(teamId, NIMTeamType.typeNormal, needAgree)
        .then((value) {
      if (value) {
        agreeMode = needAgree;
        notifyListeners();
      }
    });
  }

  Future<bool> quitTeam(String teamId) async {
    if (await haveConnectivity()) {
      return TeamRepo.quitTeam(
        teamId,
        NIMTeamType.typeNormal,
      );
    } else {
      return Future(() => false);
    }
  }

  Future<bool> dismissTeam(String teamId) async {
    if (await haveConnectivity()) {
      return TeamRepo.dismissTeam(
        teamId,
        NIMTeamType.typeNormal,
      );
    } else {
      return Future(() => false);
    }
  }

  Future<bool> updateNickname(String teamId, String nickname) {
    return TeamRepo.updateMemberNick(teamId, NIMTeamType.typeNormal,
            getIt<IMLoginService>().userInfo!.accountId!, nickname)
        .then((value) {
      if (value) {
        myTeamNickName = nickname;
        notifyListeners();
      }
      return value;
    });
  }

  Future<NIMResult<List<String>>> addMembers(
      String teamId, List<String> members) {
    return TeamRepo.inviteUser(teamId, NIMTeamType.typeNormal, members, '');
  }

  @override
  void dispose() {
    super.dispose();
    for (var sub in _teamSub) {
      sub.cancel();
    }
  }
}
