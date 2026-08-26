// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:azlistview_plus/azlistview_plus.dart';
import 'package:flutter/material.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:common/avatar.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit_ui/helper/desktop_navigation_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_contactkit_ui/page/viewmodel/team_list_viewmodel.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:provider/provider.dart';

import '../contact_kit_client.dart';
import '../l10n/S.dart';
import '../widgets/az_lsit_view_container.dart';

class ContactKitTeamListPage extends StatefulWidget {
  final bool? selectorModel;
  final ContactListConfig? listConfig;

  const ContactKitTeamListPage({Key? key, this.selectorModel, this.listConfig})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => _TeamListPageState();
}

class _TeamListPageState extends State<ContactKitTeamListPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchKeyword = '';

  Widget _buildItem(BuildContext context, NIMTeam team) {
    return InkWell(
      onTap: () {
        // goto team chat
        if (widget.selectorModel == true) {
          Navigator.pop(context, team);
        } else {
          Future(() async {
            final conversationId = (await NimCore.instance.conversationIdUtil
                    .teamConversationId(team.teamId))
                .data;
            final registry = DesktopNavigatorRegistry.instance;
            if (NavigationHelper.isDesktop && registry.navigator != null) {
              await registry.navigateToChat(
                groupID: team.teamId,
                conversationId: conversationId,
                conversationType: NIMConversationType.team,
              );
              Navigator.pop(context);
              return;
            }
            goToTeamChat(context, team.teamId);
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            CustomAvatar(
              width: 36,
              height: 36,
              avatar: team.avatar,
              name: team.name,
              bgCode: CustomAvatarColor.avatarColor(content: team.teamId),
              radius: widget.listConfig?.avatarCornerRadius,
            ),
            Expanded(
              child: Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: widget.listConfig?.nameTextSize ?? 16,
                        color: widget.listConfig?.nameTextColor ??
                            CommonColors.color_333333,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<NIMTeam> _filterTeams(List<NIMTeam> source) {
    final keyword = _searchKeyword.trim().toLowerCase();
    if (keyword.isEmpty) {
      return source;
    }

    return source.where((team) {
      final name = team.name.toLowerCase();
      final teamId = team.teamId.toLowerCase();
      return name.contains(keyword) || teamId.contains(keyword);
    }).toList();
  }

  List<ISuspensionBeanImpl<NIMTeam>> _buildSuspensionList(List<NIMTeam> teams) {
    final list = <ISuspensionBeanImpl<NIMTeam>>[];
    for (final team in teams) {
      final trimmedName = team.name.trim();
      final displayName = trimmedName.isNotEmpty ? trimmedName : team.teamId;
      final tag = _buildTag(displayName);
      list.add(ISuspensionBeanImpl<NIMTeam>(
        tagIndex: tag,
        contactInfo: team,
      ));
    }
    list.sort((a, b) {
      if (a.tagIndex == '#' && b.tagIndex != '#') return 1;
      if (b.tagIndex == '#' && a.tagIndex != '#') return -1;
      return a.tagIndex.compareTo(b.tagIndex);
    });
    return list;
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

  OutlineInputBorder _border() => const OutlineInputBorder(
        gapPadding: 0,
        borderSide: BorderSide(
          color: Colors.transparent,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
        var viewModel = TeamListViewModel();
        viewModel.init();
        return viewModel;
      },
      builder: (context, child) {
        final teams =
            context.watch<TeamListViewModel>().teamList.toList(growable: false);
        final filteredTeams = _filterTeams(teams);
        final suspensionList = _buildSuspensionList(filteredTeams);
        final indexBarData = widget.listConfig?.showIndexBar == false
            ? const <String>[]
            : SuspensionUtil.getTagIndexList(suspensionList)
                .where((tag) => tag != '@')
                .toList();

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            final focusScope = FocusScope.of(context);
            if (!focusScope.hasPrimaryFocus &&
                focusScope.focusedChild != null) {
              focusScope.unfocus();
            }
          },
          child: TransparentScaffold(
            backgroundColor: Colors.white,
            title: S.of(context).contactTeam,
            centerTitle: true,
            elevation: 0,
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchKeyword = value;
                      });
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
                      hintText: S.of(context).contactSearchTeamHint,
                      hintStyle:
                          TextStyle(fontSize: 14, color: '#A6ADB6'.toColor()),
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                ),
                Expanded(
                  child: suspensionList.isEmpty
                      ? const SizedBox.shrink()
                      : AZListViewContainer(
                          memberList: suspensionList,
                          isShowIndexBar: indexBarData.isNotEmpty,
                          textSize: widget.listConfig?.indexTextSize,
                          textColor: widget.listConfig?.indexTextColor,
                          divideLineColor: widget.listConfig?.divideLineColor,
                          itemBuilder: (context, index) {
                            final bean = suspensionList[index];
                            final team = bean.contactInfo;
                            return Column(
                              children: [
                                _buildItem(context, team),
                                if (index < suspensionList.length - 1)
                                  Container(
                                    height: 1,
                                    color: '#F5F8FC'.toColor(),
                                  ),
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
