import 'package:common/common.dart';
// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../chat_kit_client.dart';
import 'emoji/emoji.dart';

class StickerPack {
  final String name;
  final String path;
  final int count;
  final String cover;

  StickerPack(
      {required this.name,
      required this.path,
      required this.count,
      required this.cover});
}

class EmojiPanel extends StatefulWidget {
  const EmojiPanel(
      {Key? key,
      required this.onEmojiSelected,
      this.onStickerSelected,
      required this.onEmojiSendClick,
      required this.onEmojiDelete,
      this.showSendButton = true,
      this.compact = false})
      : super(key: key);

  final ValueChanged<String> onEmojiSelected;
  final void Function(String path, String name)? onStickerSelected;
  final Function() onEmojiDelete;
  final Function() onEmojiSendClick;
  final bool showSendButton;
  final bool compact;

  static final List<StickerPack> stickerPacks = [
    StickerPack(
        name: 'Buuny',
        path: 'images/Buuny',
        count: 27,
        cover: 'images/Buuny/1.tgs'),
    StickerPack(
        name: 'Duck',
        path: 'images/Duck',
        count: 40,
        cover: 'images/Duck/1.tgs'),
    StickerPack(
        name: 'Hot Cherry',
        path: 'images/Hot Cherry',
        count: 34,
        cover: 'images/Hot Cherry/1.tgs'),
  ];

  @override
  State<StatefulWidget> createState() => _EmojiPanelState();
}

class _EmojiPanelState extends State<EmojiPanel> {
  static const int _columns = 7;

  late final PageController _pageController;
  final ScrollController _emojiScrollController = ScrollController();
  final ScrollController _stickerScrollController = ScrollController();
  int _currentPage = 0;
  int _selectedCategoryIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _emojiScrollController.dispose();
    _stickerScrollController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTabBar(),
        const Divider(
          height: 1,
          color: Colors.black26,
        ),
        Expanded(
          child: _selectedCategoryIndex == 0
              ? _buildEmojiPanel()
              : _buildStickerPanel(
                  EmojiPanel.stickerPacks[_selectedCategoryIndex - 1]),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildTabItem(
              index: 0,
              icon: CommonImage.asset(
                'emoji/default/emoji_00.png',
                package: kPackage,
                height: 30,
                width: 30,
              ),
            ),
            ...List.generate(EmojiPanel.stickerPacks.length, (index) {
              return _buildTabItem(
                index: index + 1,
                icon: Lottie.asset(
                  EmojiPanel.stickerPacks[index].cover,
                  package: kPackage,
                  height: 30,
                  width: 30,
                  animate: false,
                  decoder: LottieComposition.decodeGZip,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem({required int index, required Widget icon}) {
    final bool isSelected = _selectedCategoryIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategoryIndex = index;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final controller =
              index == 0 ? _emojiScrollController : _stickerScrollController;
          if (controller.hasClients) {
            controller.jumpTo(0);
          }
        });
      },
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          color: isSelected ? const Color(0xffe9e5e2) : Colors.transparent,
        ),
        alignment: Alignment.center,
        height: 36,
        width: 36,
        child: icon,
      ),
    );
  }

  Widget _buildEmojiPanel() {
    final int rowCount = widget.compact ? 5 : 3;
    final int totalSlotsPerPage = rowCount * _columns;

    final List<Widget> pages = [];
    pages.add(EmojiPage(
      start: 0,
      end: emojiData.length,
      emojiTap: widget.onEmojiSelected,
      deleteTap: widget.onEmojiDelete,
      rowCount: rowCount,
      topPadding: widget.compact ? 8 : 12,
      bottomPadding: widget.compact ? 8 : 0,
      mainAxisSpacing: widget.compact ? 8 : 0,
      crossAxisSpacing: widget.compact ? 8 : 0,
      totalSlotsPerPage: totalSlotsPerPage,
      scrollController: _emojiScrollController,
    ));

    return PageView(
      controller: _pageController,
      children: pages,
      allowImplicitScrolling: true,
      onPageChanged: (index) {
        if (_currentPage != index) {
          setState(() {
            _currentPage = index;
          });
        }
      },
    );
  }

  Widget _buildStickerPanel(StickerPack pack) {
    return GridView.builder(
      padding: const EdgeInsets.all(10),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1,
      ),
      controller: _stickerScrollController,
      itemCount: pack.count,
      itemBuilder: (context, index) {
        final String path = '${pack.path}/${index + 1}.tgs';
        return GestureDetector(
          onTap: () {
            if (widget.onStickerSelected != null) {
              widget.onStickerSelected!(path, pack.name);
            } else {
              widget.onEmojiSelected(path);
            }
          },
          child: Lottie.asset(
            path,
            package: kPackage,
            animate: true,
            decoder: LottieComposition.decodeGZip,
          ),
        );
      },
    );
  }
}

class EmojiPage extends StatelessWidget {
  const EmojiPage(
      {Key? key,
      required this.start,
      required this.end,
      required this.emojiTap,
      required this.deleteTap,
      required this.rowCount,
      required this.topPadding,
      required this.bottomPadding,
      required this.mainAxisSpacing,
      required this.crossAxisSpacing,
      required this.totalSlotsPerPage,
      this.scrollController})
      : super(key: key);

  final int start;
  final int end;
  final ValueChanged<String> emojiTap;
  final Function() deleteTap;
  final int rowCount;
  final double topPadding;
  final double bottomPadding;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final int totalSlotsPerPage;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(10, topPadding, 10, bottomPadding),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final List<dynamic> pageData = emojiData.sublist(start, end);
          final List<Widget> children = pageData.map<Widget>((e) {
            final String source = e['name'] as String;
            final String tag = e['tag'] as String;
            return InkWell(
              onTap: () {
                emojiTap(tag);
              },
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.transparent,
                  ),
                ),
                alignment: Alignment.center,
                height: 55,
                width: 55,
                child: CommonImage.asset(
                  source,
                  package: kPackage,
                  height: 55,
                  width: 55,
                ),
              ),
            );
          }).toList();

          final int emojiSlots = math.max(totalSlotsPerPage - 1, 0);
          while (children.length < emojiSlots) {
            children.add(const SizedBox.shrink());
          }

          return GridView.count(
            crossAxisCount: _EmojiPanelState._columns,
            childAspectRatio: 1.1,
            mainAxisSpacing: mainAxisSpacing,
            crossAxisSpacing: crossAxisSpacing,
            controller: scrollController,
            physics: const BouncingScrollPhysics(),
            children: children,
          );
        },
      ),
    );
  }
}
