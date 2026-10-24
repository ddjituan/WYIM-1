import 'dart:async';
import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:netease_common_ui/ui/dialog.dart';
import 'package:common/avatar.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/widgets/update_text_info_page.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/router/imkit_router_constants.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/services/team/team_provider.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:laicai_chat/l10n/S.dart' as AppStrings;
import 'package:nim_teamkit_ui/l10n/S.dart';
import 'package:nim_teamkit_ui/utils/team_extension_utils.dart';
import 'package:nim_teamkit_ui/view/pages/team_kit_manage_v2_page.dart';
import 'package:nim_teamkit_ui/view/pages/team_kit_member_list_page.dart';
import 'package:nim_teamkit_ui/view/pages/team_kit_member_profile_page.dart';
import 'package:nim_teamkit_ui/view/pages/team_kit_team_info_page.dart';
import 'package:nim_teamkit_ui/view_model/team_setting_view_model.dart';
import 'package:provider/provider.dart';
import 'package:nim_teamkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:common/utils/copy_menu_helper.dart';
import 'team_announcement_page.dart';
import 'team_local_history_page.dart';

class TeamSettingCustomPage extends StatefulWidget {
  const TeamSettingCustomPage({Key? key, required this.teamId})
      : super(key: key);

  final String teamId;

  @override
  State<TeamSettingCustomPage> createState() => _TeamSettingCustomPageState();
}

class _TeamSettingCustomPageState extends State<TeamSettingCustomPage> {
  TextStyle get _titleStyle =>
      const TextStyle(color: CommonColors.color_333333, fontSize: 16);

  bool _hasPrivilegeToModify(TeamWithMember teamWithMember) {
    final team = teamWithMember.team;
    final member = teamWithMember.teamMember;
    return team.updateInfoMode == NIMTeamUpdateInfoMode.updateInfoModeAll ||
        (team.updateInfoMode == NIMTeamUpdateInfoMode.updateInfoModeManager &&
            (member?.memberRole == NIMTeamMemberRole.memberRoleManager ||
                member?.memberRole == NIMTeamMemberRole.memberRoleOwner)) ||
        getIt<TeamProvider>().isGroupTeam(team);
  }

  bool _canEditTeamInfo(TeamWithMember teamWithMember) {
    final role = teamWithMember.teamMember?.memberRole;
    return role == NIMTeamMemberRole.memberRoleManager ||
        role == NIMTeamMemberRole.memberRoleOwner;
  }

  bool _canInviteMembers(NIMTeam team) {
    if (getIt<TeamProvider>().isGroupTeam(team)) {
      return true;
    }
    final myRole = NIMChatCache.instance.myTeamRole();
    return myRole == NIMTeamMemberRole.memberRoleManager ||
        myRole == NIMTeamMemberRole.memberRoleOwner;
  }

