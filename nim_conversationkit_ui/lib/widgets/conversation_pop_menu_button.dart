// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/utils/toast.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:nim_chatkit/im_kit_config_center.dart';
import 'package:nim_chatkit/router/imkit_router_constants.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit_ui/helper/desktop_navigation_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_conversationkit_ui/page/add_friend_page.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:yunxin_alog/yunxin_alog.dart';

import '../conversation_kit_client.dart';
import '../l10n/S.dart';
import '../page/join_team_page.dart';
import '../page/create_team_quick_page.dart';

const String keyAddFriend = 'add_friend';

const String keyCreateAdvancedTeam = 'create_advanced_team';

const String keyJoinTeam = 'join_team';

class ConversationPopMenuButton extends StatelessWidget {
  const ConversationPopMenuButton({Key? key}) : super(key: key);

  _onMenuSelected(BuildContext context, String value) async {
    Alog.i(tag: 'ConversationKit', content: "onMenuSelected: $value");
    switch (value) {
      case keyAddFriend:
        IMLoginService loginService = getIt<IMLoginService>();
        if (loginService.userInfo?.gender != 1) {
          ChatToast.toast(S.of(context).conversationNoPermissionAddFriend);
          return;
        }
        NavigationHelper.pushPage(
          context,
          (_) => const AddFriendPage(),
        );
        break;
      case keyJoinTeam:
        NavigationHelper.pushPage(
          context,
          (_) => const JoinTeamPage(),
        );
        break;
      case keyCreateAdvancedTeam:
        IMLoginService loginService = getIt<IMLoginService>();
        if (loginService.userInfo?.gender != 1) {
          ChatToast.toast(S.of(context).teamCreateNoPermission);
          return;
        }

        final team = await NavigationHelper.pushPage<NIMTeam>(
          context,
          (_) => const CreateTeamQuickPage(),
        );
        if (team != null) {
          final map = <String, String>{
            RouterConstants.keyTeamCreatedTip:
                S.of(context).createAdvancedTeamSuccess,
          };
          ConversationIdUtil()
              .teamConversationId(team.teamId)
              .then((conversationId) {
            final conversation = conversationId.data;
            if (conversation != null) {
              ChatMessageRepo.insertLocalTipsMessageWithExt(
                conversation,
                '',
                map,
                time: team.createTime - 100,
              );
            }
          });
          Future.delayed(const Duration(milliseconds: 200), () async {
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
              return;
            }
            goToTeamChat(context, team.teamId);
          });
        }
        break;
    }
  }

  List _conversationMenu(BuildContext context) {
    return [
      {
        'image': 'images/icon_add_friend.svg',
        'name': S.of(context).addFriend,
        'value': keyAddFriend
      },
      if (IMKitConfigCenter.enableTeam) ...[
        {
          'image': 'images/icon_join_team.svg',
          'name': S.of(context).joinTeam,
          'value': keyJoinTeam
        },
        {
          'image': 'images/icon_create_advanced_team.svg',
          'name': S.of(context).createAdvancedTeam,
          'value': keyCreateAdvancedTeam
        }
      ]
    ];
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      itemBuilder: (context) {
        return _conversationMenu(context)
            .map<PopupMenuItem<String>>(
              (item) => PopupMenuItem<String>(
                child: Row(
                  children: [
                    SvgPicture.asset(
                      item['image'],
                      package: kPackage,
                      width: 14,
                      height: 14,
                    ),
                    const SizedBox(
                      width: 6,
                    ),
                    Text(
                      item['name'],
                      style: const TextStyle(
                          fontSize: 14, color: CommonColors.color_333333),
                    ),
                  ],
                ),
                value: item['value'],
              ),
            )
            .toList();
      },
      icon: SvgPicture.asset(
        'images/ic_more.svg',
        width: 26,
        height: 26,
        package: kPackage,
      ),
      offset: const Offset(0, 50),
      onSelected: (value) {
        _onMenuSelected(context, value);
      },
    );
  }
}
