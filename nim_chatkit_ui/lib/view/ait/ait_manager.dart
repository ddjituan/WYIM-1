// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:azlistview_plus/azlistview_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:common/avatar.dart';
import 'package:common/enterprise_account.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/model/ait/ait_contacts_model.dart';
import 'package:nim_chatkit/model/ait/ait_msg.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/manager/ai_user_manager.dart';
import 'package:nim_teamkit_ui/helper/navigation_helper.dart';
import 'package:nim_teamkit_ui/widgets/team_az_list_view.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';

import '../../chat_kit_client.dart';
import '../../l10n/S.dart';
import 'ait_model.dart';

///@消息管理类
class AitManager {
  final AitContactsModel _aitContactsModel = AitContactsModel();

  get aitContactsModel => _aitContactsModel;

  ScrollController _scrollController = ScrollController();

  final String teamId;

  StreamSubscription? _teamSub;

  ValueNotifier<List<AitBean>?> _aitMemberList = ValueNotifier(null);

  List<AitBean>? _aiUserList;

  ValueNotifier<List<AitBean>?> get memberListenable => _aitMemberList;

  ScrollController get scrollController => _scrollController;

  AitManager(this.teamId) {
    _aiUserList = AIUserManager.instance
        .getAIChatUserList()
        .map((e) => AitBean(aiUser: e))
        .toList();
    //注意去除AI聊天用户，防止重复这哪行四
    final teamMembers = NIMChatCache.instance.teamMembers
        .where((member) => !AIUserManager.instance
            .isAIChatUserByAccount(member.teamInfo.accountId))
        .map((e) => AitBean(teamMember: e))
        .toList();
    _aiUserList!.addAll(teamMembers);

    _aitMemberList.value = _aiUserList!;
    _teamSub = NIMChatCache.instance.teamMembersNotifier.listen((event) {
      List<AitBean> aitList = [];
      if (_aiUserList?.isNotEmpty == true) {
        aitList.addAll(_aiUserList!);
      }
      aitList.addAll(event
          .where((member) => !AIUserManager.instance
              .isAIChatUserByAccount(member.teamInfo.accountId))
          .map((e) => AitBean(teamMember: e)));
      _aitMemberList.value = aitList;
    });
    _scrollController.addListener(_scrollListener);
  }

  ///通过@文本添加@用户
  void addAitWithText(String account, String name, int startIndex) {
    _aitContactsModel.addAitMember(account, name, startIndex);
  }

  ///清理@用户，在发送之后调用
  void cleanAit() {
    _aitContactsModel.reset();
  }

  ///复制@用户信息，用户撤回消息使用
  void forkAit(AitContactsModel aitContactsModel) {
    _aitContactsModel.fork(aitContactsModel);
  }

  ///@用户 是否在文本最后，如果在文本最后，需要在文本后面添加空格
  bool aitEnd(String text) {
    int len = text.length;
    for (var element in _aitContactsModel.aitBlocks.values) {
      for (AitSegment segment in element.segments) {
        if (segment.start < len && segment.endIndex >= len) {
          return true;
        }
      }
    }
    return false;
  }

  ///根据插入后的Text 文案, segment 移位或者删除。
  ///返回被删除的AitMsg信息
  ///[deletedText] 删除后的字符串
  ///[endIndex] 删除的结束位置
  ///[length] 删除的长度
  AitMsg? deleteAitWithText(String deletedText, int endIndex, int length) {
    return _aitContactsModel.deleteAitUser(deletedText, endIndex, length);
  }

  ///新增Text输入，但输入的不是@
  ///会进行移位或者删除，如果在@XXX 中插入文本 @XXX 会被删除
  ///[changeText] 输入后的文案
  ///[endIndex] 输入的结束位置
  ///[length] 输入的长度
  void addTextWithoutAit(String changeText, int endIndex, int length) {
    _aitContactsModel.insertText(changeText, endIndex, length);
  }

  ///后去需要推送的用户列表
  List<String> getPushList() {
    List<String> pushList = [];
    _aitContactsModel.aitBlocks.forEach((key, value) {
      if (key == AitContactsModel.accountAll) {
        //如果有@所有人，则不需要填写pushList
        pushList.clear();
        return pushList;
      } else {
        pushList.add(key);
      }
    });
    return pushList;
  }

  ///是否已经在@列表中
  bool haveBeAit(String account) {
    return _aitContactsModel.aitBlocks.containsKey(account);
  }

  ///是否有@成员
  bool haveAitMember() {
    return _aitContactsModel.aitBlocks.isNotEmpty;
  }

  ///光标移动到@后自动到后面
  int resetAitCursor(int baseIndex) {
    for (AitMsg element in _aitContactsModel.aitBlocks.values) {
      for (AitSegment segment in element.segments) {
        if (segment.start < baseIndex && segment.endIndex + 1 > baseIndex) {
          return segment.endIndex + 1;
        }
      }
    }
    return baseIndex;
  }