  Future<void> _addGroupMembers(
    BuildContext context,
    TeamWithMember teamWithMember,
    TeamSettingViewModel viewModel,
  ) async {
    final appStrings = AppStrings.S.of(context);
    final team = teamWithMember.team;
    await NIMChatCache.instance.fetchAllMember(team.teamId);
    final memberList = NIMChatCache.instance.teamMembers;
    final inviteCount = team.memberLimit - memberList.length;
    if (inviteCount <= 0) {
      ChatToast.toast(appStrings.teamSettingMemberLimitReached);
      return;
    }

    final filterAccIds = memberList
        .map((e) => e.teamInfo.accountId)
        .whereType<String>()
        .toList();
    final maxInvite = inviteCount > TeamProvider.createTeamInviteLimit
        ? TeamProvider.createTeamInviteLimit
        : inviteCount;

    var result;
    if (Platform.isWindows || Platform.isMacOS) {
      result = await NavigationHelper.pushNamed(
        context,
        '/contact/selectorPage',
        arguments: {
          'mostCount': maxInvite,
          'filterUser': filterAccIds,
          'returnContact': true,
          'includeAIUser': true,
          'showSelectAllButton': true,
        },
      );
    } else {
      result = await goToContactSelector(
        context,
        filter: filterAccIds,
        mostCount: maxInvite,
        returnContact: true,
        includeAIUser: true,
      );
    }

    if (!mounted) {
      return;
    }

    if (result is List<ContactInfo> && result.isNotEmpty) {
      if (!NIMChatCache.instance.hasPrivilegeToInvite()) {
        ChatToast.toast(S.of(context).teamNoOperatePermission);
        return;
      }
      final accounts =
          result.map((e) => e.user.accountId).whereType<String>().toList();
      if (accounts.isEmpty) {
        return;
      }
      bool inviteFailed = false;
      // 用 root navigator 展示 loading；关闭时不要依赖本页 mounted，
      // 否则邀请过程中页面被销毁会导致蒙层永远关不掉。
      final rootNavigator = Navigator.of(context, rootNavigator: true);
      unawaited(showDialog<void>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (_) => const PopScope(
          canPop: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ));
      try {
        for (var i = 0; i < accounts.length; i += 200) {
          final batch =
              accounts.skip(i).take(200).where((e) => e.isNotEmpty).toList();
          if (batch.isEmpty) {
            continue;
          }
          final inviteResult = await viewModel.addMembers(team.teamId, batch);
          if (inviteResult.isSuccess != true) {
            inviteFailed = true;
            break;
          }
        }
      } finally {
        if (rootNavigator.canPop()) {
          rootNavigator.pop();
        }
      }
      if (inviteFailed && mounted) {
        ChatToast.toast(S.of(context).teamSettingFailed);
      }
    }
  }

  Future<void> _handleTransferOwner(
    BuildContext context,
    TeamWithMember teamWithMember,
  ) async {
    final appStrings = AppStrings.S.of(context);
    if (teamWithMember.teamMember?.memberRole !=
        NIMTeamMemberRole.memberRoleOwner) {
      ChatToast.toast(appStrings.teamSettingTransferOwnerOnlyOwner);
      return;
    }

    final selectedAccounts = await NavigationHelper.pushPage<List<String>?>(
      context,
      (_) => TeamKitMemberListPage(
        tId: teamWithMember.team.teamId,
        isSelectModel: true,
        showOwnerAndManager: true,
        showAIMember: false,
        maxSelectCount: 1,
      ),
    );

    if (selectedAccounts == null || selectedAccounts.isEmpty) {
      return;
    }

    final targetAccount = selectedAccounts.first;
    final currentAccount = getIt<IMLoginService>().userInfo?.accountId;
    if (targetAccount.isEmpty) {
      ChatToast.toast(appStrings.teamSettingSelectMember);
      return;
    }
    if (targetAccount == currentAccount) {
      ChatToast.toast(appStrings.teamSettingTransferSelf);
      return;
    }

    UserInfoWithTeam? targetMember;
    final cachedMembers = NIMChatCache.instance.teamMembers;
    if (cachedMembers.isNotEmpty) {
      try {
        targetMember = cachedMembers.firstWhere(
          (element) => element.teamInfo.accountId == targetAccount,
        );
      } catch (_) {
        targetMember = null;
      }
    }
    final targetName = targetMember?.getName() ?? targetAccount;

    final confirm = await showCommonDialog(
      context: context,
      title: appStrings.teamSettingTransferTitle,
      content: appStrings.teamSettingTransferConfirm(targetName),
      positiveContent: S.of(context).teamConfirm,
      navigateContent: S.of(context).teamCancel,
    );
    if (confirm != true) {
      return;
    }

    if (!await haveConnectivity()) {
      return;
    }

    final result = await NimCore.instance.teamService.transferTeamOwner(
      teamWithMember.team.teamId,
      teamWithMember.team.teamType,
      targetAccount,
      false,
    );

    if (!mounted) {
      return;
    }

    if (result.isSuccess) {
      ChatToast.toast(appStrings.teamSettingTransferSuccess);
      final viewModel = context.read<TeamSettingViewModel>();
      viewModel.requestTeamData(teamWithMember.team.teamId);
      viewModel.requestTeamMembers(teamWithMember.team.teamId);
    } else {
      ChatToast.toast(appStrings.teamSettingTransferFailed);
    }
  }

