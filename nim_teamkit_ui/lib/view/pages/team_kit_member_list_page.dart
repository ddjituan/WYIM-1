// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:azlistview_plus/azlistview_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import 'package:netease_common_ui/base/base_state.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/radio_button.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/manager/ai_user_manager.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_teamkit_ui/helper/navigation_helper.dart';
import 'package:nim_teamkit_ui/helper/team_member_message_helper.dart';
import 'package:nim_teamkit_ui/widgets/team_az_list_view.dart';
import 'package:nim_teamkit_ui/team_kit_client.dart';
import 'package:provider/provider.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:common/common.dart';

import '../../l10n/S.dart';
import '../../view_model/team_setting_view_model.dart';
import 'team_kit_member_profile_page.dart';

/// 默认群管理数量限制
const int teamManagersLimitDefault = 10;

class TeamKitMemberListPage extends StatefulWidget {
  final String tId;

  /// 是否显示群主和管理员
  final bool showOwnerAndManager;

  ///是否是讨论组
  final bool isGroupTeam;

  final bool isSelectModel;

  final bool showAIMember;

  final int? maxSelectCount;

  final bool hideOwner;

  final bool disableClickMember;

  final Set<String>? excludeAccountIds;

  const TeamKitMemberListPage({
    Key? key,
    required this.tId,
    this.showOwnerAndManager = true,
    this.isGroupTeam = false,
    this.isSelectModel = false,
    this.showAIMember = true,
    this.maxSelectCount,
    this.hideOwner = false,
    this.disableClickMember = false,
    this.excludeAccountIds,
  }) : super(key: key);

  @override
  State<StatefulWidget> createState() => TeamKitMemberListPageState();
}

class TeamKitMemberListPageState extends BaseState<TeamKitMemberListPage> {
  void _onFilterChange(String text, BuildContext context) {
    context.read<TeamSettingViewModel>().filterByText(text, teamId: widget.tId);
  }

  OutlineInputBorder _border() => const OutlineInputBorder(
        gapPadding: 0,
        borderSide: BorderSide(
          color: Colors.transparent,
        ),
      );

  List<TeamMemberSuspension> _buildSuspensionMembers(
      List<UserInfoWithTeam> members) {
    final topItems = <TeamMemberSuspension>[];
    final normalItems = <TeamMemberSuspension>[];
    for (final member in members) {
      if (_isTopMember(member)) {
        topItems.add(TeamMemberSuspension(member: member, tagIndex: '@'));
        continue;
      }
      final tag = _buildTag(member.getName());
      normalItems.add(TeamMemberSuspension(member: member, tagIndex: tag));
    }
    normalItems.sort((a, b) {
      if (a.tagIndex == '#' && b.tagIndex != '#') return 1;
      if (b.tagIndex == '#' && a.tagIndex != '#') return -1;
      return a.tagIndex.compareTo(b.tagIndex);
    });
    if (topItems.isNotEmpty) {
      topItems.sort(_compareSpecialRole);
      normalItems.insertAll(0, topItems);
    }
    return normalItems;
  }

  bool _isTopMember(UserInfoWithTeam member) {
    if (widget.isGroupTeam) {
      return false;
    }
    final role = member.teamInfo.memberRole;
    return role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager;
  }

  int _compareSpecialRole(TeamMemberSuspension a, TeamMemberSuspension b) {
    final roleA = a.member.teamInfo.memberRole;
    final roleB = b.member.teamInfo.memberRole;
    if (roleA == roleB) {
      return a.member.getName().compareTo(b.member.getName());
    }
    if (roleA == NIMTeamMemberRole.memberRoleOwner) {
      return -1;
    }
    if (roleB == NIMTeamMemberRole.memberRoleOwner) {
      return 1;
    }
    if (roleA == NIMTeamMemberRole.memberRoleManager) {
      return -1;
    }
    if (roleB == NIMTeamMemberRole.memberRoleManager) {
      return 1;
    }
    return 0;
  }

