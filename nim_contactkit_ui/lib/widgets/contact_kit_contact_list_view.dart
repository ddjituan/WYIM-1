import 'package:common/common.dart';
// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:azlistview_plus/azlistview_plus.dart';
import 'package:common/user_type.dart';
import 'package:common/widgets/member_level_name.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:intl/intl.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:common/avatar.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/radio_button.dart';
import 'package:nim_chatkit/im_kit_config_center.dart';
import 'package:nim_chatkit/manager/ai_user_manager.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit_ui/helper/desktop_navigation_helper.dart';
import 'package:nim_chatkit_ui/helper/display_name_extensions.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_contactkit_ui/widgets/az_lsit_view_container.dart';
import 'package:nim_core_v2/nim_core.dart';

import '../contact_kit_client.dart';
import '../l10n/S.dart';
import '../page/contact_kit_detail_page.dart';

class ContactListView extends StatefulWidget {
  final List<ContactInfo> contactList;
  final bool isCanSelectMemberItem;

  /// 通讯录及好友选择界面都使用了该组件，这里config不再读取全局配置，
  /// 自定义配置请以入参形式传入。
  final ContactUIConfig? config;

  final List<ContactInfo>? selectedUser;

  /// 选择回调
  final ContactItemSelect? onSelectedMemberItemChange;

  /// 顶部列表
  final List<TopListItem>? topList;

  /// 顶部列表项构造器
  final TopListItemBuilder? topListItemBuilder;

  final IsSelectable? isSelectable;

  const ContactListView(
      {Key? key,
      required this.contactList,
      this.config,
      this.isCanSelectMemberItem = false,
      this.onSelectedMemberItemChange,
      this.topList,
      this.topListItemBuilder,
      this.selectedUser,
      this.isSelectable})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => ContactListViewState();
}

class ContactListViewState extends State<ContactListView> {
  ContactListConfig? get listConfig => widget.config?.contactListConfig;

  final avatarSize = 45.0;

  String offlineText(String? birthday) {
    final time = int.tryParse(birthday ?? '0') ?? 0;
    if (time == 0) {
      return S.of(context).contactUserOffline;
    }
    final dateFormtter = DateFormat("yyyy-MM-dd HH:mm");
    final dateTime = DateTime.fromMillisecondsSinceEpoch(time * 1000);
    final formatted = dateFormtter.format(dateTime);
    return S.of(context).contactLastOnline(formatted);
  }

