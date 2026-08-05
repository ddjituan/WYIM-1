// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/common.dart';
import 'package:flutter/foundation.dart';
import 'package:netease_common_ui/base/base_state.dart';
import 'package:nim_conversationkit_ui/conversation_kit_client.dart';
import 'package:nim_conversationkit_ui/widgets/conversation_list.dart';
import 'package:nim_conversationkit_ui/widgets/conversation_pop_menu_button.dart';
import 'package:flutter/material.dart';
import 'package:netease_common_ui/widgets/no_network_tip.dart';
import 'package:provider/provider.dart';
import 'package:common/utils/log_utils.dart';
import 'package:nim_conversationkit_ui/l10n/S.dart';

import '../view_model/conversation_view_model.dart';

class ConversationPage extends StatefulWidget {
  const ConversationPage(
      {Key? key,
      this.config,
      this.onUnreadCountChanged,
      this.topWidget,
      this.titleListenable,
      this.selectedConversationId})
      : super(key: key);

  final ValueChanged<int>? onUnreadCountChanged;
  final ConversationUIConfig? config;

  final Widget? topWidget;
  final ValueListenable<String>? titleListenable;

  /// 当前选中的会话ID（用于桌面端同步显示）
  final String? selectedConversationId;

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends BaseState<ConversationPage> {
  late ConversationTitleBarConfig _titleBarConfig;
  ConversationUIConfig get uiConfig =>
      widget.config ?? ConversationKitClient.instance.conversationUIConfig;

  @override
  void initState() {
    super.initState();
    LogUtils.instance.i('ConversationPage', 'initState');
    _titleBarConfig = uiConfig.titleBarConfig;
  }

  @override
  Widget build(BuildContext context) {
    LogUtils.instance.i('ConversationPage', 'build');
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _titleBarConfig.showTitleBar
          ? AppBar(
              centerTitle: _titleBarConfig.centerTitle,
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTitleWidget(),
                ],
              ),
              elevation: 0,
              actions: [
                // if (_titleBarConfig.showTitleBarRight2Icon)
                //   _titleBarConfig.titleBarRight2Icon ??
                //       IconButton(
                //         onPressed: () {
                //           goGlobalSearchPage(context);
                //         },
                //         icon: CommonSvgPicture.asset(
                //           'images/ic_search.svg',
                //           width: 26,
                //           height: 26,
                //           package: kPackage,
                //         ),
                //       ),
                if (_titleBarConfig.showTitleBarRightIcon)
                  _titleBarConfig.titleBarRightIcon ??
                      ConversationPopMenuButton()
              ],
            )
          : null,
      body: ChangeNotifierProvider(
        create: (context) => ConversationViewModel(
            widget.onUnreadCountChanged,
            uiConfig.itemConfig.conversationComparator,
            uiConfig.itemConfig.prioritySessionIds),
        builder: (context, child) {
          Global.conversationViewModel =
              Provider.of<ConversationViewModel>(context);
          return Column(
            children: [
              if (widget.topWidget != null) widget.topWidget!,
              if (!hasNetWork) NoNetWorkTip(),
              Expanded(
                child: ConversationList(
                  config: uiConfig.itemConfig,
                  onUnreadCountChanged: widget.onUnreadCountChanged,
                ),
              )
            ],
          );
        },
      ),
    );
  }

  Widget _buildTitleWidget() {
    final style = TextStyle(
        fontSize: 20,
        color: _titleBarConfig.titleBarTitleColor,
        fontWeight: FontWeight.bold);
    final listenable = widget.titleListenable;
    if (listenable == null) {
      return Text(S.of(context).recentTitle, style: style);
    }
    return ValueListenableBuilder<String>(
      valueListenable: listenable,
      builder: (context, value, _) => Text(value, style: style),
    );
  }
}