  String _buildTag(String name) {
    if (name.isEmpty) {
      return '#';
    }
    final pinyin = PinyinHelper.getPinyinE(
      name,
      separator: '',
      defPinyin: '#',
    );
    if (pinyin.isEmpty) {
      return '#';
    }
    final tag = pinyin.substring(0, 1).toUpperCase();
    return RegExp('[A-Z]').hasMatch(tag) ? tag : '#';
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
        var viewModel = TeamSettingViewModel();
        viewModel.requestTeamMembers(widget.tId);
        viewModel.addTeamSubscribe();
        return viewModel;
      },
      builder: (context, child) {
        final bool isLoadingAllMembers =
            context.watch<TeamSettingViewModel>().isLoadingAllMembers;
        var memberList = context.watch<TeamSettingViewModel>().filterList;
        if (!widget.showOwnerAndManager) {
          memberList = memberList
              ?.where((e) =>
                  e.teamInfo.memberRole != NIMTeamMemberRole.memberRoleOwner &&
                  e.teamInfo.memberRole != NIMTeamMemberRole.memberRoleManager)
              .toList();
        }
        if (!widget.showAIMember) {
          memberList = memberList
              ?.where(
                  (e) => !AIUserManager.instance.isAIUser(e.teamInfo.accountId))
              .toList();
        }
        if (widget.hideOwner) {
          memberList = memberList
              ?.where((e) =>
                  e.teamInfo.memberRole != NIMTeamMemberRole.memberRoleOwner)
              .toList();
        }
        final excluded = widget.excludeAccountIds;
        if (excluded != null && excluded.isNotEmpty) {
          memberList = memberList
              ?.where((e) => !excluded.contains(e.teamInfo.accountId))
              .toList();
        }
        final members = memberList ?? <UserInfoWithTeam>[];
        final suspensionMembers = members.isNotEmpty
            ? _buildSuspensionMembers(members)
            : <TeamMemberSuspension>[];
        final showIndexBar = suspensionMembers.any((e) => e.tagIndex != '@');
        return TransparentScaffold(
          leading: IconButton(
            icon: widget.isSelectModel
                ? Text(
                    S.of(context).teamCancel,
                    style: TextStyle(color: '#666666'.toColor(), fontSize: 16),
                  )
                : const Icon(Icons.arrow_back_ios_rounded),
            onPressed: () {
              Navigator.pop(context);
            },
          ),
          title: widget.isSelectModel
              ? S.of(context).teamMemberSelect
              : S.of(context).teamMemberTitle,
          backgroundColor: Colors.white,
          iconTheme:
              Theme.of(context).primaryIconTheme.copyWith(color: Colors.grey),
          elevation: 0,
          centerTitle: true,
          actions: [
            if (widget.isSelectModel)
              TextButton(
                  onPressed: () {
                    if (!checkNetwork()) {
                      return;
                    }
                    if (context
                        .read<TeamSettingViewModel>()
                        .selectedList
                        .isNotEmpty) {
                      // int managerLimit =
                      //     TeamKitClient.instance.teamManagerLimit ??
                      //         teamManagersLimitDefault;
                      // int teamManagersCount =
                      //     NIMChatCache.instance.getTeamManagers()?.length ?? 0;
                      // if (teamManagersCount +
                      //         context
                      //             .read<TeamSettingViewModel>()
                      //             .selectedList
                      //             .length >
                      //     managerLimit) {
                      //   ChatToast.toast(S
                      //       .of(context)
                      //       .teamManagerLimit(managerLimit.toString()));
                      //   return;
                      // }
                      Navigator.pop(
                          context,
                          context
                              .read<TeamSettingViewModel>()
                              .selectedList
                              .map((e) => e.teamInfo.accountId)
                              .toList());
                    } else {
                      ChatToast.toast(S.of(context).teamSelectMembers);
                    }
                  },
                  child: Text(
                    '${S.of(context).teamConfirm}(${context.read<TeamSettingViewModel>().selectedList.length})',
                    style: TextStyle(color: '#337EFF'.toColor(), fontSize: 16),
                  ))
          ],
          body: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            color: Colors.white,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    // controller: queryTextController,
                    onChanged: (text) {
                      _onFilterChange(text, context);
                    },
                    decoration: InputDecoration(
                        fillColor: '#F2F4F5'.toColor(),
                        filled: true,
                        isCollapsed: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 15),
                        border: _border(),
                        enabledBorder: _border(),
                        focusedBorder: _border(),
                        hintText: S.of(context).teamSearchMember,
                        hintStyle:
                            TextStyle(fontSize: 14, color: '#A6ADB6'.toColor()),
                        prefixIcon: const Icon(Icons.search)),
                  ),
                ),
                isLoadingAllMembers
                    ? const Expanded(
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      )
                    : members.isNotEmpty
                        ? Expanded(
                            child: TeamAZListViewContainer(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              memberList: suspensionMembers,
                              isShowIndexBar: showIndexBar,
                              divideLineColor: '#F5F8FC'.toColor(),
                              textColor: '#B3B7BC'.toColor(),
                              indexBarOptions: IndexBarOptions(
                                selectItemDecoration: BoxDecoration(
                                  color: Theme.of(context).primaryColor,
                                  shape: BoxShape.circle,
                                ),
                                selectTextStyle: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                              itemBuilder: (context, index) {
                                final item = suspensionMembers[index];
                                return TeamMemberListItem(
                                  teamMember: item.member,
                                  isGroupTeam: widget.isGroupTeam,
                                  isSelectModel: widget.isSelectModel,
                                  maxSelectCount: widget.maxSelectCount,
                                  disableClickMember: widget.disableClickMember,
                                );
                              },
                            ),
                          )
                        : Column(
                            children: [
                              SizedBox(
                                height: 170,
                              ),
                              CommonSvgPicture.asset(
                                'images/ic_member_empty.svg',
                                package: kPackage,
                              ),
                              Padding(
                                padding: EdgeInsets.only(top: 18),
                                child: Text(
                                  S.of(context).teamMemberEmpty,
                                  style: TextStyle(
                                      color: CommonColors.color_b3b7bc,
                                      fontSize: 14),
                                ),
                              ),
                            ],
                          )
              ],
            ),
          ),
        );
      },
    );
  }
}

