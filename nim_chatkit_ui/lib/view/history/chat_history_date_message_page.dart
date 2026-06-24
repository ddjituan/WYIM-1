import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:netease_common_ui/base/base_state.dart';
import 'package:netease_common_ui/ui/avatar.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit_ui/model/sticker_attachment.dart';
import 'package:nim_chatkit_ui/model/user_card_attachment.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:lottie/lottie.dart';

import '../../chat_kit_client.dart';
import '../../helper/chat_message_helper.dart';
import '../../l10n/S.dart';
import '../chat_kit_message_list/widgets/chat_thumb_view.dart';

class ChatHistoryDateMessagePage extends StatefulWidget {
  final String teamId;
  final String conversationId;
  final NIMConversationType conversationType;
  final bool searchInCloud;
  final int searchStartTime;
  final int searchTimePeriod;

  const ChatHistoryDateMessagePage({
    Key? key,
    required this.teamId,
    required this.conversationId,
    required this.conversationType,
    required this.searchInCloud,
    required this.searchStartTime,
    required this.searchTimePeriod,
  }) : super(key: key);

  @override
  State<ChatHistoryDateMessagePage> createState() =>
      _ChatHistoryDateMessagePageState();
}

class _ChatHistoryDateMessagePageState
    extends BaseState<ChatHistoryDateMessagePage> {
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  final Set<String> _messageKeys = {};
  String? _nextPageToken;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _fetchMessages(reset: true);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loadingMore) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 120) {
      _fetchMessages(reset: false);
    }
  }

  Future<void> _fetchMessages({required bool reset}) async {
    if (!reset && (_loadingMore || !_hasMore)) return;

    if (reset) {
      setState(() {
        _loading = true;
        _nextPageToken = null;
        _hasMore = true;
        _messageKeys.clear();
      });
    } else {
      setState(() {
        _loadingMore = true;
      });
    }

    try {
      final params = NIMMessageSearchExParams(
        conversationId: widget.conversationId,
        limit: 30,
        pageToken: reset ? null : _nextPageToken,
        direction: NIMSearchDirection.V2NIM_SEARCH_DIRECTION_BACKWARD,
        strategy: NIMSearchStrategy.V2NIM_SEARCH_STRATEGY_FTS,
        searchStartTime: widget.searchStartTime,
        searchTimePeriod: widget.searchTimePeriod,
        messageTypes: const [
          NIMMessageType.custom,
          NIMMessageType.audio,
          NIMMessageType.image,
          NIMMessageType.text,
          NIMMessageType.video,
        ],
      );

      final result = widget.searchInCloud
          ? await NimCore.instance.messageService.searchCloudMessagesEx(params)
          : await NimCore.instance.messageService.searchLocalMessages(params);
      if (!mounted) return;

      final nimMessages = <NIMMessage>[];
      for (final item in result.data?.items ?? const <NIMMessageSearchItem>[]) {
        if (item.messages != null) {
          nimMessages.addAll(item.messages!);
        }
      }

      final converted = await ChatMessageRepo.fillUserInfo(nimMessages);
      converted.sort((a, b) => (b.nimMessage.createTime ?? 0)
          .compareTo(a.nimMessage.createTime ?? 0));

      final filtered = <ChatMessage>[];
      for (final msg in converted) {
        if (msg.nimMessage.messageType == NIMMessageType.notification) {
          continue;
        }
        final key = _messageKey(msg.nimMessage);
        if (key == null || _messageKeys.contains(key)) {
          continue;
        }
        _messageKeys.add(key);
        filtered.add(msg);
      }

      final token = result.data?.nextPageToken;
      final hasMore =
          token != null && token.isNotEmpty && (result.data?.hasMore ?? false);

      setState(() {
        if (reset) {
          _messages
            ..clear()
            ..addAll(filtered);
        } else {
          _messages.addAll(filtered);
        }
        _nextPageToken = hasMore ? token : null;
        _hasMore = hasMore;
      });
    } catch (error) {
      debugPrint('ChatHistoryDateMessagePage search failed: $error');
    } finally {
      if (!mounted) return;
      setState(() {
        if (reset) {
          _loading = false;
        } else {
          _loadingMore = false;
        }
      });
    }
  }

  String? _messageKey(NIMMessage message) {
    final id = message.messageClientId;
    if (id != null && id.isNotEmpty) {
      return id;
    }
    final serverId = message.messageServerId;
    if (serverId != null && serverId.isNotEmpty) {
      return serverId;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return TransparentScaffold(
      title: S.of(context).messageSearchResultDate,
      backgroundColor: Colors.white,
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_messages.isEmpty) {
      return ListView(
        children: [
          Column(
            children: [
              const SizedBox(height: 68),
              SvgPicture.asset('images/ic_list_empty.svg', package: kPackage),
              const SizedBox(height: 18),
              Text(
                S.of(context).messageSearchEmpty,
                style: const TextStyle(color: Color(0xffb3b7bc), fontSize: 14),
              ),
            ],
          ),
        ],
      );
    }
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.zero,
      itemCount: _messages.length + 1,
      itemBuilder: (context, index) {
        if (index == _messages.length) {
          return _buildFooter();
        }
        return _buildItem(_messages[index]);
      },
    );
  }

  Widget _buildFooter() {
    if (_loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (!_hasMore && _messages.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Text(
            S.of(context).historyNoMoreMessages,
            style:
                const TextStyle(fontSize: 12, color: CommonColors.color_999999),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildItem(ChatMessage message) {
    final isDesktopOrWeb = ChatKitUtils.isDesktopOrWeb;
    final time = message.nimMessage.createTime != null
        ? getFormatTime(message.nimMessage.createTime!, context)
        : '';
    final senderId = message.nimMessage.senderId ?? '';
    final senderName = _senderName(message);
    final avatar = message.fromUser?.avatar;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      child: InkWell(
        onTap: isDesktopOrWeb
            ? null
            : () {
                goToChatAndKeepHome(
                  context,
                  widget.conversationId,
                  widget.conversationType,
                  message: message.nimMessage,
                );
              },
        hoverColor: const Color(0xFFF6F8FA),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(
                avatar: avatar,
                name: senderName,
                height: 32,
                width: 32,
                radius: 16,
                bgCode: AvatarColor.avatarColor(content: senderId),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      senderName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        color: CommonColors.color_333333,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _buildPreview(message),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                time,
                style: const TextStyle(
                  fontSize: 12,
                  color: CommonColors.color_999999,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview(ChatMessage message) {
    final nimMessage = message.nimMessage;
    final attachment = nimMessage.attachment;
    if (nimMessage.messageType == NIMMessageType.image &&
        attachment is NIMMessageImageAttachment) {
      return _mediaThumb(nimMessage, false);
    }
    if (nimMessage.messageType == NIMMessageType.video &&
        attachment is NIMMessageVideoAttachment) {
      return _mediaThumb(nimMessage, true);
    }

    final userCard = UserCardAttachment.fromMessage(nimMessage);
    if (userCard != null) {
      return _userCardPreview(userCard);
    }

    final sticker = StickerAttachment.fromMessage(nimMessage);
    if (sticker != null && sticker.path.isNotEmpty) {
      return SizedBox(
        width: 60,
        height: 60,
        child: Lottie.asset(
          sticker.path,
          package: 'nim_chatkit_ui',
          fit: BoxFit.contain,
          decoder: LottieComposition.decodeGZip,
        ),
      );
    }

    String digest;
    try {
      digest = ChatMessageHelper.getMessageBrief(nimMessage);
    } catch (_) {
      digest = S.of(context).historyCustomMessageFallback;
    }
    return Text(
      digest,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 13,
        color: CommonColors.color_999999,
      ),
    );
  }

  Widget _mediaThumb(NIMMessage message, bool isVideo) {
    final thumb = ChatThumbView(
      message: message,
      radius: BorderRadius.circular(6),
      size: const Size(72, 56),
      thumbFromRemote: true,
    );
    if (!isVideo) return thumb;
    return Stack(
      alignment: Alignment.center,
      children: [
        thumb,
        Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: Colors.black54,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.play_arrow, color: Colors.white, size: 14),
        ),
      ],
    );
  }

  Widget _userCardPreview(UserCardAttachment userCard) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8FC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE1E5EB)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Avatar(
            avatar: userCard.avatar,
            name: userCard.name,
            width: 32,
            height: 32,
            radius: 16,
            bgCode: AvatarColor.avatarColor(content: userCard.id),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  userCard.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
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

  String _senderName(ChatMessage message) {
    final senderId = message.nimMessage.senderId;
    if (senderId == null || senderId.isEmpty) {
      return '';
    }
    final member = NIMChatCache.instance.getTeamMember(senderId, widget.teamId);
    if (member?.teamInfo.teamNick?.isNotEmpty == true) {
      return member!.teamInfo.teamNick!;
    }
    if (member?.userInfo?.name?.isNotEmpty == true) {
      return member!.userInfo!.name!;
    }
    if (message.fromUser?.name?.isNotEmpty == true) {
      return message.fromUser!.name!;
    }
    return senderId;
  }
}