  Future<void> _openAnnouncementEditor(
    BuildContext context,
    TeamWithMember teamWithMember,
  ) async {
    final team = teamWithMember.team;
    final canEdit = _hasPrivilegeToModify(teamWithMember);
    await NavigationHelper.pushPage(
      context,
      (_) => TeamAnnouncementPage(
        teamWithMember: teamWithMember,
        canEdit: canEdit,
        onAnnouncementChanged: () {
          if (!mounted) {
            return;
          }
          context.read<TeamSettingViewModel>().requestTeamData(team.teamId);
        },
      ),
    );
  }

  Future<void> _editNickname(
    BuildContext context,
    TeamWithMember teamWithMember,
  ) async {
    final teamId = teamWithMember.team.teamId;
    final viewModel = context.read<TeamSettingViewModel>();
    Future<bool> _updateNick(String nickname) async {
      if (!(await haveConnectivity())) {
        return false;
      }
      final result = await viewModel.updateNickname(teamId, nickname.trim());
      if (!result) {
        ChatToast.toast(S.of(context).teamSettingFailed);
      }
      return result;
    }

    NavigationHelper.pushPage(
      context,
      (context) => UpdateTextInfoPage(
        title: S.of(context).teamMyNicknameTitle,
        content: viewModel.myTeamNickName,
        maxLength: 64,
        privilege: true,
        onSave: _updateNick,
        leading: Text(
          S.of(context).teamCancel,
          style: const TextStyle(
            fontSize: 16,
            color: CommonColors.color_666666,
          ),
        ),
        sureStr: S.of(context).teamSave,
      ),
    );
  }

  List<Widget> _buildActionTiles(
    BuildContext context,
    TeamWithMember teamWithMember,
  ) {
    final appStrings = AppStrings.S.of(context);
    final viewModel = context.watch<TeamSettingViewModel>();
    final team = teamWithMember.team;
    final teamId = team.teamId;
    final isGroupTeam = getIt<TeamProvider>().isGroupTeam(team);
    final canManage = !isGroupTeam &&
        (NIMChatCache.instance.myTeamRole() ==
                NIMTeamMemberRole.memberRoleOwner ||
            NIMChatCache.instance.myTeamRole() ==
                NIMTeamMemberRole.memberRoleManager);

    final tiles = <Widget>[
      _buildSwitchRow(
        title: appStrings.teamSettingMuteNotifications,
        value: !viewModel.messageTip,
        onChanged: (value) {
          context.read<TeamSettingViewModel>().muteTeam(teamId, value);
        },
      ),
      if (!viewModel.messageTip)
        _buildSwitchRow(
          title: appStrings.teamMuteAdmin,
          value: viewModel.muteAdmin,
          subtitle: appStrings.teamMuteAdminSubTitle,
          onChanged: (value) {
            context.read<TeamSettingViewModel>().updateTeamNotifyMuteAdmin(
                  teamId,
                  value,
                );
          },
        ),
      const Divider(height: 1, color: Color(0xFFE5E6EB)),
      _buildSwitchRow(
        title: appStrings.teamSettingPinChat,
        value: viewModel.isStick,
        onChanged: (value) {
          context.read<TeamSettingViewModel>().configStick(teamId, value);
        },
      ),
      SizedBox(height: 8),
      if (canManage) ...[
        const Divider(height: 1, color: Color(0xFFE5E6EB)),
        _buildArrowRow(
          context,
          title: S.of(context).teamManage,
          onTap: () {
            NavigationHelper.pushPage(
              context,
              (_) => TeamKitManageV2Page(team: team),
            );
          },
        ),
      ],
      const Divider(height: 1, color: Color(0xFFE5E6EB)),
      _buildArrowRow(
        context,
        title: appStrings.teamAnnouncementTitle,
        subtitle:
            team.announcement?.isNotEmpty == true ? team.announcement : '\r\n',
        onTap: () {
          _openAnnouncementEditor(context, teamWithMember);
        },
      ),
      SizedBox(height: 8),
      if (getIt<IMLoginService>().userInfo?.gender == CustomUserType.admin)
        _buildArrowRow(
          context,
          title: appStrings.teamMessageHistory,
          onTap: () {
            if (Platform.isWindows || Platform.isMacOS) {
              NavigationHelper.pushPage(
                context,
                (_) => TeamMessageHistoryPage(teamId: widget.teamId),
              );
              return;
            }
            NavigationHelper.pushPage(
              context,
              (_) => TeamMessageHistoryPage(teamId: widget.teamId),
            );
          },
        ),
      if ((Platform.isWindows || Platform.isMacOS) || kDebugMode)
        _buildArrowRow(
          context,
          title: appStrings.teamSettingSearchHistory,
          onTap: () {
            NavigationHelper.pushNamed(
              context,
              RouterConstants.PATH_CHAT_SEARCH_PAGE,
              arguments: {
                'teamId': widget.teamId,
                'searchInCloud': false,
              },
            );
          },
        ),
      if (getIt<IMLoginService>().userInfo?.gender == CustomUserType.admin &&
          ((Platform.isWindows || Platform.isMacOS) || kDebugMode))
        _buildArrowRow(
          context,
          title: appStrings.teamSettingSearchCloudHistory,
          onTap: () {
            NavigationHelper.pushNamed(
              context,
              RouterConstants.PATH_CHAT_SEARCH_PAGE,
              arguments: {'teamId': widget.teamId, 'searchInCloud': true},
            );
            return;
          },
        ),
      SizedBox(height: 8),
      _buildArrowRow(
        context,
        title: appStrings.teamSettingMyNickname,
        subtitle: viewModel.myTeamNickName ?? '',
        onTap: () {
          _editNickname(context, teamWithMember);
        },
      ),
    ];
    return tiles;
  }

