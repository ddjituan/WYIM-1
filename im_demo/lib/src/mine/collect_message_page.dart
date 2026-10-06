// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/model/collect_message.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart' as ChatS;
import 'package:laicai_chat/l10n/S.dart' as DemoS;
import 'package:nim_chatkit_ui/model/sticker_attachment.dart';
import 'package:nim_chatkit_ui/model/user_card_attachment.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/widgets/chat_thumb_view.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';

class CollectMessagePage extends StatefulWidget {
  const CollectMessagePage({Key? key}) : super(key: key);

  @override
  State<CollectMessagePage> createState() => _CollectMessagePageState();
}

class _CollectedMessageEntry {
  _CollectedMessageEntry({
    required this.collection,
    required this.collectMessage,
  });

  final NIMCollection collection;
  final CollectMessage collectMessage;

  NIMMessage get message => collectMessage.nimMessage!;
}

class _CollectMessagePageState extends State<CollectMessagePage> {
  static const int _pageSize = 20;

  final ScrollController _scrollController = ScrollController();
  final List<_CollectedMessageEntry> _items = [];

  bool _loading = false;
  bool _hasMore = true;
  NIMCollection? _anchorCollection;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    unawaited(_reload());
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients || _loading || !_hasMore) {
      return;
    }
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 80) {
      unawaited(_loadMore());
    }
  }

  Future<void> _reload() async {
    setState(() {
      _items.clear();
      _anchorCollection = null;
      _hasMore = true;
    });
    await _loadMore(reset: true);
  }

  Future<void> _loadMore({bool reset = false}) async {
    if (_loading || !_hasMore) {
      return;
    }
    setState(() {
      _loading = true;
    });

    final result = await ChatMessageRepo.getCollectionList(
      direction: NIMQueryDirection.desc,
      anchorCollection: reset ? null : _anchorCollection,
      limit: _pageSize,
    );

    if (!mounted) {
      return;
    }

    if (!result.isSuccess || result.data == null) {
      setState(() {
        _loading = false;
      });
      return;
    }

    final collectionList = result.data!.collectionList ?? const [];
    final nextItems = <_CollectedMessageEntry>[];
    for (final collection in collectionList) {
      final collectMessage =
          CollectMessage.fromJsonString(collection.collectionData ?? '');
      if (collectMessage == null) {
        continue;
      }
      await collectMessage.deserializationMsg();
      if (collectMessage.nimMessage == null) {
        continue;
      }
      collectMessage.collection = collection;
      nextItems.add(
        _CollectedMessageEntry(
          collection: collection,
          collectMessage: collectMessage,
        ),
      );
    }

    setState(() {
      _items.addAll(nextItems);
      _anchorCollection =
          nextItems.isNotEmpty ? nextItems.last.collection : _anchorCollection;
      _hasMore = collectionList.length >= _pageSize;
      _loading = false;
    });
  }

  Future<void> _removeCollection(int index) async {
    final entry = _items[index];
    final confirm = await showCommonDialog(
      context: context,
      title: ChatS.S.of(context).chatMessageActionDelete,
      content: ChatS.S.of(context).chatMessageDeleteConfirm,
      navigateContent: ChatS.S.of(context).messageCancel,
      positiveContent: ChatS.S.of(context).chatMessageActionDelete,
    );
    if (confirm != true) {
      return;
    }

    final result = await ChatMessageRepo.removeCollection([entry.collection]);
    if (!mounted) {
      return;
    }
    if (!result.isSuccess) {
      ChatToast.toast(
          result.errorDetails ?? ChatS.S.of(context).chatMessageNonsupport);
      return;
    }
    setState(() {
      _items.removeAt(index);
    });
  }

  Future<void> _openMessage(_CollectedMessageEntry entry) async {
    final message = entry.message;
    final conversationId = message.conversationId;
    if (conversationId == null || conversationId.isEmpty) {
      return;
    }
    await goToChatPage(
      context,
      conversationId,
      message.conversationType ?? NIMConversationType.p2p,
      message: message,
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.bookmark_outline,
            size: 72,
            color: '#C9CDD4'.toColor(),
          ),
          const SizedBox(height: 12),
          Text(
            ChatS.S.of(context).messageSearchEmpty,
            style: TextStyle(
              color: '#8F959E'.toColor(),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview(NIMMessage message) {
    final attachment = message.attachment;
    if (message.messageType == NIMMessageType.image &&
        attachment is NIMMessageImageAttachment) {
      return ChatThumbView(
        message: message,
        radius: BorderRadius.circular(6),
        size: const Size(84, 64),
        thumbFromRemote: true,
      );
    }
    if (message.messageType == NIMMessageType.video &&
        attachment is NIMMessageVideoAttachment) {
      return Stack(
        alignment: Alignment.center,
        children: [
          ChatThumbView(
            message: message,
            radius: BorderRadius.circular(6),
            size: const Size(84, 64),
            thumbFromRemote: true,
          ),
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Colors.black54,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.play_arrow, color: Colors.white, size: 16),
          ),
        ],
      );
    }

    final userCard = UserCardAttachment.fromMessage(message);
    if (userCard != null) {
      return Container(
        width: 170,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: '#F5F8FC'.toColor(),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: '#E1E5EB'.toColor()),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomAvatar(
              avatar: userCard.avatar,
              name: userCard.name,
              width: 30,
              height: 30,
              radius: 15,
              bgCode: CustomAvatarColor.avatarColor(content: userCard.id),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    userCard.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      color: CommonColors.color_333333,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'ID: ${userCard.id}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: CommonColors.color_999999,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final sticker = StickerAttachment.fromMessage(message);
    if (sticker != null && sticker.path.isNotEmpty) {
      return SizedBox(
        width: 88,
        height: 88,
        child: Lottie.asset(
          sticker.path,
          package: 'nim_chatkit_ui',
          fit: BoxFit.contain,
          decoder: LottieComposition.decodeGZip,
        ),
      );
    }

    final brief = ChatMessageHelper.getMessageBrief(message);
    return Text(
      brief,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 14,
        color: CommonColors.color_333333,
      ),
    );
  }

  Widget _buildItem(BuildContext context, int index) {
    final entry = _items[index];
    final message = entry.message;
    return InkWell(
      onTap: () => _openMessage(entry),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomAvatar(
              avatar: entry.collectMessage.avatar,
              name: entry.collectMessage.senderName,
              width: 44,
              height: 44,
              radius: 22,
              bgCode: CustomAvatarColor.avatarColor(
                content: entry.collectMessage.senderName,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.collectMessage.senderName.isNotEmpty
                              ? entry.collectMessage.senderName
                              : entry.collectMessage.conversationName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            color: CommonColors.color_333333,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat('yyyy-MM-dd HH:mm').format(
                          DateTime.fromMillisecondsSinceEpoch(
                            message.createTime ?? 0,
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          color: CommonColors.color_cccccc,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => _removeCollection(index),
                        child: const Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: Color(0xFF999999),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.collectMessage.conversationName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: CommonColors.color_999999,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildPreview(message),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TransparentScaffold(
      title: DemoS.S.of(context).mineCollect,
      body: _items.isEmpty && _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: _items.isEmpty
                  ? ListView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.55,
                          child: _buildEmpty(),
                        ),
                      ],
                    )
                  : ListView.separated(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _items.length + (_hasMore ? 1 : 0),
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF0F1F2),
                      ),
                      itemBuilder: (context, index) {
                        if (index >= _items.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: _loading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          );
                        }
                        return _buildItem(context, index);
                      },
                    ),
            ),
    );
  }
}
