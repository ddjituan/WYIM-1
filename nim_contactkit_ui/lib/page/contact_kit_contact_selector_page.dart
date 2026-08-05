// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/widgets/keepalive_wrapper.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit/repo/contact_repo.dart';
import 'package:nim_contactkit_ui/widgets/contact_kit_contact_list_view.dart';
import 'package:common/common.dart';

import '../contact_kit_client.dart';
import '../l10n/S.dart';

class ContactKitSelectorPage extends StatefulWidget {
  final int? mostSelectedCount;

  final bool? returnContact;

  final List<String>? filterUsers;

  final includeBlackList;

  final bool includeSelf;

  final bool includeAIUser;

  final bool showSelectAllButton;

  ContactKitSelectorPage(
      {Key? key,
      this.mostSelectedCount,
      this.filterUsers,
      this.returnContact,
      this.includeBlackList = false,
      this.includeAIUser = false,
      this.includeSelf = false,
      this.showSelectAllButton = false})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => _ContactSelectorState();
}

class _ContactSelectorState extends State<ContactKitSelectorPage>
    with TickerProviderStateMixin {
  List<ContactInfo> selectedUser = List.empty(growable: true);

  List<ContactInfo> contacts = [];

  TabController? _tabController;

  bool showAIPage = false;

  bool get _shouldShowSelectAll =>
      widget.showSelectAllButton && (Platform.isMacOS || Platform.isWindows);

  final TextEditingController _searchController = TextEditingController();
  String _searchKeyword = '';

  _fetchContact() {
    ContactRepo.getContactList(userCache: true).then((value) {
      final mutableContacts = List<ContactInfo>.from(value, growable: true);
      mutableContacts.removeWhere((e) {
        var result = false;
        if (widget.filterUsers != null) {
          result = result || widget.filterUsers!.contains(e.user.accountId);
        }
        if (!widget.includeBlackList) {
          result = result || e.isInBlack == true;
        }
        if (!widget.includeSelf) {
          result = result || e.user.accountId == IMKitClient.account();
        }
        return result;
      });
      if (!mounted) {
        return;
      }
      setState(() {
        contacts = mutableContacts;
      });
    });
  }

  @override
  void initState() {
    super.initState();
    _fetchContact();
    if (showAIPage) {
      _tabController = TabController(length: 2, vsync: this);
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  _addSelectedUser(ContactInfo contact) {
    setState(() {
      selectedUser.add(contact);
    });
  }

  _removeSelectedUser(ContactInfo contact) {
    setState(() {
      selectedUser.remove(contact);
    });
  }

  _onSelectedItemChange(bool isSelected, ContactInfo selectedMember) {
    if (isSelected) {
      _addSelectedUser(selectedMember);
    } else {
      _removeSelectedUser(selectedMember);
    }
  }

  bool _isSelectable(String accountId) {
    if (widget.mostSelectedCount != null &&
        selectedUser.length >= widget.mostSelectedCount!) {
      ChatToast.toast(S.of(context).contactSelectAsMost);
      return false;
    }
    return true;
  }

  List<ContactInfo> _filterContacts(List<ContactInfo> source) {
    final keyword = _searchKeyword.trim().toLowerCase();
    if (keyword.isEmpty) {
      return source;
    }

    return source.where((contact) {
      final displayName = contact.getName().toLowerCase();
      final aliasName = contact.getName(needAlias: false).toLowerCase();
      final account = contact.user.accountId?.toLowerCase() ?? '';
      return displayName.contains(keyword) ||
          aliasName.contains(keyword) ||
          account.contains(keyword);
    }).toList();
  }

  void _handleSelectAll() {
    if (contacts.isEmpty) {
      ChatToast.toast(S.of(context).contactFriendEmpty);
      return;
    }

    final existingIds =
        selectedUser.map((e) => e.user.accountId).whereType<String>().toSet();
    var candidates = contacts
        .where((contact) =>
            contact.user.accountId != null &&
            !existingIds.contains(contact.user.accountId))
        .toList();

    if (widget.mostSelectedCount != null) {
      final remaining = widget.mostSelectedCount! - selectedUser.length;
      if (remaining <= 0) {
        ChatToast.toast(S.of(context).contactSelectAsMost);
        return;
      }
      if (candidates.length > remaining) {
        candidates = candidates.take(remaining).toList();
        ChatToast.toast(S.of(context).contactSelectAsMost);
      }
    }

    if (candidates.isEmpty) {
      return;
    }

    setState(() {
      selectedUser.addAll(candidates);
    });
  }

  ///获取联系人列表
  Widget getContactListView() {
    final filteredContacts = _filterContacts(contacts);
    return filteredContacts.isNotEmpty
        ? ContactListView(
            contactList: filteredContacts,
            onSelectedMemberItemChange: _onSelectedItemChange,
            selectedUser: selectedUser,
            isSelectable: _isSelectable,
            isCanSelectMemberItem: true)
        : Column(
            children: [
              SizedBox(
                height: 170,
              ),
              CommonSvgPicture.asset(
                'images/ic_search_empty.svg',
                package: kPackage,
              ),
              const SizedBox(
                height: 18,
              ),
              Text(
                S.of(context).contactFriendEmpty,
                style: TextStyle(color: Color(0xffb3b7bc), fontSize: 14),
              ),
              Expanded(
                child: Container(),
                flex: 1,
              ),
            ],
          );
  }

  ///获取数字人列表
  Widget getAIUserList() {
    return const SizedBox();
  }

  OutlineInputBorder _border() => const OutlineInputBorder(
        gapPadding: 0,
        borderSide: BorderSide(
          color: Colors.transparent,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return TransparentScaffold(
      backgroundColor: Colors.white,
      title: S.of(context).contactUserSelector,
      centerTitle: true,
      elevation: 0,
      actions: [
        if (_shouldShowSelectAll)
          InkWell(
            onTap: _handleSelectAll,
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                '全选',
                style: TextStyle(fontSize: 16, color: '#337EFF'.toColor()),
              ),
            ),
          ),
        InkWell(
          onTap: () async {
            if (selectedUser.isEmpty) {
              ChatToast.toast(S.of(context).contactSelectEmptyTip);
              return;
            }
            if (!(await haveConnectivity())) {
              return;
            }
            Navigator.pop(
                context,
                widget.returnContact == true
                    ? selectedUser
                    : selectedUser.map((e) => e.user.accountId!).toList());
          },
          child: Container(
            alignment: Alignment.center,
            padding: EdgeInsets.only(right: 20),
            child: Text(
              S.of(context).contactSureWithCount('${selectedUser.length}'),
              style: TextStyle(fontSize: 16, color: '#337EFF'.toColor()),
            ),
          ),
        )
      ],
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          final currentFocus = FocusScope.of(context);
          if (!currentFocus.hasPrimaryFocus &&
              currentFocus.focusedChild != null) {
            currentFocus.unfocus();
          }
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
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
                  hintStyle:
                      TextStyle(fontSize: 14, color: '#A6ADB6'.toColor()),
                  prefixIcon: const Icon(Icons.search),
                ),
                textInputAction: TextInputAction.search,
              ),
            ),
            Expanded(
              flex: selectedUser.isEmpty ? 0 : 1,
              child: selectedUser.isEmpty
                  ? Container()
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: selectedUser.length,
                      padding: EdgeInsets.only(left: 20),
                      itemBuilder: (contact, index) {
                        ContactInfo member = selectedUser[index];
                        return InkWell(
                          onTap: () {
                            _removeSelectedUser(member);
                          },
                          child: Container(
                            padding: EdgeInsets.only(
                                top: 7, bottom: 9, left: 6, right: 5),
                            child: CustomAvatar(
                              height: 36,
                              width: 36,
                              avatar: member.user.avatar,
                              name: member.getName(),
                              bgCode: CustomAvatarColor.avatarColor(
                                  content: member.user.accountId!),
                            ),
                          ),
                        );
                      }),
            ),
            if (showAIPage)
              Expanded(
                flex: 1,
                child: TabBar(
                  controller: _tabController,
                  unselectedLabelColor: '#333333'.toColor(),
                  labelColor: '#337EFF'.toColor(),
                  tabs: [
                    Text(
                      S.of(context).myFriend,
                    ),
                    Text(
                      S.of(context).aiUsers,
                    )
                  ],
                ),
              ),
            Expanded(
                flex: 10,
                child: showAIPage
                    ? TabBarView(controller: _tabController, children: [
                        KeepAliveWrapper(child: getContactListView()),
                        KeepAliveWrapper(child: getAIUserList()),
                      ])
                    : getContactListView()),
          ],
        ),
      ),
    );
  }
}
