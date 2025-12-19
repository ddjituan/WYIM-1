// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:math';

import 'package:azlistview_plus/azlistview_plus.dart';
import 'package:flutter/material.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

/// Team oriented variant of the AZ list wrapper used in the contact kit.
class TeamAZListViewContainer extends StatefulWidget {
  const TeamAZListViewContainer({
    Key? key,
    required this.memberList,
    required this.itemBuilder,
    this.susItemBuilder,
    this.isShowIndexBar = true,
    this.textSize,
    this.textColor,
    this.divideLineColor,
    this.onEndReached,
    this.endReachedThreshold = 24,
    this.physics,
    this.padding,
    this.itemScrollController,
    this.itemPositionsListener,
    this.indexHintBuilder,
    this.indexBarData,
    this.indexBarWidth = kIndexBarWidth,
    this.indexBarHeight,
    this.indexBarItemHeight = kIndexBarItemHeight,
    this.indexBarAlignment = Alignment.centerRight,
    this.indexBarMargin,
    this.indexBarOptions = const IndexBarOptions(),
  }) : super(key: key);

  final List<ISuspensionBean> memberList;
  final IndexedWidgetBuilder itemBuilder;
  final IndexedWidgetBuilder? susItemBuilder;
  final bool isShowIndexBar;
  final double? textSize;
  final Color? textColor;
  final Color? divideLineColor;
  final VoidCallback? onEndReached;
  final double endReachedThreshold;
  final ScrollPhysics? physics;
  final EdgeInsets? padding;
  final ItemScrollController? itemScrollController;
  final ItemPositionsListener? itemPositionsListener;
  final IndexHintBuilder? indexHintBuilder;
  final List<String>? indexBarData;
  final double indexBarWidth;
  final double? indexBarHeight;
  final double indexBarItemHeight;
  final AlignmentGeometry indexBarAlignment;
  final EdgeInsetsGeometry? indexBarMargin;
  final IndexBarOptions indexBarOptions;

  @override
  State<TeamAZListViewContainer> createState() =>
      _TeamAZListViewContainerState();
}

class _TeamAZListViewContainerState extends State<TeamAZListViewContainer> {
  late List<ISuspensionBean> _suspensionList;
  late ItemPositionsListener _positionsListener;
  bool _hasTriggeredEnd = false;

  @override
  void initState() {
    super.initState();
    _suspensionList = _applySuspensionStatus(widget.memberList);
    _positionsListener =
        widget.itemPositionsListener ?? ItemPositionsListener.create();
  }

