// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_svg/svg.dart';
import 'package:netease_common_ui/base/base_state.dart';
import 'package:common/avatar.dart';
import 'package:common/common.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:nim_chatkit/manager/subscription_manager.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit_ui/helper/chat_navigation_cache.dart';
import 'package:nim_conversationkit_ui/conversation_kit_client.dart';
import 'package:nim_conversationkit_ui/widgets/conversation_item.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:provider/provider.dart';

import '../l10n/S.dart';
import '../model/conversation_info.dart';
import '../view_model/conversation_view_model.dart';

class ConversationList extends StatefulWidget {
  const ConversationList({
    Key? key,
    required this.onUnreadCountChanged,
    required this.config,
    this.scrollController,
  }) : super(key: key);

  final ValueChanged<int>? onUnreadCountChanged;
  final ConversationItemConfig config;
  final ScrollController? scrollController;

  @override
  State<ConversationList> createState() => _ConversationListState();
}

class _ConversationListState extends BaseState<ConversationList> {
  late final ScrollController _scrollController;
  late final bool _controllerProvided;
  // 顶部AI数字人列表高度
  final double conversationTopListHeight = 84;
  final double conversationTopItemHeight = 75;
  // 滚动监听
  void _scrollListener() {
    if (_scrollController.position.pixels >
        _scrollController.position.maxScrollExtent - 20) {
      LogUtils.instance.i('ConversationList', 'scroll reach end');
      context.read<ConversationViewModel>().queryConversationNextList();
    }
  }

  Timer? _scrollEndTimer;

  List<String> _getVisibleP2PUser() {
    List<ConversationInfo> conversationList =
        context.read<ConversationViewModel>().conversationList;
    List<NIMAIUser> aiUserList =
        context.read<ConversationViewModel>().topAIUserList;

    List<String> visibleP2PUser = [];

    if (!_scrollController.hasClients) {
      return visibleP2PUser;
    }

    double scrollOffset = _scrollController.offset;
    double viewportHeight = _scrollController.position.viewportDimension;

    // 计算可见区域
    double visibleStart = scrollOffset;
    double visibleEnd = scrollOffset + viewportHeight;

    // AI用户列表的偏移量
    double currentOffset =
        aiUserList.isNotEmpty ? conversationTopListHeight : 0;

    for (int i = 0; i < conversationList.length; i++) {
      ConversationInfo conversation = conversationList[i];

      // 计算当前会话项的位置
      double itemTop = currentOffset;
      double itemBottom = currentOffset + conversationItemHeight;

      // 检查是否在可见区域内
      bool isVisible = itemBottom > visibleStart && itemTop < visibleEnd;

      if (conversation.conversation.type == NIMConversationType.p2p &&
          isVisible) {
        visibleP2PUser.add(conversation.targetId);
      }

      currentOffset += conversationItemHeight;
    }

    return visibleP2PUser;
  }

  @override
  void initState() {
    super.initState();
    _controllerProvided = widget.scrollController != null;
    _scrollController = widget.scrollController ?? ScrollController();
    LogUtils.instance
        .i('ConversationList', 'init controllerProvided=$_controllerProvided');
    _scrollController.addListener(_scrollListener);
  }

  void _subscribeUserStatus() {
    List<String> users = _getVisibleP2PUser();
    LogUtils.instance
        .i('ConversationList', 'subscribe visible p2p users: ${users.length}');
    SubscriptionManager.instance.subscribeUserStatus(users);
  }

