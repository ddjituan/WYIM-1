import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/desktop_navigation_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart' as ChatKitStrings;
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_item.dart';
import 'package:nim_chatkit_ui/view_model/chat_view_model.dart';
import 'package:provider/provider.dart';

class TeamMessageHistoryPage extends StatefulWidget {
  const TeamMessageHistoryPage({Key? key, required this.teamId})
      : super(key: key);

  final String teamId;

  @override
  State<TeamMessageHistoryPage> createState() => _TeamMessageHistoryPageState();
}

class _TeamMessageHistoryPageState extends State<TeamMessageHistoryPage> {
  final List<ChatMessage> _messages = [];
  final Set<String> _messageKeys = <String>{};
  final ScrollController _scrollController = ScrollController();

  bool _initialLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _nextPageToken;
  String? _conversationId;
  ChatViewModel? _chatViewModel;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
    _fetchMessages(reset: true);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _chatViewModel?.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_hasMore || _isLoadingMore || _initialLoading) {
      return;
    }
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 80) {
      _fetchMessages();
    }
  }

  void _maybePrefetchMore() {
    if (!_hasMore || _isLoadingMore || _initialLoading) {
      return;
    }
    if (!_scrollController.hasClients) {
      return;
    }
    if (_scrollController.position.maxScrollExtent <= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        if (_hasMore && !_isLoadingMore) {
          _fetchMessages();
        }
      });
    }
  }

  Future<void> _ensureConversationId() async {
    if (_conversationId != null) {
      return;
    }
    final result = await NimCore.instance.conversationIdUtil
        .teamConversationId(widget.teamId);
    if (result.data != null) {
      _conversationId = result.data;
      _chatViewModel ??= ChatViewModel(
        _conversationId!,
        NIMConversationType.team,
        showReadAck: false,
      );
    }
  }

  Future<void> _fetchMessages({bool reset = false}) async {
    await _ensureConversationId();
    if (_conversationId == null) {
      if (mounted) {
        setState(() {
          _initialLoading = false;
          _hasMore = false;
        });
      }
      return;
    }

    if (!mounted) {
      return;
    }

    if (!reset && (_isLoadingMore || !_hasMore)) {
      return;
    }

    if (reset) {
      setState(() {
        _initialLoading = true;
        _nextPageToken = null;
        _hasMore = true;
        _messageKeys.clear();
      });
    } else {
      setState(() {
        _isLoadingMore = true;
      });
    }

    try {
      String? localPageToken = reset ? null : _nextPageToken;
      bool localHasMore = true;
      final List<ChatMessage> newMessages = [];
      int loopGuard = 0;

      while (mounted && localHasMore) {
        final params = NIMMessageSearchExParams(
            conversationId: _conversationId,
            limit: 30,
            pageToken: localPageToken,
            direction: NIMSearchDirection.V2NIM_SEARCH_DIRECTION_BACKWARD,
            messageTypes: const [
              NIMMessageType.custom,
              NIMMessageType.audio,
              NIMMessageType.image,
              NIMMessageType.text,
              NIMMessageType.video,
            ]);

        final result =
            await NimCore.instance.messageService.searchCloudMessagesEx(params);
        if (!mounted) {
          return;
        }

        final nimMessages = <NIMMessage>[];
        for (final item
            in result.data?.items ?? const <NIMMessageSearchItem>[]) {
          if (item.messages != null) {
            nimMessages.addAll(item.messages!);
          }
        }

        final converted = await ChatMessageRepo.fillUserInfo(nimMessages);
        converted.sort((a, b) => (b.nimMessage.createTime ?? 0)
            .compareTo(a.nimMessage.createTime ?? 0));

        for (final msg in converted) {
          if (msg.nimMessage.messageType == NIMMessageType.notification) {
            continue;
          }
          final key = _messageKey(msg.nimMessage);
          if (key == null || _messageKeys.contains(key)) {
            continue;
          }
          _messageKeys.add(key);
          newMessages.add(msg);
        }

        localPageToken = result.data?.nextPageToken;
        localHasMore = (localPageToken != null && localPageToken.isNotEmpty) &&
            (result.data?.hasMore ?? false);

        final bool reachedEnd =
            !localHasMore || nimMessages.isEmpty || newMessages.isNotEmpty;
        if (reachedEnd) {
          break;
        }

        loopGuard++;
        if (loopGuard >= 3) {
          break;
        }
      }

      final String? nextToken = localHasMore ? localPageToken : null;
      final bool hasMore =
          localHasMore && nextToken != null && nextToken.isNotEmpty;
      if (newMessages.length < 20 && hasMore) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          _fetchMessages(reset: false);
        });
      }

      setState(() {
        if (reset) {
          _messages
            ..clear()
            ..addAll(newMessages);
        } else {
          _messages.addAll(newMessages);
        }
        _nextPageToken = nextToken;
        _hasMore = hasMore;
      });
      _chatViewModel?.messageList = List<ChatMessage>.from(_messages);
    } catch (error) {
      ChatToast.toast(error.toString());
      if (mounted && reset) {
        setState(() {
          _messages.clear();
          _nextPageToken = null;
          _hasMore = false;
        });
      }
    } finally {
      if (!mounted) {
        return;
      }
      setState(() {
        if (reset) {
          _initialLoading = false;
        } else {
          _isLoadingMore = false;
        }
      });
    }

    if (mounted) {
      _maybePrefetchMore();
    }
  }

  String? _messageKey(NIMMessage message) {
    if (message.messageServerId != null &&
        message.messageServerId!.isNotEmpty &&
        message.messageServerId != '-1') {
      return message.messageServerId;
    }
    return message.messageClientId;
  }

  Future<void> _navigateToChat(ChatMessage item) async {
    if (_conversationId == null) {
      return;
    }

    final navigator = Navigator.of(context);
    final navigationContext = navigator.context;

    for (var i = 0; i < 2; i++) {
      if (navigator.canPop()) {
        navigator.pop();
      }
    }
    await WidgetsBinding.instance.endOfFrame;

    if (NavigationHelper.isDesktop) {
      final registry = DesktopNavigatorRegistry.instance;
      if (registry.navigator != null) {
        await registry.navigateToChat(
          groupID: widget.teamId,
          conversationId: _conversationId!,
          conversationType: NIMConversationType.team,
          anchor: item.nimMessage,
        );
        return;
      }
    }

    goToChatAndKeepHome(
      navigationContext,
      _conversationId!,
      NIMConversationType.team,
      message: item.nimMessage,
    );
  }

  Widget _buildLoadingTile() {
    if (!_hasMore) {
      return const SizedBox.shrink();
    }
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _buildEmptyView() {
    return Column(
      children: [
        const SizedBox(height: 120),
        CommonSvgPicture.asset('images/ic_list_empty.svg', package: kPackage),
        const SizedBox(height: 18),
        Text(
          ChatKitStrings.S.of(context).messageSearchEmpty,
          style: const TextStyle(color: Color(0xffb3b7bc), fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildMessageList() {
    final itemCount = _messages.length + (_hasMore ? 1 : 0);
    final viewModel = _chatViewModel;
    if (viewModel == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ChangeNotifierProvider<ChatViewModel>.value(
      value: viewModel,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        reverse: true,
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index < _messages.length) {
            final item = _messages[index];
            final last = index > 0 ? _messages[index - 1] : null;
            final key = item.nimMessage.messageClientId ??
                item.nimMessage.messageServerId ??
                index.toString();
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _navigateToChat(item),
              child: ChatKitMessageItem(
                key: ValueKey(key),
                chatMessage: item,
                lastMessage: last,
                onMessageItemClick: (message) {
                  _navigateToChat(message);
                  return true;
                },
                scrollToIndex: (_) {},
                showReadAck: false,
                chatUIConfig: ChatKitClient.instance.chatUIConfig,
              ),
            );
          }
          return _buildLoadingTile();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(S.of(context).teamMessageHistory),
      ),
      body: _initialLoading
          ? const Center(child: CircularProgressIndicator())
          : _messages.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _buildEmptyView(),
                  ],
                )
              : _buildMessageList(),
    );
  }
}
