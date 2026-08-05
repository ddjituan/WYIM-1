import 'package:common/common.dart';
// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:collection';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:intl/intl.dart';
import 'package:netease_common_ui/base/base_state.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_core_v2/nim_core.dart';

import '../../chat_kit_client.dart';
import '../../helper/chat_navigation_helper.dart';
import '../../helper/chat_message_helper.dart';
import '../../l10n/S.dart';
import '../../media/desktop/desktop_video_viewer.dart';
import '../../media/video.dart';
import '../../view_model/chat_view_model.dart';
import '../chat_kit_message_list/widgets/chat_thumb_view.dart';
import 'chat_history_locate_menu.dart';
import 'package:provider/provider.dart';

class ChatHistoryVideoMessagePage extends StatefulWidget {
  final String conversationId;
  final NIMConversationType conversationType;
  final bool isEmbedded;
  final void Function(NIMMessage)? onLocateMessage;
  final VoidCallback? onClose;

  const ChatHistoryVideoMessagePage({
    Key? key,
    required this.conversationId,
    required this.conversationType,
    this.isEmbedded = false,
    this.onLocateMessage,
    this.onClose,
  }) : super(key: key);

  @override
  State<StatefulWidget> createState() => ChatHistoryVideoMessagePageState();
}

class ChatHistoryVideoMessagePageState
    extends BaseState<ChatHistoryVideoMessagePage> {
  final ScrollController _scrollController = ScrollController();
  final List<NIMMessage> _historyMessages = [];
  final Set<String> _downloadingMessageKeys = <String>{};
  String _pageToken = '';
  bool _isLoading = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadMoreOld(initial: true);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMoreOld({bool initial = false}) async {
    if (_isLoading || !_hasMore) return;
    setState(() {
      _isLoading = true;
    });

    NIMMessageSearchExParams params = NIMMessageSearchExParams(
      conversationId: widget.conversationId,
      messageTypes: const [NIMMessageType.video],
      direction: NIMSearchDirection.V2NIM_SEARCH_DIRECTION_BACKWARD,
      pageToken: _pageToken,
    );

    if ((await IMKitClient.enableCloudMessageSearch) && !checkNetwork()) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    final result = await ChatMessageRepo.searchMessageEx(params);
    if (result.isSuccess && result.data != null) {
      final items = result.data!.items ?? [];
      for (var item in items) {
        if (item.conversationId == widget.conversationId) {
          _historyMessages.addAll(item.messages ?? []);
        }
      }
      _hasMore = result.data!.hasMore;
      _pageToken = result.data!.nextPageToken ?? '';
    } else {
      _hasMore = false;
    }

    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final content = RefreshIndicator(
      onRefresh: () => _loadMoreOld(initial: false),
      child: _buildList(),
    );
    if (widget.isEmbedded) {
      return content;
    }
    return TransparentScaffold(
      title: S.of(context).chatMessagePickVideo,
      body: content,
    );
  }

  Widget _buildList() {
    if (_historyMessages.isEmpty && !_isLoading) {
      return ListView(
        children: [
          Column(
            children: [
              const SizedBox(height: 68),
              CommonSvgPicture.asset('images/ic_list_empty.svg', package: kPackage),
              const SizedBox(height: 18),
              Text(
                S.of(context).historyNoRelatedMessages,
                style: const TextStyle(color: Color(0xffb3b7bc), fontSize: 14),
              ),
            ],
          ),
        ],
      );
    }

    final grouped = _groupByDate(_historyMessages);
    final dates = grouped.keys.toList();
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.zero,
      reverse: true,
      itemCount: dates.length,
      shrinkWrap: true,
      itemBuilder: (context, index) {
        final date = dates[index];
        final messages = grouped[date]!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                left: 20,
                right: 20,
                top: 12,
                bottom: 8,
              ),
              child: Text(
                date,
                style: const TextStyle(
                  fontSize: 14,
                  color: CommonColors.color_333333,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            GridView.builder(
              shrinkWrap: true,
              reverse: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 2,
                mainAxisSpacing: 2,
                childAspectRatio: 1.0,
              ),
              itemCount: messages.length,
              itemBuilder: (context, msgIndex) {
                return _buildVideoItem(messages[msgIndex]);
              },
            ),
          ],
        );
      },
    );
  }

  Map<String, List<NIMMessage>> _groupByDate(List<NIMMessage> list) {
    final map = LinkedHashMap<String, List<NIMMessage>>();
    final locale = S.of(context).localeName;
    final now = DateTime.now();
    final currentYearFormatter = DateFormat.MMMd(locale);
    final otherYearFormatter = DateFormat.yMMMd(locale);

    for (final msg in list) {
      final date = DateTime.fromMillisecondsSinceEpoch(msg.createTime!.toInt());
      final key = date.year == now.year
          ? currentYearFormatter.format(date)
          : otherYearFormatter.format(date);
      map.putIfAbsent(key, () => []);
      map[key]!.add(msg);
    }
    return map;
  }

  void _showLocateMenu(
      BuildContext context, Offset globalPos, NIMMessage message) {
    ChatHistoryLocateMenu(
      context: context,
      globalPosition: globalPos,
      onLocate: () async {
        widget.onClose?.call();
        if (widget.onLocateMessage != null) {
          widget.onLocateMessage!(message);
        } else {
          await popAndNavigateToChat(
            context,
            conversationId: message.conversationId!,
            conversationType: message.conversationType!,
            anchor: message,
            popCount: 3,
          );
        }
      },
    ).show();
  }

  ChatViewModel? _tryReadChatViewModel() {
    try {
      return context.read<ChatViewModel>();
    } catch (_) {
      return null;
    }
  }

  Widget _buildVideoItem(NIMMessage message) {
    Future<void> openPreview() async {
      final messageKey =
          message.messageClientId ?? message.messageServerId ?? '';
      if (messageKey.isNotEmpty &&
          _downloadingMessageKeys.contains(messageKey)) {
        return;
      }

      final localPath = await _ensureLocalVideoPath(message);
      if (!mounted || localPath == null || localPath.isEmpty) {
        return;
      }

      if (ChatKitUtils.isDesktopOrWeb) {
        final hasLocal = File(localPath).existsSync();
        if (hasLocal) {
          final chatViewModel = _tryReadChatViewModel();
          Navigator.of(context).push(
            PageRouteBuilder<void>(
              opaque: false,
              barrierDismissible: true,
              barrierColor: Colors.black.withOpacity(0.8),
              transitionDuration: const Duration(milliseconds: 200),
              reverseTransitionDuration: const Duration(milliseconds: 200),
              pageBuilder: (_, __, ___) {
                final viewer = DesktopVideoViewer(
                  message: message,
                  onLocateToChat: (targetMessage) async {
                    widget.onClose?.call();
                    if (widget.onLocateMessage != null) {
                      widget.onLocateMessage!(targetMessage);
                      return;
                    }
                    await popAndNavigateToChat(
                      context,
                      conversationId: targetMessage.conversationId!,
                      conversationType: targetMessage.conversationType!,
                      anchor: targetMessage,
                      popCount: 4,
                    );
                  },
                );
                if (chatViewModel == null) {
                  return viewer;
                }
                return ChangeNotifierProvider<ChatViewModel>.value(
                  value: chatViewModel,
                  child: viewer,
                );
              },
              transitionsBuilder: (_, animation, __, child) {
                final curved = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                  reverseCurve: Curves.easeInCubic,
                );
                return FadeTransition(opacity: curved, child: child);
              },
            ),
          );
          return;
        }
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => VideoViewer(message: message),
        ),
      );
    }

    final thumb = Stack(
      alignment: Alignment.center,
      children: [
        ChatThumbView(
          size: const Size(92, 92),
          message: message,
          onTap: null,
          radius: BorderRadius.zero,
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

    final messageKey = message.messageClientId ?? message.messageServerId ?? '';
    final isDownloading =
        messageKey.isNotEmpty && _downloadingMessageKeys.contains(messageKey);
    final content = Stack(
      alignment: Alignment.center,
      children: [
        thumb,
        if (isDownloading)
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.45),
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(6),
            child: const CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
      ],
    );

    if (ChatKitUtils.isDesktopOrWeb) {
      return GestureDetector(
        onTap: isDownloading ? null : openPreview,
        onSecondaryTapDown: (d) =>
            _showLocateMenu(context, d.globalPosition, message),
        child: content,
      );
    }

    return GestureDetector(
      onLongPress: () {
        _showOptionDialog(context, message);
      },
      onTap: isDownloading ? null : openPreview,
      child: content,
    );
  }

  Future<String?> _ensureLocalVideoPath(NIMMessage message) async {
    final attachment = message.attachment;
    if (attachment is! NIMMessageVideoAttachment) {
      return null;
    }

    final currentPath = attachment.path;
    if (currentPath?.isNotEmpty == true && File(currentPath!).existsSync()) {
      return currentPath;
    }

    final messageKey = message.messageClientId ?? message.messageServerId ?? '';
    if (messageKey.isNotEmpty) {
      setState(() {
        _downloadingMessageKeys.add(messageKey);
      });
    }

    try {
      final params = NIMDownloadMessageAttachmentParams(
        attachment: attachment,
        type: NIMDownloadAttachmentType.nimDownloadAttachmentTypeSource,
        thumbSize: NIMSize(width: attachment.width, height: attachment.height),
        messageClientId: message.messageClientId,
      );
      final result =
          await NimCore.instance.storageService.downloadAttachment(params);
      final downloadedPath = result.data;
      if (downloadedPath?.isNotEmpty == true &&
          File(downloadedPath!).existsSync()) {
        attachment.path = downloadedPath;
        return downloadedPath;
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      if (messageKey.isNotEmpty && mounted) {
        setState(() {
          _downloadingMessageKeys.remove(messageKey);
        });
      }
    }
  }

  void _showOptionDialog(BuildContext context, NIMMessage message) {
    showAdaptiveChoose<int>(
      context: context,
      items: [
        AdaptiveChooseItem(
          label: S.of(context).chatHistoryOrientation,
          value: 1,
        ),
        AdaptiveChooseItem(
          label: S.of(context).chatMessageActionForward,
          value: 2,
        ),
      ],
    ).then((value) {
      if (value == 1) {
        goToChatAndKeepHome(
          context,
          message.conversationId!,
          message.conversationType!,
          message: message,
        );
      } else if (value == 2) {
        showForwardMessageDialog(context, message);
      }
    });
  }
}