  @override
  void dispose() {
    _scrollEndTimer?.cancel();
    if (!_controllerProvided) {
      _scrollController
        ..removeListener(_scrollListener)
        ..dispose();
    } else {
      _scrollController.removeListener(_scrollListener);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ConversationViewModel>();
    List<ConversationInfo> conversationList = viewModel.conversationList;
    List<NIMAIUser> aiUserList = viewModel.topAIUserList;
    var indexPos = aiUserList.length > 0 ? 1 : 0;
    if (viewModel.isPinReorderEditing) {
      return _buildPinReorderBody(context, viewModel, conversationList);
    }
    return Stack(
      children: [
        SlidableAutoCloseBehavior(
          child: NotificationListener<ScrollNotification>(
            onNotification: (ScrollNotification notification) {
              // 处理不同类型的滚动通知
              if (notification is ScrollStartNotification ||
                  notification is ScrollUpdateNotification) {
                // 滚动开始或滚动中，取消之前的定时器
                _scrollEndTimer?.cancel();
              } else if (notification is ScrollEndNotification) {
                // 滚动结束，设置定时器，延迟1秒后执行操作
                _scrollEndTimer = Timer(
                    const Duration(milliseconds: 100), _subscribeUserStatus);
              }
              return false; // 不阻止通知继续传递
            },
            child: ListView.builder(
              itemCount: conversationList.length + indexPos,
              // itemExtent: conversationItemHeight,
              itemExtentBuilder: (index, options) {
                if (index == 0 && aiUserList.isNotEmpty) {
                  return conversationTopListHeight;
                }
                return conversationItemHeight;
              },
              controller: _scrollController,
              itemBuilder: (context, index) {
                if (index == 0 && aiUserList.isNotEmpty) {
                  return _buildHorizontalGrid(aiUserList);
                } else {
                  return _buildConversationListItem(
                      conversationList, index - indexPos);
                }
              },
            ),
          ),
        ),
        if (conversationList.isEmpty) // 条件判断
          Positioned.fill(
            child: Container(
              margin: EdgeInsets.only(top: 180), // 设置距离顶部的 margin
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  SizedBox(height: 0), // 这个 SizedBox 用于保持布局
                  CommonSvgPicture.asset(
                    'images/ic_search_empty.svg',
                    package: kPackage,
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 18),
                    child: Text(
                      S.of(context).conversationEmpty,
                      style: TextStyle(
                          color: CommonColors.color_b3b7bc, fontSize: 14),
                    ),
                  ),
                  Expanded(
                    child: Container(),
                    flex: 1,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // 构建置顶AI数字人列表
  Widget _buildHorizontalGrid(List<NIMAIUser> aiUserList) {
    return Container(
      height: conversationTopListHeight, // 可以根据需要调整GridView的高度
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
        SizedBox(
          height: conversationTopItemHeight, // 网格整体高度
          child: Padding(
              padding: EdgeInsets.only(top: 8, left: 12, right: 12),
              child: ListView.builder(
                  //使用ListView.builder构建，可以避免GrideView在ListView中出现高度问题
                  scrollDirection: Axis.horizontal,
                  itemCount: aiUserList.length,
                  itemBuilder: (context, gridIndex) {
                    return InkWell(
                        // 使用InkWell添加点击效果
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          // 点击事件处理
                          goToP2pChat(
                              context, aiUserList[gridIndex].accountId!);
                        },
                        child: Container(
                            width: 67,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // 图片容器
                                CustomAvatar(
                                  avatar: aiUserList[gridIndex].avatar ?? '',
                                  name: aiUserList[gridIndex].name,
                                  bgCode: CustomAvatarColor.avatarColor(
                                      content: aiUserList[gridIndex].accountId),
                                  height: 42,
                                  width: 42,
                                  radius: widget.config.avatarCornerRadius,
                                ),
                                Container(
                                  height: 6,
                                ),
                                Text(
                                  aiUserList[gridIndex].name ?? '',
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: TextStyle(
                                      color: widget.config.itemTitleColor,
                                      fontSize: 12),
                                ),
                              ],
                            )));
                  })),
        ),
        Container(
          height: 1,
          margin: EdgeInsets.only(top: 8),
          color: CommonColors.color_e9eff5,
        ),
      ]),
    );
  }

  // 构建置顶AI数字人列表
  Widget _buildConversationListItem(
      List<ConversationInfo> conversationList, int index) {
    ConversationInfo conversationInfo = conversationList[index];
    final conversationKey =
        '${conversationInfo.getConversationType()}_${conversationInfo.getConversationId()}';
    return Slidable(
      key: ValueKey('slidable_$conversationKey'),
      child: InkWell(
        child: widget.config.customItemBuilder != null
            ? widget.config.customItemBuilder!(conversationInfo, index)
            : ConversationItem(
                key: ValueKey('item_$conversationKey'),
                conversationInfo: conversationInfo,
                config: widget.config,
                index: index,
              ),
        onLongPress: () {
          final viewModel = context.read<ConversationViewModel>();
          final isDesktop =
              Platform.isWindows || Platform.isMacOS || Platform.isLinux;
          if (isDesktop &&
              conversationInfo.isStickTop() &&
              viewModel.pinnedConversationCount >= 2) {
            unawaited(viewModel.beginPinReorder());
            return;
          }
          if (widget.config.itemLongClick != null &&
              widget.config.itemLongClick!(conversationInfo, index)) {
            return;
          }
        },
        onTap: () async {
          if (widget.config.itemClick != null &&
              widget.config.itemClick!(conversationInfo, index)) {
            return;
          }
          LogUtils.instance.i('ConversationList',
              'tap item cid:${conversationInfo.getConversationId()} type:${conversationInfo.getConversationType()} unread:${conversationInfo.getUnreadCount()}');
          await preparePendingPinnedPreviewBeforeEnterChat(conversationInfo);
          ChatNavigationCache.setPendingInitialUnread(
              conversationInfo.getUnreadCount());
          goToChatPage(context, conversationInfo.getConversationId(),
              conversationInfo.getConversationType());
        },
      ),
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        children: [
          SlidableAction(
            onPressed: (context) async {
              //提前判断网络
              if (!checkNetwork()) {
                return;
              }
              final viewModel = context.read<ConversationViewModel>();
              final success = conversationInfo.isStickTop()
                  ? await viewModel.removeStick(conversationInfo)
                  : await viewModel.addStickTop(conversationInfo);
              if (!success && context.mounted) {
                ChatToast.toast(S.of(context).conversationNetworkErrorTip);
              }
            },
            backgroundColor: CommonColors.color_337eff,
            foregroundColor: Colors.white,
            padding: EdgeInsets.zero,
            label: conversationInfo.isStickTop()
                ? S.of(context).cancelStickTitle
                : S.of(context).stickTitle,
          ),
          SlidableAction(
            onPressed: (context) {
              //提前判断网络
              if (!checkNetwork()) {
                return;
              }
              context.read<ConversationViewModel>().deleteConversation(
                  conversationInfo,
                  clearMessageHistory:
                      widget.config.clearMessageWhenDeleteSession);
            },
            backgroundColor: CommonColors.color_a8abb6,
            foregroundColor: Colors.white,
            label: S.of(context).deleteTitle,
          )
        ],
      ),
    );
  }

