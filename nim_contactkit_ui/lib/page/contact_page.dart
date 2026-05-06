// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_contactkit_ui/contact_kit_client.dart';
import 'package:nim_contactkit_ui/page/contact_kit_contact_page.dart';
import 'package:nim_conversationkit_ui/widgets/conversation_pop_menu_button.dart';

import '../l10n/S.dart';

class ContactPage extends StatefulWidget {
  const ContactPage(
      {Key? key,
      this.config,
      this.onDesktopCategorySelect,
      this.desktopSelectedCategoryIndex})
      : super(key: key);

  final ContactUIConfig? config;

  /// 桌面端分类选择回调
  final Function(int)? onDesktopCategorySelect;

  /// 桌面端当前选中的分类索引
  final int? desktopSelectedCategoryIndex;

  @override
  State<StatefulWidget> createState() => _ContactState();
}

class _ContactState extends State<ContactPage> {
  ContactUIConfig get uiConfig =>
      widget.config ?? ContactKitClient.instance.contactUIConfig;

  ContactTitleBarConfig get _titleBarConfig => uiConfig.contactTitleBarConfig;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = NavigationHelper.isDesktop;
    if (!isDesktop) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: _titleBarConfig.showTitleBar
            ? AppBar(
                title: Text(
                  _titleBarConfig.title ?? S.of(context).contactTitle,
                  style: TextStyle(
                      fontSize: 20,
                      color: _titleBarConfig.titleColor,
                      fontWeight: FontWeight.bold),
                ),
                centerTitle: _titleBarConfig.centerTitle,
                actions: [
                  if (_titleBarConfig.showTitleBarRightIcon)
                    _titleBarConfig.titleBarRightIcon ??
                        const ConversationPopMenuButton(),
                ],
                elevation: 0,
              )
            : null,
        body: ContactKitContactPage(
          config: uiConfig,
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFEFF1F4),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 320,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                right: BorderSide(color: Color(0xFFE4E6EB), width: 1),
              ),
            ),
            child: Scaffold(
              appBar: AppBar(
                elevation: 1,
                centerTitle: false,
                title: Text(
                  _titleBarConfig.title ?? S.of(context).contactTitle,
                  style: TextStyle(
                    fontSize: 18,
                    color: _titleBarConfig.titleColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                actions: [
                  ConversationPopMenuButton(),
                ],
              ),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ContactKitContactPage(
                      config: uiConfig,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Container(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