  Widget _buildItem(BuildContext context, ContactInfo contact, bool select) {
    List<Widget> item = [];
    if (widget.config != null && widget.config!.contactItemBuilder != null) {
      item.add(widget.config!.contactItemBuilder!(contact));
    } else {
      final bool isAIUser =
          AIUserManager.instance.isAIUser(contact.user.accountId);
      final bool onlineStatusEnabled = IMKitConfigCenter.enableOnlineStatus &&
          !widget.isCanSelectMemberItem &&
          !isAIUser;
      bool isNormalAccount =
          (getIt<IMLoginService>().userInfo?.gender ?? CustomUserType.normal) ==
              CustomUserType.normal;
      final bool showOnlineIndicator =
          onlineStatusEnabled && contact.isOnline == true && !isNormalAccount;

      String? statusLabel;
      Color statusColor = Theme.of(context).primaryColor;
      if (onlineStatusEnabled) {
        final bool isOnline = contact.isOnline == true;
        statusLabel = isOnline
            ? S.of(context).contactUserOnline
            : offlineText(contact.user.birthday);
        if (isNormalAccount) {
          statusLabel = null;
        }
        if (!isOnline) {
          statusColor = const Color(0xFF999999);
        }
      }

      item.addAll([
        Stack(
          children: [
            CustomAvatar(
              avatar: contact.user.avatar,
              name: contact.getVisibleName(needAlias: true),
              width: avatarSize,
              height: avatarSize,
              bgCode: CustomAvatarColor.avatarColor(
                  content: contact.user.accountId),
              radius: avatarSize / 2,
            ),
            if (showOnlineIndicator)
              Positioned(
                bottom: 1,
                right: 2,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: '#84ED85'.toColor(),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              )
          ],
        ),
        Expanded(
          child: Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MemberLevelName(
                  name: contact.getVisibleName(),
                  accountId: contact.user.accountId,
                  level: contact.user.mobile,
                  showLevelLabel: false,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: listConfig?.nameTextSize ?? 16,
                      fontWeight: FontWeight.bold,
                      color: listConfig?.nameTextColor ??
                          CommonColors.color_333333),
                ),
                if (statusLabel != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    statusLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: statusColor),
                  ),
                ]
              ],
            ),
          ),
        )
      ]);
    }
    return Container(
      padding: const EdgeInsets.only(left: 20, top: 8, bottom: 8),
      child: Row(
        children: [
          if (listConfig?.showSelector ?? widget.isCanSelectMemberItem)
            Container(
              margin: const EdgeInsets.only(right: 10),
              // 选择框
              child: CheckBoxButton(
                isChecked: widget.selectedUser?.contains(contact) == true,
                clickable: false,
              ),
            ),
          ...item
        ],
      ),
    );
  }

  Widget _buildTop(BuildContext context, TopListItem top, int index) {
    return Container(
      padding: const EdgeInsets.only(left: 20, top: 16, right: 20),
      child: InkWell(
        onTap: () {
          bool handle = false;
          if (widget.config?.topEntranceClick != null) {
            handle = widget.config!.topEntranceClick!(index, top);
          }
          if (top.onTap != null && !handle) {
            top.onTap!();
          }
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            top.icon,
            Container(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 12),
              child: Text(
                top.name,
                style: TextStyle(
                    fontSize: listConfig?.nameTextSize ?? 14,
                    color:
                        listConfig?.nameTextColor ?? CommonColors.color_333333),
              ),
            ),
            Expanded(child: Container()),
            if (top.tips != null)
              Container(
                padding: EdgeInsets.all(4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  top.tips!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: Colors.white),
                ),
              ),
            CommonSvgPicture.asset(
              'images/ic_right_arrow.svg',
              package: kPackage,
              height: 16,
              width: 16,
            )
          ],
        ),
      ),
    );
  }

  List<ISuspensionBeanImpl> _getSusList(List<ContactInfo> contactList) {
    List<ISuspensionBeanImpl> susList = List.empty(growable: true);
    for (var contact in contactList) {
      final name = contact.getName();
      String tag = PinyinHelper.getPinyinE(name).substring(0, 1).toUpperCase();
      if (RegExp('[A-Z]').hasMatch(tag)) {
        susList.add(ISuspensionBeanImpl(tagIndex: tag, contactInfo: contact));
      } else {
        susList.add(ISuspensionBeanImpl(tagIndex: '#', contactInfo: contact));
      }
    }
    susList.sort((a, b) {
      if (a.tagIndex == '#' && b.tagIndex != '#') return 1;
      if (b.tagIndex == '#' && a.tagIndex != '#') return -1;
      return a.tagIndex.compareTo(b.tagIndex);
    });
    return susList;
  }

  @override
  Widget build(BuildContext context) {
    final items = _getSusList(widget.contactList);
    final hasNoFriend = items.isEmpty;
    final topList = widget.topList ?? widget.config?.headerData;
    if (widget.config?.showHeader == true && topList?.isNotEmpty == true) {
      final topItems = topList!
          .map((e) => ISuspensionBeanImpl(tagIndex: '@', contactInfo: e))
          .toList();
      items.insertAll(0, topItems);
    }
    final topListItemBuilder =
        widget.topListItemBuilder ?? widget.config?.topListItemBuilder;

    if (hasNoFriend) {
      final emptyImpl = ISuspensionBeanImpl(tagIndex: '@', contactInfo: null);
      items.add(emptyImpl);
    }

    final selectable = listConfig?.showSelector ?? widget.isCanSelectMemberItem;

    final onSelectedMemberItemChange =
        widget.onSelectedMemberItemChange ?? widget.config?.contactItemSelect;

    return AZListViewContainer(
        memberList: items,
        isShowIndexBar: listConfig?.showIndexBar ?? true,
        divideLineColor: listConfig?.divideLineColor,
        textSize: listConfig?.indexTextSize,
        textColor: listConfig?.indexTextColor ?? '#B3B7BC'.toColor(),
        itemBuilder: (context, index) {
          final showItem = items[index].contactInfo;
          if (showItem is TopListItem) {
            if (topListItemBuilder != null) {
              final customTop = topListItemBuilder(showItem);
              if (customTop != null) {
                return customTop;
              }
            }
            return Column(
              children: [
                _buildTop(context, showItem, index),
                if (index == topList!.length - 1)
                  Container(
                    margin: const EdgeInsets.only(top: 16),
                    height: 6,
                    color: '#EFF1F4'.toColor(),
                  )
              ],
            );
          } else {
            if (hasNoFriend && showItem == null) {
              return Column(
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
                ],
              );
            }
            return InkWell(
              onTap: () async {
                if (selectable) {
                  final selectedId = (showItem as ContactInfo).user.accountId;
                  final isChecked =
                      widget.selectedUser?.contains(showItem) != true;
                  if (isChecked &&
                      widget.selectedUser != null &&
                      widget.isSelectable?.call(selectedId!) == false) {
                    return;
                  }
                  if (onSelectedMemberItemChange != null) {
                    onSelectedMemberItemChange(isChecked, showItem);
                  }
                  setState(() {});
                  return;
                }
                bool handle = false;
                if (widget.config?.contactItemClick != null) {
                  handle = widget.config!.contactItemClick!(index, showItem);
                }
                if (!handle) {
                  final accId = showItem.user.accountId;
                  if (accId != null) {
                    final conversationId = ChatKitUtils.conversationId(
                        accId, NIMConversationType.p2p);
                    if (NavigationHelper.isDesktop) {
                      final registry = DesktopNavigatorRegistry.instance;
                      if (registry.navigator != null) {
                        await registry.navigateToChat(
                          userID: accId,
                          conversationId: conversationId,
                          conversationType: NIMConversationType.p2p,
                        );
                        return;
                      }
                    }
                    if (conversationId != null) {
                      goToChatPage(
                          context, conversationId, NIMConversationType.p2p);
                      return;
                    }
                    await NavigationHelper.pushPage(
                      context,
                      (_) => ContactKitDetailPage(accId: accId),
                    );
                    return;
                  }
                }
              },
              child: _buildItem(context, showItem, selectable),
            );
          }
        });
  }
}

class TopListItem {
  final String name;
  final Widget icon;
  final Function()? onTap;
  final String? tips;

  TopListItem({required this.name, required this.icon, this.onTap, this.tips});
}

typedef IsSelectable = bool Function(String account);