  Widget _buildPinReorderBody(
    BuildContext context,
    ConversationViewModel viewModel,
    List<ConversationInfo> conversationList,
  ) {
    final pinned = conversationList.where((info) => info.isStickTop()).toList();
    final displayed =
        pinned.map((info) => info.getConversationId()).toList(growable: false);
    final others =
        conversationList.where((info) => !info.isStickTop()).toList();
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape):
            viewModel.cancelPinReorder,
        const SingleActivator(LogicalKeyboardKey.enter): () {
          unawaited(_commitPinReorder(context, viewModel));
        },
      },
      child: Focus(
        autofocus: true,
        child: Column(
          children: [
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE9EFF5)),
                ),
              ),
              child: Row(
                children: [
                  TextButton(
                    onPressed: viewModel.isPinReorderSaving
                        ? null
                        : viewModel.cancelPinReorder,
                    child: Text(S.of(context).cancelTitle),
                  ),
                  Expanded(
                    child: Text(
                      S.of(context).pinReorderTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: viewModel.isPinReorderSaving
                        ? null
                        : () => _commitPinReorder(context, viewModel),
                    child: Text(S.of(context).pinReorderDone),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CustomScrollView(
                controller: _scrollController,
                slivers: [
                  SliverReorderableList(
                    itemCount: pinned.length,
                    onReorder: (from, to) => viewModel.movePinnedConversation(
                      from,
                      to,
                      displayed: displayed,
                    ),
                    itemBuilder: (context, index) {
                      final info = pinned[index];
                      return Material(
                        key: ValueKey(info.getConversationId()),
                        color: Colors.white,
                        child: SizedBox(
                          height: conversationItemHeight,
                          child: Row(
                            children: [
                              Expanded(
                                child: IgnorePointer(
                                  child: widget.config.customItemBuilder != null
                                      ? widget.config.customItemBuilder!(
                                          info, index)
                                      : ConversationItem(
                                          conversationInfo: info,
                                          config: widget.config,
                                          index: index,
                                        ),
                                ),
                              ),
                              ReorderableDragStartListener(
                                enabled: !viewModel.isPinReorderSaving,
                                index: index,
                                child: const SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: Icon(Icons.drag_handle,
                                      color: Color(0xFF999999)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final info = others[index];
                        return Opacity(
                          opacity: 0.45,
                          child: IgnorePointer(
                            child: SizedBox(
                              height: conversationItemHeight,
                              child: widget.config.customItemBuilder != null
                                  ? widget.config.customItemBuilder!(
                                      info, pinned.length + index)
                                  : ConversationItem(
                                      conversationInfo: info,
                                      config: widget.config,
                                      index: pinned.length + index,
                                    ),
                            ),
                          ),
                        );
                      },
                      childCount: others.length,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _commitPinReorder(
    BuildContext context,
    ConversationViewModel viewModel,
  ) async {
    if (viewModel.isPinReorderSaving || !viewModel.isPinReorderEditing) {
      return;
    }
    final ok = await viewModel.commitPinReorder();
    if (!context.mounted) {
      return;
    }
    if (!ok && viewModel.isPinReorderEditing) {
      ChatToast.toast(S.of(context).pinReorderFailed);
    } else if (ok && viewModel.pinOrderPending) {
      ChatToast.toast(S.of(context).pinReorderPending);
    }
  }
}