class TeamMemberListItem extends StatefulWidget {
  final UserInfoWithTeam teamMember;

  final bool isSelectModel;

  final isGroupTeam;

  final int? maxSelectCount;

  final bool disableClickMember;

  const TeamMemberListItem({
    Key? key,
    required this.teamMember,
    this.isGroupTeam = false,
    this.isSelectModel = false,
    this.maxSelectCount,
    this.disableClickMember = false,
  }) : super(key: key);

  @override
  State<StatefulWidget> createState() => TeamMemberListItemState();
}

class TeamMemberListItemState extends BaseState<TeamMemberListItem> {
  Widget _buildRoleBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      margin: const EdgeInsets.only(left: 8, right: 12),
      decoration: BoxDecoration(
        color: const Color(0x14337EFF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: CommonColors.color_337eff,
        ),
      ),
    );
  }

  bool _showRemoveButton(UserInfoWithTeam teamMember) {
    if (widget.isGroupTeam) {
      return false;
    }
    if (teamMember.teamInfo.memberRole == NIMTeamMemberRole.memberRoleOwner) {
      return false;
    }
    if (NIMChatCache.instance.myTeamRole() ==
        NIMTeamMemberRole.memberRoleOwner) {
      return true;
    } else if (NIMChatCache.instance.myTeamRole() ==
        NIMTeamMemberRole.memberRoleManager) {
      if (teamMember.teamInfo.memberRole ==
          NIMTeamMemberRole.memberRoleNormal) {
        return true;
      }
    }
    return false;
  }

  Future<void> _showRemoveConfirmDialog(
      BuildContext context, String tid, String account) async {
    final result = await TeamMemberMessageHelper.showRemoveMemberDialog(
      context,
      title: S.of(context).teamRemoveConfirm,
      content: S.of(context).teamMemberRemoveContent,
      confirmText: S.of(context).teamMemberRemove,
      cancelText: S.of(context).teamCancel,
    );
    if (result == null) {
      return;
    }
    if (!checkNetwork()) {
      return;
    }
    final value = await context
        .read<TeamSettingViewModel>()
        .removeTeamMember(
          tid,
          account,
          deleteMessages: result.deleteMessages,
        );
    if (value.isSuccess == false) {
      ChatToast.toast(S.of(context).teamMemberRemoveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.teamMember.teamInfo.memberRole;
    final bool isPrivileged = role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager;
    final Color nameColor =
        isPrivileged ? const Color(0xFFE6605C) : '#333333'.toColor();
    return InkWell(
      onTap: () {
        if (widget.disableClickMember) {
          return;
        }
        final viewModel = context.read<TeamSettingViewModel>();
        if (widget.isSelectModel) {
          if (viewModel.isSelected(widget.teamMember)) {
            viewModel.removeSelected(widget.teamMember);
          } else {
            final maxCount = widget.maxSelectCount;
            if (maxCount != null && viewModel.selectedList.length >= maxCount) {
              ChatToast.toast(maxCount == 1
                  ? S.of(context).teamMemberSelectOnlyOne
                  : S
                      .of(context)
                      .teamMemberSelectMaxCount(widget.maxSelectCount!));
              return;
            }
            viewModel.addSelected(widget.teamMember);
          }
          return;
        }
        final restrictMemberInfo = viewModel.memberInfoRestricted;
        final currentAccount = getIt<IMLoginService>().userInfo?.accountId;
        final tappedAccount = widget.teamMember.userInfo?.accountId;
        final isSelf =
            currentAccount != null && currentAccount == tappedAccount;
        if (restrictMemberInfo && !isSelf) {
          return;
        }
        if (getIt<IMLoginService>().userInfo?.accountId ==
            widget.teamMember.userInfo?.accountId) {
          gotoMineInfoPage(context);
        } else {
          final accountId = widget.teamMember.userInfo?.accountId;
          if (accountId == null) {
            return;
          }
          NavigationHelper.pushPage(
            context,
            (_) => TeamKitMemberProfilePage(
              teamId: widget.teamMember.teamInfo.teamId,
              accountId: accountId,
              isGroupTeam: widget.isGroupTeam,
              initialMember: widget.teamMember,
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            if (widget.isSelectModel)
              Container(
                margin: const EdgeInsets.only(right: 10),
                // 选择框
                child: CheckBoxButton(
                  isChecked: context
                      .watch<TeamSettingViewModel>()
                      .isSelected(widget.teamMember),
                  clickable: false,
                ),
              ),
            CustomAvatar(
              width: 42,
              height: 42,
              avatar: widget.teamMember.getAvatar(),
              name: widget.teamMember
                  .getName(needAlias: true, needTeamNick: true),
              bgCode: CustomAvatarColor.avatarColor(
                  content: widget.teamMember.teamInfo.accountId),
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 7)),
            Expanded(
              child: MemberLevelName(
                name: widget.teamMember.getName(),
                accountId: widget.teamMember.teamInfo.accountId,
                level: widget.teamMember.userInfo?.mobile,
                style: TextStyle(fontSize: 16, color: nameColor),
                forceRedColor: isPrivileged,
              ),
            ),
            if (!widget.isGroupTeam &&
                widget.teamMember.teamInfo.memberRole ==
                    NIMTeamMemberRole.memberRoleOwner)
              _buildRoleBadge(S.of(context).teamOwner),
            if (!widget.isGroupTeam &&
                widget.teamMember.teamInfo.memberRole ==
                    NIMTeamMemberRole.memberRoleManager)
              _buildRoleBadge(S.of(context).teamManager),
            if (!widget.isSelectModel && _showRemoveButton(widget.teamMember))
              TextButton(
                onPressed: () {
                  _showRemoveConfirmDialog(
                      context,
                      widget.teamMember.teamInfo.teamId,
                      widget.teamMember.userInfo!.accountId!);
                },
                child: Container(
                  alignment: Alignment.center,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  margin: const EdgeInsets.only(right: 14),
                  decoration: BoxDecoration(
                      border: Border.all(color: '#E6605C'.toColor(), width: 1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    S.of(context).teamMemberRemove,
                    maxLines: 1,
                    style: TextStyle(fontSize: 12, color: '#E6605C'.toColor()),
                  ),
                ),
              ),
            if (!widget.isSelectModel && !_showRemoveButton(widget.teamMember))
              Container(
                width: 12,
              )
          ],
        ),
      ),
    );
  }
}

class TeamMemberSuspension extends ISuspensionBean {
  TeamMemberSuspension({required this.member, required this.tagIndex});

  final UserInfoWithTeam member;
  String tagIndex;

  @override
  String getSuspensionTag() => tagIndex;
}