  @override
  void didUpdateWidget(covariant TeamAZListViewContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.memberList, widget.memberList)) {
      _suspensionList = _applySuspensionStatus(widget.memberList);
    }
    _hasTriggeredEnd = false;
  }

  List<ISuspensionBean> _applySuspensionStatus(List<ISuspensionBean> source) {
    final list = List<ISuspensionBean>.from(source);
    for (var i = 0; i < list.length; i++) {
      final current = list[i];
      if (i == 0) {
        current.isShowSuspension = true;
        continue;
      }
      final previous = list[i - 1];
      current.isShowSuspension =
          current.getSuspensionTag() != previous.getSuspensionTag();
    }
    return list;
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (widget.onEndReached == null) {
      return false;
    }

    final metrics = notification.metrics;
    if (metrics.maxScrollExtent <= 0) {
      _hasTriggeredEnd = false;
      return false;
    }

    final threshold = metrics.maxScrollExtent - widget.endReachedThreshold;
    final shouldTrigger = metrics.pixels >= threshold;
    if (shouldTrigger && !_hasTriggeredEnd) {
      _hasTriggeredEnd = true;
      widget.onEndReached!.call();
    } else if (!shouldTrigger) {
      _hasTriggeredEnd = false;
    }

    return false;
  }

  Widget _buildDefaultSuspensionItem(BuildContext context, int index) {
    final bean = _suspensionList[index];
    final tag = bean.getSuspensionTag();
    if (tag == '@') {
      return const SizedBox.shrink();
    }

    return Container(
      height: 40,
      padding: const EdgeInsets.only(left: 20, top: 12, right: 20),
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tag,
            style: TextStyle(
              fontSize: widget.textSize ?? 14,
              color: widget.textColor ?? Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 1,
            color: widget.divideLineColor ?? const Color(0xFFDBE0E8),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final indexData = widget.indexBarData ??
        (widget.isShowIndexBar
            ? SuspensionUtil.getTagIndexList(_suspensionList)
                .where((tag) => tag != '@')
                .toList()
            : const <String>[]);

    return NotificationListener<ScrollNotification>(
      onNotification: _handleScrollNotification,
      child: TeamAzListView(
        data: _suspensionList,
        itemCount: _suspensionList.length,
        itemBuilder: widget.itemBuilder,
        itemScrollController: widget.itemScrollController,
        itemPositionsListener: _positionsListener,
        physics: widget.physics,
        padding: widget.padding,
        susItemBuilder: widget.susItemBuilder ?? _buildDefaultSuspensionItem,
        indexHintBuilder: widget.indexHintBuilder,
        indexBarData: indexData,
        indexBarWidth: widget.indexBarWidth,
        indexBarHeight: widget.indexBarHeight,
        indexBarItemHeight: widget.indexBarItemHeight,
        indexBarAlignment: widget.indexBarAlignment,
        indexBarMargin: widget.indexBarMargin,
        indexBarOptions: widget.indexBarOptions,
      ),
    );
  }
}

class TeamAzListView extends StatefulWidget {
  const TeamAzListView({
    Key? key,
    required this.data,
    required this.itemCount,
    required this.itemBuilder,
    this.itemScrollController,
    this.itemPositionsListener,
    this.physics,
    this.padding,
    this.susItemBuilder,
    this.susItemHeight = kSusItemHeight,
    this.susPosition,
    this.indexHintBuilder,
    this.indexBarData = kIndexBarData,
    this.indexBarWidth = kIndexBarWidth,
    this.indexBarHeight,
    this.indexBarItemHeight = kIndexBarItemHeight,
    this.indexBarAlignment = Alignment.centerRight,
    this.indexBarMargin,
    this.indexBarOptions = const IndexBarOptions(),
  }) : super(key: key);

  final List<ISuspensionBean> data;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final ItemScrollController? itemScrollController;
  final ItemPositionsListener? itemPositionsListener;
  final ScrollPhysics? physics;
  final EdgeInsets? padding;
  final IndexedWidgetBuilder? susItemBuilder;
  final double susItemHeight;
  final Offset? susPosition;
  final IndexHintBuilder? indexHintBuilder;
  final List<String> indexBarData;
  final double indexBarWidth;
  final double? indexBarHeight;
  final double indexBarItemHeight;
  final AlignmentGeometry indexBarAlignment;
  final EdgeInsetsGeometry? indexBarMargin;
  final IndexBarOptions indexBarOptions;

  @override
  State<TeamAzListView> createState() => _TeamAzListViewState();
}

class _TeamAzListViewState extends State<TeamAzListView> {
  late ItemScrollController _itemScrollController;
  late ItemPositionsListener _itemPositionsListener;
  final IndexBarDragListener _dragListener = IndexBarDragListener.create();
  final IndexBarController _indexBarController = IndexBarController();
  final PageStorageBucket _pageStorageBucket = PageStorageBucket();
  String _currentTag = '';

  @override
  void initState() {
    super.initState();
    _itemScrollController =
        widget.itemScrollController ?? ItemScrollController();
    _itemPositionsListener =
        widget.itemPositionsListener ?? ItemPositionsListener.create();
    _dragListener.dragDetails.addListener(_handleDragUpdate);
    if (widget.indexBarOptions.selectItemDecoration != null) {
      _itemPositionsListener.itemPositions.addListener(_handlePositionChange);
    }
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _syncIndexBarFromPositions());
  }

  @override
  void dispose() {
    _dragListener.dragDetails.removeListener(_handleDragUpdate);
    if (widget.indexBarOptions.selectItemDecoration != null) {
      _itemPositionsListener.itemPositions
          .removeListener(_handlePositionChange);
    }
    super.dispose();
  }

  void _handleDragUpdate() {
    final details = _dragListener.dragDetails.value;
    final tag = details.tag;
    if (tag == null) {
      return;
    }
    if (details.action == IndexBarDragDetails.actionDown ||
        details.action == IndexBarDragDetails.actionUpdate) {
      _updateIndexBarTag(tag);
      _scrollToTag(tag);
    }
  }

  void _handlePositionChange() {
    final positions = _itemPositionsListener.itemPositions.value;
    if (positions.isEmpty) {
      return;
    }
    final firstVisible = positions
        .where((position) => position.itemTrailingEdge > 0)
        .reduce((min, position) =>
            position.itemTrailingEdge < min.itemTrailingEdge ? position : min);
    final tag = widget.data[firstVisible.index].getSuspensionTag();
    _updateIndexBarTag(tag);
  }

  void _scrollToTag(String tag) {
    final index = _findIndexByTag(tag);
    if (index != -1 && !_contentFitsViewport()) {
      _itemScrollController.jumpTo(index: index);
    }
  }

  void _syncIndexBarFromPositions() {
    final positions = _itemPositionsListener.itemPositions.value;
    if (positions.isEmpty) {
      return;
    }
    final firstVisible = positions
        .where((position) => position.itemTrailingEdge > 0)
        .reduce((min, position) =>
            position.itemTrailingEdge < min.itemTrailingEdge ? position : min);
    final tag = widget.data[firstVisible.index].getSuspensionTag();
    _updateIndexBarTag(tag);
  }

  void _updateIndexBarTag(String tag) {
    if (tag == _currentTag) {
      return;
    }
    _currentTag = tag;
    _indexBarController.updateTagIndex(tag);
  }

  bool _contentFitsViewport() {
    final positions = _itemPositionsListener.itemPositions.value;
    if (positions.isEmpty) {
      return false;
    }
    final minLeading =
        positions.map((position) => position.itemLeadingEdge).reduce(min);
    final maxTrailing =
        positions.map((position) => position.itemTrailingEdge).reduce(max);
    return minLeading >= 0 && maxTrailing <= 1.0;
  }

  int _findIndexByTag(String tag) {
    for (var i = 0; i < widget.itemCount; i++) {
      if (widget.data[i].getSuspensionTag() == tag) {
        return i;
      }
    }
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    return PageStorage(
      bucket: _pageStorageBucket,
      child: Stack(
        children: [
          SuspensionView(
            data: widget.data,
            itemCount: widget.itemCount,
            itemBuilder: widget.itemBuilder,
            itemScrollController: _itemScrollController,
            itemPositionsListener: _itemPositionsListener,
            susItemBuilder: widget.susItemBuilder,
            susItemHeight: widget.susItemHeight,
            susPosition: widget.susPosition,
            padding: widget.padding,
            physics: widget.physics,
          ),
          Align(
            alignment: widget.indexBarAlignment,
            child: IndexBar(
              data: widget.indexBarData,
              width: widget.indexBarWidth,
              height: widget.indexBarHeight,
              itemHeight: widget.indexBarItemHeight,
              margin: widget.indexBarMargin,
              indexHintBuilder: widget.indexHintBuilder,
              indexBarDragListener: _dragListener,
              options: widget.indexBarOptions,
              controller: _indexBarController,
            ),
          ),
        ],
      ),
    );
  }
}