  Widget _buildSwitchRow({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    String? subtitle,
  }) {
    return Container(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            if (subtitle == null)
              Expanded(child: Text(title, style: _titleStyle))
            else
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: _titleStyle),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: CommonColors.color_999999,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            CupertinoSwitch(
              activeTrackColor: CommonColors.color_337eff,
              value: value,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArrowRow(
    BuildContext context, {
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: _titleStyle),
                  if (subtitle != null && subtitle.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: CommonColors.color_999999,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_right_outlined,
              color: CommonColors.color_999999,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberSection(
    BuildContext context,
    TeamWithMember teamWithMember,
    List<UserInfoWithTeam>? members,
    TeamSettingViewModel viewModel,
  ) {
    final appStrings = AppStrings.S.of(context);
    final team = teamWithMember.team;
    final memberList = members ?? <UserInfoWithTeam>[];
    final canInvite = _canInviteMembers(team);
    final restrictMemberInfo = viewModel.memberInfoRestricted;
    final int virtualMemberCount = (readTeamExtensionInt(
              team.serverExtension,
              kTeamExtensionVirtualMemberCount,
            ) ??
            0)
        .clamp(0, 99999)
        .toInt();
    final int displayMemberCount = team.memberCount + virtualMemberCount;
    final int displayMemberLimit = team.memberLimit + virtualMemberCount;
    final privilegedMembers = memberList
      ..sort((a, b) {
        final roleA = a.teamInfo.memberRole;
        final roleB = b.teamInfo.memberRole;
        if (roleA == roleB) {
          return 0;
        }
        return roleA == NIMTeamMemberRole.memberRoleOwner ? -1 : 1;
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            if (viewModel.memberInfoRestricted) {
              return;
            }
            NavigationHelper.pushPage(
              context,
              (_) => TeamKitMemberListPage(
                tId: team.teamId,
                isGroupTeam: getIt<TeamProvider>().isGroupTeam(team),
                disableClickMember: restrictMemberInfo,
              ),
            );
          },
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Text(
                  Global.shouldShowTeamSettingsMembersCount(
                          getIt<IMLoginService>().userInfo?.gender)
                      ? appStrings.teamSettingMembersTitle(
                          displayMemberCount, displayMemberLimit)
                      : appStrings.teamSettingsNormalMembersTitle,
                  style: const TextStyle(
                    fontSize: 16,
                    color: CommonColors.color_333333,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.keyboard_arrow_right_outlined,
                  color: CommonColors.color_999999,
                ),
              ],
            ),
          ),
        ),
        if (canInvite)
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: InkWell(
              onTap: () {
                _addGroupMembers(context, teamWithMember, viewModel);
              },
              child: Text(
                appStrings.teamSettingAddMember,
                style: TextStyle(color: Theme.of(context).primaryColor),
              ),
            ),
          ),
        if (canInvite)
          InkWell(
            onTap: () {
              NavigationHelper.pushPage(
                context,
                (_) => TeamKitMemberListPage(
                  tId: team.teamId,
                  isGroupTeam: getIt<TeamProvider>().isGroupTeam(team),
                ),
              );
            },
            child: Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Text(
                appStrings.teamSettingRemoveMember,
                style: const TextStyle(color: Color(0xFFCE3125)),
              ),
            ),
          ),
        if (!viewModel.memberInfoRestricted)
          const Divider(height: 1, color: Color(0xFFE5E6EB)),
        if (!viewModel.memberInfoRestricted)
          _buildPrivilegedMemberList(
            privilegedMembers,
            isGroupTeam: getIt<TeamProvider>().isGroupTeam(team),
            memberInfoRestricted: restrictMemberInfo,
            currentRole: teamWithMember.teamMember?.memberRole,
          ),
      ],
    );
  }

  Widget _buildPrivilegedMemberList(
    List<UserInfoWithTeam> members, {
    required bool isGroupTeam,
    required bool memberInfoRestricted,
    required NIMTeamMemberRole? currentRole,
  }) {
    if (members.isEmpty) {
      return Container();
    }

    return Column(
      children: [
        for (var i = 0; i < members.length; i++)
          Column(
            children: [
              _buildMemberTile(
                members[i],
                isGroupTeam: isGroupTeam,
                memberInfoRestricted: memberInfoRestricted,
                currentRole: currentRole,
                showDivider: i != members.length - 1,
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildMemberTile(
    UserInfoWithTeam member, {
    required bool isGroupTeam,
    required bool memberInfoRestricted,
    required NIMTeamMemberRole? currentRole,
    bool showDivider = true,
  }) {
    final appStrings = AppStrings.S.of(context);
    final accountId = member.teamInfo.accountId;
    final memberId = accountId;
    final displayName = member.getName();
    final role = member.teamInfo.memberRole;
    final roleLabel = role == NIMTeamMemberRole.memberRoleOwner
        ? appStrings.teamSettingRoleOwner
        : appStrings.teamSettingRoleManager;
    final bool isPrivileged = role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager;

    return Container(
      color: Colors.white,
      child: Column(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPressStart: (details) {
              CopyMenuHelper.showCopyMenu(
                context,
                position: details.globalPosition,
                name: displayName,
                id: memberId,
                canCopyId: memberId.isNotEmpty,
              );
            },
            onSecondaryTapUp: (details) {
              CopyMenuHelper.showCopyMenu(
                context,
                position: details.globalPosition,
                name: displayName,
                id: memberId,
                canCopyId: memberId.isNotEmpty,
              );
            },
            onTap: () {
              final canOpenProfile = canOpenRestrictedTeamMemberProfileByRole(
                restrictForNormalMembers: memberInfoRestricted,
                currentRole: currentRole,
                targetRole: role,
                targetAccountId: accountId,
              );
              if (!canOpenProfile) {
                return;
              }
              if (accountId == getIt<IMLoginService>().userInfo?.accountId) {
                gotoMineInfoPage(context);
              } else {
                NavigationHelper.pushPage(
                  context,
                  (_) => TeamKitMemberProfilePage(
                    teamId: member.teamInfo.teamId,
                    accountId: accountId,
                    isGroupTeam: isGroupTeam,
                    initialMember: member,
                  ),
                );
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  CustomAvatar(
                    avatar: member.getAvatar(),
                    name: member.getName(needAlias: false, needTeamNick: false),
                    width: 30,
                    height: 30,
                    radius: 22,
                    bgCode: CustomAvatarColor.avatarColor(
                      content: member.userInfo?.accountId ?? 'A',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          member.getName(),
                          style: TextStyle(
                            fontSize: 15,
                            color: isPrivileged
                                ? const Color(0xFFE6605C)
                                : CommonColors.color_333333,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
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
                ],
              ),
            ),
          ),
          if (showDivider) Container(height: 1, color: const Color(0xFFF0F1F5)),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    TeamWithMember teamWithMember,
  ) {
    final appStrings = AppStrings.S.of(context);
    final team = teamWithMember.team;
    final isOwner = teamWithMember.teamMember?.memberRole ==
        NIMTeamMemberRole.memberRoleOwner;
    final isGroupTeam = getIt<TeamProvider>().isGroupTeam(team);

    void _popSelf() {
      if (!mounted) {
        return;
      }
      final popResult = NavigationHelper.isDesktop ? null : true;
      Navigator.of(context).maybePop(popResult);
    }

    Future<void> _quitTeam() async {
      final success = await context.read<TeamSettingViewModel>().quitTeam(
            widget.teamId,
          );
      if (success) {
        context.read<TeamSettingViewModel>().muteTeam(widget.teamId, true);
        context.read<TeamSettingViewModel>().configStick(widget.teamId, false);
        _popSelf();
      }
    }

    Future<void> _dismissTeam() async {
      final success = await context.read<TeamSettingViewModel>().dismissTeam(
            widget.teamId,
          );
      if (success) {
        _popSelf();
      }
    }

    Widget buildActionRow({
      required String title,
      required VoidCallback onTap,
      Color textColor = CommonColors.color_333333,
    }) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          color: Colors.white,
          child: Text(title, style: TextStyle(fontSize: 15, color: textColor)),
        ),
      );
    }

    final rows = <Widget>[
      buildActionRow(
        title: appStrings.teamSettingClearChat,
        onTap: () {
          showCommonDialog(
            context: context,
            title: appStrings.teamSettingClearChat,
            content: appStrings.teamSettingClearChatConfirm,
            positiveContent: S.of(context).teamConfirm,
            navigateContent: S.of(context).teamCancel,
          ).then((value) async {
            if (value == true) {
              final conversationId = ChatKitUtils.conversationId(
                widget.teamId,
                NIMConversationType.team,
              );
              if (conversationId == null) {
                ChatToast.toast(appStrings.teamSettingClearChatFailed);
                return;
              }
              final option = NIMClearHistoryMessageOption(
                conversationId: conversationId,
                clearMode: NIMClearHistoryMode.V2NIM_CLEAR_HISTORY_MODE_LOCAL,
              );
              final result = await NimCore.instance.messageService
                  .clearHistoryMessage(option: option);
              ChatToast.toast(
                result.isSuccess
                    ? appStrings.teamSettingChatCleared
                    : appStrings.teamSettingClearChatFailed,
              );
            }
          });
        },
        textColor: CommonColors.color_666666,
      ),
    ];

    if (!isGroupTeam && isOwner) {
      rows.add(_buildDividerLine());
      rows.add(
        buildActionRow(
          title: appStrings.teamSettingTransferTitle,
          onTap: () {
            _handleTransferOwner(context, teamWithMember);
          },
          textColor: CommonColors.color_666666,
        ),
      );
    }

    rows.add(_buildDividerLine());
    final isNormal =
        (getIt<IMLoginService>().userInfo?.gender ?? CustomUserType.normal) ==
            CustomUserType.normal;
    if (!isNormal) {
      rows.add(
        buildActionRow(
          title: isGroupTeam
              ? S.of(context).teamGroupQuit
              : isOwner
                  ? S.of(context).teamAdvancedDismiss
                  : S.of(context).teamAdvancedQuit,
          onTap: () {
            final title = isGroupTeam
                ? S.of(context).teamGroupQuit
                : isOwner
                    ? S.of(context).teamAdvancedDismiss
                    : S.of(context).teamAdvancedQuit;
            final content = isGroupTeam
                ? S.of(context).teamQuitGroupTeamQuery
                : isOwner
                    ? S.of(context).teamDismissAdvancedTeamQuery
                    : S.of(context).teamQuitAdvancedTeamQuery;

            showCommonDialog(
              context: context,
              title: title,
              content: content,
              positiveContent: S.of(context).teamConfirm,
              navigateContent: S.of(context).teamCancel,
            ).then((value) {
              if (value == true) {
                if (isGroupTeam || !isOwner) {
                  _quitTeam();
                } else {
                  _dismissTeam();
                }
              }
            });
          },
          textColor: const Color(0xFFE6605C),
        ),
      );
    }

    return Column(children: rows);
  }

  Widget _buildDividerLine() {
    return Container(height: 1, color: const Color(0xFFF0F1F5));
  }

  Widget _buildHeaderCard(
    BuildContext context,
    TeamWithMember teamWithMember,
    List<UserInfoWithTeam>? _,
  ) {
    final team = teamWithMember.team;
    final appStrings = AppStrings.S.of(context);
    final hasPrivilegeToUpdate = _hasPrivilegeToModify(teamWithMember);
    final showTeamId =
        getIt<IMLoginService>().userInfo?.gender == CustomUserType.admin &&
            team.teamId.isNotEmpty;
    void _openTeamInfo() {
      NavigationHelper.pushPage(
        context,
        (_) => TeamKitTeamInfoPage(
          team: team,
          hasPrivilegeToUpdateInfo: hasPrivilegeToUpdate,
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _openTeamInfo,
          child: CustomAvatar(
            avatar: team.avatar,
            name: team.name,
            width: 72,
            height: 72,
            radius: 36,
            bgCode: CustomAvatarColor.avatarColor(content: team.teamId),
          ),
        ),
        const SizedBox(height: 12),
        CopyMenuHelper.wrapWithCopyMenu(
          name: team.name,
          id: team.teamId,
          canCopyId: showTeamId,
          isTeam: true,
          child: Column(
            children: [
              Text(
                team.name,
                style: const TextStyle(
                  fontSize: 18,
                  color: CommonColors.color_333333,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              if (showTeamId) ...[
                const SizedBox(height: 6),
                Text(
                  appStrings.teamSettingTeamId(team.teamId),
                  style: const TextStyle(
                    fontSize: 12,
                    color: CommonColors.color_999999,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
        final vm = TeamSettingViewModel();
        vm.requestTeamData(widget.teamId);
        vm.requestTeamMembers(widget.teamId);
        vm.requestTeamManagers(widget.teamId);
        vm.addTeamSubscribe();
        return vm;
      },
      child: Consumer<TeamSettingViewModel>(
        builder: (context, vm, _) {
          final appStrings = AppStrings.S.of(context);
          final teamWithMember = vm.teamWithMember;
          final members = vm.userInfoData;
          final canEdit =
              teamWithMember != null && _canEditTeamInfo(teamWithMember);
          final managerMembers = vm.managersList;

          print("ddd==${teamWithMember?.team.toJson()}");

          return TransparentScaffold(
            title: '',
            actions: canEdit
                ? [
                    TextButton(
                      onPressed: () {
                        final teamInfo = teamWithMember.team;
                        NavigationHelper.pushPage(
                          context,
                          (_) => TeamKitTeamInfoPage(
                            team: teamInfo,
                            hasPrivilegeToUpdateInfo: _hasPrivilegeToModify(
                              teamWithMember,
                            ),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).primaryColor,
                        textStyle: const TextStyle(fontSize: 16),
                      ),
                      child: Text(appStrings.teamSettingEditButton),
                    ),
                  ]
                : null,
            body: teamWithMember == null
                ? const Center(child: CircularProgressIndicator())
                : SafeArea(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 0,
                          vertical: 16,
                        ),
                        child: Column(
                          children: [
                            _buildHeaderCard(context, teamWithMember, members),
                            const SizedBox(height: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: _buildActionTiles(
                                context,
                                teamWithMember,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildMemberSection(
                              context,
                              teamWithMember,
                              managerMembers,
                              vm,
                            ),
                            const SizedBox(height: 16),
                            _buildActionButtons(context, teamWithMember),
                          ],
                        ),
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }
}