  void dispose() {
    _teamSub?.cancel();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent) {
      NIMChatCache.instance.fetchTeamMember(teamId, loadMore: true);
    }
  }

  ///选择@的成员
  Future<dynamic> selectMember(BuildContext context) async {
    return showModalBottomSheet(
        context: context,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(8), topRight: Radius.circular(8))),
        builder: (context) {
          return _AitMemberSelector(
            memberListenable: _aitMemberList,
            scrollController: _scrollController,
            teamId: teamId,
          );
        });
  }

  Future<dynamic> newSelectMember(BuildContext context) async {
    return await NavigationHelper.pushPage(context, (context) {
      return _AitMemberSelector(
        memberListenable: _aitMemberList,
        scrollController: _scrollController,
        teamId: teamId,
      );
    });
  }
}

enum _AitMemberItemType { all, admin, memberHeader, member }

class _AitMemberSuspension extends ISuspensionBean {
  _AitMemberSuspension({required this.tagIndex, required this.type, this.bean});

  final AitBean? bean;
  final _AitMemberItemType type;
  String tagIndex;

  @override
  String getSuspensionTag() => tagIndex;
}

class _AitMemberSelector extends StatefulWidget {
  final ValueNotifier<List<AitBean>?> memberListenable;
  final ScrollController scrollController;
  final String teamId;

  const _AitMemberSelector({
    Key? key,
    required this.memberListenable,
    required this.scrollController,
    required this.teamId,
  }) : super(key: key);

  @override
  State<_AitMemberSelector> createState() => _AitMemberSelectorState();
}

