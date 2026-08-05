import 'package:common/common.dart';
// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/im_kit_config_center.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_contactkit_ui/page/contact_kit_black_list_page.dart';
import 'package:nim_contactkit_ui/page/contact_kit_verify_message_page.dart';
import 'package:nim_contactkit_ui/page/contact_kit_team_list_page.dart';
import 'package:nim_contactkit_ui/page/viewmodel/contact_viewmodel.dart';
import 'package:provider/provider.dart';

import '../contact_kit_client.dart';
import '../l10n/S.dart';
import '../widgets/contact_kit_contact_list_view.dart';

class ContactKitContactPage extends StatefulWidget {
  final ContactUIConfig? config;

  const ContactKitContactPage({Key? key, this.config}) : super(key: key);

  @override
  State<StatefulWidget> createState() => _ContactKitContactState();
}

class _ContactKitContactState extends State<ContactKitContactPage> {
  ContactUIConfig get uiConfig =>
      widget.config ?? ContactKitClient.instance.contactUIConfig;

  final TextEditingController _searchController = TextEditingController();
  String _searchKeyword = '';

  String? _getTips(BuildContext context) {
    int unreadCount = context.watch<ContactViewModel>().unReadCount;
    if (unreadCount > 99) {
      return '99+';
    } else if (unreadCount > 0) {
      return '$unreadCount';
    } else {
      return null;
    }
  }

  final avatarSize = 45.0;

  List<TopListItem> _buildDefaultTopList(BuildContext context) {
    final items = <TopListItem>[
      SearchTopListItem(),
      TopListItem(
          name: S.of(context).contactVerifyMessage,
          icon: CommonSvgPicture.asset(
            'images/ic_verify.svg',
            package: kPackage,
            height: avatarSize,
            width: avatarSize,
          ),
          onTap: () {
            NavigationHelper.pushPage(
              context,
              (_) => ContactKitSystemNotifyMessagePage(
                listConfig: uiConfig.contactListConfig,
              ),
            ).then((value) {
              context.read<ContactViewModel>().cleanSystemUnreadCount();
            });
          },
          tips: _getTips(context)),
      TopListItem(
          name: S.of(context).contactBlackList,
          icon: CommonSvgPicture.asset(
            'images/ic_black_list.svg',
            package: kPackage,
            height: avatarSize,
            width: avatarSize,
          ),
          onTap: () {
            NavigationHelper.pushPage(
              context,
              (_) => ContactKitBlackListPage(
                listConfig: uiConfig.contactListConfig,
              ),
            );
          }),
    ];

    if (IMKitConfigCenter.enableTeam) {
      items.add(
        TopListItem(
            name: S.of(context).contactTeam,
            icon: CommonSvgPicture.asset(
              'images/ic_team.svg',
              package: kPackage,
              height: avatarSize,
              width: avatarSize,
            ),
            onTap: () {
              NavigationHelper.pushPage(
                context,
                (_) => ContactKitTeamListPage(
                  listConfig: uiConfig.contactListConfig,
                ),
              );
            }),
      );
    }

    // if (IMKitClient.enableAi) {
    //   items.add(
    //     TopListItem(
    //         name: S.of(context).contactAIUserList,
    //         icon: CommonSvgPicture.asset(
    //           'images/ic_ai_user_list.svg',
    //           package: kPackage,
    //           height: 36,
    //           width: 36,
    //         ),
    //         onTap: () {
    //           Navigator.push(context, MaterialPageRoute(builder: (context) {
    //             return ContactKitAIUserListPage(
    //               listConfig: uiConfig.contactListConfig,
    //             );
    //           }));
    //         }),
    //   );
    // }

    return items;
  }

  List<ContactInfo> _filterContacts(List<ContactInfo> source) {
    final keyword = _searchKeyword.trim().toLowerCase();
    if (keyword.isEmpty) {
      return source;
    }

    return source.where((contact) {
      final primaryName = contact.getName().toLowerCase();
      final aliasName = contact.getName(needAlias: false).toLowerCase();
      final accountId = contact.user.accountId?.toLowerCase() ?? '';
      return primaryName.contains(keyword) ||
          aliasName.contains(keyword) ||
          accountId.contains(keyword);
    }).toList();
  }

  OutlineInputBorder _border() => const OutlineInputBorder(
        gapPadding: 0,
        borderSide: BorderSide(
          color: Colors.transparent,
        ),
      );

  Widget? _buildTopListItem(TopListItem item) {
    if (item is SearchTopListItem) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
            12, Platform.isMacOS || Platform.isWindows ? 8 : 0, 12, 4),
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
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            border: _border(),
            enabledBorder: _border(),
            focusedBorder: _border(),
            hintText: S.of(context).contactSearchHint,
            hintStyle: TextStyle(fontSize: 14, color: '#A6ADB6'.toColor()),
            prefixIcon: const Icon(Icons.search),
          ),
        ),
      );
    }

    return widget.config?.topListItemBuilder?.call(item);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ContactViewModel(),
      builder: (context, child) {
        final viewModel = context.watch<ContactViewModel>();
        final contacts = viewModel.contacts
            .where((element) => element.isInBlack != true)
            .toList(growable: false);
        final filteredContacts = _filterContacts(contacts);
        final usingDefaultTopList = uiConfig.headerData == null;
        final topList = usingDefaultTopList
            ? _buildDefaultTopList(context)
            : uiConfig.headerData;

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            final currentFocus = FocusScope.of(context);
            if (!currentFocus.hasPrimaryFocus &&
                currentFocus.focusedChild != null) {
              currentFocus.unfocus();
            }
          },
          child: ContactListView(
            contactList: filteredContacts,
            config: uiConfig,
            topList: topList,
            topListItemBuilder: usingDefaultTopList ? _buildTopListItem : null,
          ),
        );
      },
    );
  }
}

class SearchTopListItem extends TopListItem {
  SearchTopListItem() : super(name: '', icon: const SizedBox.shrink());
}