class _AitMemberSelectorState extends State<_AitMemberSelector> {
  final TextEditingController _searchController = TextEditingController();
  String _searchText = "";

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchText = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      child: SafeArea(
        child: ValueListenableBuilder(
          valueListenable: widget.memberListenable,
          builder: (BuildContext context, List<AitBean>? value, Widget? child) {
            var memberList = value
                    ?.where((element) =>
                        element.getAccountId() != IMKitClient.account())
                    .toList() ??
                <AitBean>[];

            final myRole = NIMChatCache.instance.myTeamRole();
            final bool isPrivileged =
                myRole == NIMTeamMemberRole.memberRoleOwner ||
                    myRole == NIMTeamMemberRole.memberRoleManager;

            if (!isPrivileged) {
              memberList = memberList.where((element) {
                final role = element.teamMember?.teamInfo.memberRole;
                return role == NIMTeamMemberRole.memberRoleOwner ||
                    role == NIMTeamMemberRole.memberRoleManager;
              }).toList();
            }

            if (_searchText.isNotEmpty) {
              memberList = memberList.where((element) {
                return element.getName().contains(_searchText);
              }).toList();
            }

            final List<AitBean> adminList = [];
            final List<AitBean> normalList = [];
            for (final item in memberList) {
              final role = item.teamMember?.teamInfo.memberRole;
              if (role == NIMTeamMemberRole.memberRoleOwner ||
                  role == NIMTeamMemberRole.memberRoleManager) {
                adminList.add(item);
              } else {
                normalList.add(item);
              }
            }

            final List<_AitMemberSuspension> memberSuspList = normalList
                .map((bean) => _AitMemberSuspension(
                    bean: bean,
                    type: _AitMemberItemType.member,
                    tagIndex: _buildTagIndex(bean.getName())))
                .toList();
            memberSuspList.sort((a, b) {
              if (a.tagIndex == '#' && b.tagIndex != '#') return 1;
              if (b.tagIndex == '#' && a.tagIndex != '#') return -1;
              final tagCompare = a.tagIndex.compareTo(b.tagIndex);
              if (tagCompare != 0) return tagCompare;
              final nameA = (a.bean?.getName() ?? '#').toLowerCase();
              final nameB = (b.bean?.getName() ?? '#').toLowerCase();
              return nameA.compareTo(nameB);
            });

            final bool canAitAll = NIMChatCache.instance.haveAitAllPrivilege();
            final bool showAllTile =
                canAitAll && _searchText.isEmpty && isPrivileged;
            final bool showIndexBar =
                memberSuspList.any((e) => e.tagIndex != '@');

            final List<_AitMemberSuspension> displayList = [];
            if (showAllTile) {
              displayList.add(_AitMemberSuspension(
                  tagIndex: '@', type: _AitMemberItemType.all));
            }
            if (adminList.isNotEmpty) {
              displayList.addAll(adminList.map((user) => _AitMemberSuspension(
                  tagIndex: '__admin__',
                  type: _AitMemberItemType.admin,
                  bean: user)));
            }
            if (memberSuspList.isNotEmpty) {
              displayList.add(_AitMemberSuspension(
                  tagIndex: '__member__',
                  type: _AitMemberItemType.memberHeader));
              displayList.addAll(memberSuspList);
            }

            final List<String> indexBarTags =
                SuspensionUtil.getTagIndexList(memberSuspList)
                    .where((tag) => tag != '@')
                    .toList();

            return Column(
              children: [
                SizedBox(
                  height: 48,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: CommonColors.color_999999,
                          )),
                      Align(
                          alignment: Alignment.center,
                          child: Text(S.of(context).chatMessageAitContactTitle))
                    ],
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F4F5),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: S.of(context).searchTeamMember,
                        prefixIcon:
                            const Icon(Icons.search, color: Color(0xFFB3B7BC)),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        isDense: true,
                      ),
                      textAlignVertical: TextAlignVertical.center,
                    ),
                  ),
                ),
                if (displayList.isNotEmpty)
                  Expanded(
                    child: TeamAZListViewContainer(
                      memberList: displayList,
                      isShowIndexBar: showIndexBar,
                      indexBarData: indexBarTags,
                      divideLineColor: const Color(0xFFDBE0E8),
                      onEndReached: () => NIMChatCache.instance
                          .fetchTeamMember(widget.teamId, loadMore: true),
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
                      susItemBuilder: (context, index) {
                        final item = displayList[index];
                        if (item.tagIndex == '@') {
                          return const SizedBox.shrink();
                        }
                        if (item.tagIndex == '__admin__') {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 6),
                              child: Text(
                                S.of(context).chatAitSectionOwnerAndManagers,
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: CommonColors.color_999999),
                              ),
                            ),
                          );
                        }
                        if (item.tagIndex == '__member__') {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 6),
                              child: Text(
                                S.of(context).chatAitSectionMembers,
                                style: const TextStyle(
                                    fontSize: 13,
                                    color: CommonColors.color_999999),
                              ),
                            ),
                          );
                        }
                        return Container(
                          height: 40,
                          padding: const EdgeInsets.only(
                              left: 20, top: 12, right: 20),
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.tagIndex,
                                style: const TextStyle(
                                    fontSize: 14, color: Colors.black),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                height: 1,
                                color: const Color(0xFFDBE0E8),
                              ),
                            ],
                          ),
                        );
                      },
                      itemBuilder: (context, index) {
                        final item = displayList[index];
                        switch (item.type) {
                          case _AitMemberItemType.all:
                            return ListTile(
                              leading: SvgPicture.asset(
                                'images/ic_team_all.svg',
                                package: kPackage,
                                height: 42,
                                width: 42,
                              ),
                              title: Text(S.of(context).chatTeamAitAll),
                              onTap: () {
                                Navigator.pop(
                                    context, AitContactsModel.accountAll);
                              },
                            );
                          case _AitMemberItemType.admin:
                            final user = item.bean!;
                            return _AitMemberTile(
                                bean: user,
                                onTap: () {
                                  Navigator.pop(context, user);
                                });
                          case _AitMemberItemType.memberHeader:
                            return const SizedBox.shrink();
                          case _AitMemberItemType.member:
                            final bean = item.bean!;
                            return _AitMemberTile(
                                bean: bean,
                                dense: true,
                                onTap: () => Navigator.pop(context, bean));
                        }
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AitMemberTile extends StatelessWidget {
  const _AitMemberTile({
    Key? key,
    required this.bean,
    required this.onTap,
    this.dense = false,
  }) : super(key: key);

  final AitBean bean;
  final VoidCallback onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final roleLabel =
        _roleLabel(bean.teamMember?.teamInfo.memberRole, S.of(context));
    final enterpriseAccount = _enterpriseFromBean(bean);
    return Container(
      margin: Platform.isWindows || Platform.isMacOS
          ? const EdgeInsets.symmetric(vertical: 4)
          : null,
      child: ListTile(
        dense: dense,
        leading: CustomAvatar(
          avatar: bean.getAvatar(),
          name: bean.getAvatarName(),
          height: 42,
          width: 42,
          bgCode: CustomAvatarColor.avatarColor(content: bean.getAvatarName()),
        ),
        title: Row(
          children: [
            Text(
              bean.getName(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (enterpriseAccount != null)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Text(
                  '@${enterpriseAccount.enterprise}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xfff29b4d),
                  ),
                ),
              ),
            const Spacer(),
            if (roleLabel != null) ...[
              Container(
                margin: const EdgeInsets.only(right: 12),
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
            ],
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

String _buildTagIndex(String? name) {
  if (name == null || name.isEmpty) {
    return '#';
  }
  final String pinyin = PinyinHelper.getPinyinE(name,
      separator: '', format: PinyinFormat.WITHOUT_TONE);
  final String letter = (pinyin.isNotEmpty ? pinyin[0] : name[0]).toUpperCase();
  if (RegExp(r'^[A-Z]$').hasMatch(letter)) {
    return letter;
  }
  return '#';
}

String? _roleLabel(NIMTeamMemberRole? role, ChatKitClientLocalizations l10n) {
  if (role == NIMTeamMemberRole.memberRoleOwner) {
    return l10n.chatRoleOwner;
  }
  if (role == NIMTeamMemberRole.memberRoleManager) {
    return l10n.chatRoleManager;
  }
  return null;
}

EnterpriseAccount? _enterpriseFromBean(AitBean bean) {
  final email = bean.teamMember?.userInfo?.email;
  if (email == null || email.isEmpty) {
    return null;
  }
  try {
    final decoded = jsonDecode(email);
    if (decoded is Map<String, dynamic>) {
      return EnterpriseAccount.fromJson(decoded);
    }
  } catch (_) {
    return null;
  }
  return null;
}
