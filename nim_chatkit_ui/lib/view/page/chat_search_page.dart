// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:azlistview_plus/azlistview_plus.dart';
import 'package:nim_teamkit_ui/widgets/team_az_list_view.dart';
import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:netease_common_ui/extension.dart';
import 'package:common/avatar.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/text_search.dart';
import 'package:netease_common_ui/widgets/search_page.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/desktop_navigation_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_core_v2/nim_core.dart';

import '../../chat_kit_client.dart';
import '../../l10n/S.dart';

class ChatSearchPage extends StatefulWidget {
  const ChatSearchPage(this.teamId, {Key? key}) : super(key: key);

  final String teamId;

  @override
  State<ChatSearchPage> createState() => _ChatSearchPageState();
}

class ChatSearchResult extends StatelessWidget {
  final List<ChatMessage>? searchResult;
  final String keyword;

  final String teamId;

  ChatSearchResult(
      {this.searchResult,
      required this.keyword,
      Key? key,
      required this.teamId})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final filteredResults = searchResult
        ?.where((item) =>
            item.nimMessage.messageType != NIMMessageType.notification)
        .toList();
    return filteredResults == null || filteredResults.isEmpty
        ? Column(
            children: [
              const SizedBox(
                height: 68,
              ),
              SvgPicture.asset(
                'images/ic_list_empty.svg',
                package: kPackage,
              ),
              const SizedBox(
                height: 18,
              ),
              Text(
                S.of(context).messageSearchEmpty,
                style: TextStyle(color: Color(0xffb3b7bc), fontSize: 14),
              )
            ],
          )
        : ListView.builder(
            itemCount: filteredResults.length,
            itemBuilder: (context, index) {
              ChatMessage item = filteredResults[index];
              return InkWell(
                onTap: () async {
                  final result = await NimCore.instance.conversationIdUtil
                      .teamConversationId(teamId);
                  final conversationId = result.data;
                  if (conversationId == null) {
                    return;
                  }
                  await _popAndNavigateToChat(
                    context,
                    conversationId: conversationId,
                    conversationType: NIMConversationType.team,
                    anchor: item.nimMessage,
                    teamId: teamId,
                    popCount: 2,
                  );
                },
                child: SearchItem(item, keyword, teamId: teamId),
              );
            });
  }
}

Future<void> _popAndNavigateToChat(
  BuildContext context, {
  required String conversationId,
  required NIMConversationType conversationType,
  required NIMMessage anchor,
  required int popCount,
  String? teamId,
}) async {
  final navigator = Navigator.of(context);
  final navigationContext = navigator.context;

  for (var i = 0; i < popCount; i++) {
    if (navigator.canPop()) {
      navigator.pop();
    }
  }

  if (NavigationHelper.isDesktop) {
    final registry = DesktopNavigatorRegistry.instance;
    if (registry.navigator != null) {
      await registry.navigateToChat(
        groupID: teamId,
        conversationId: conversationId,
        conversationType: conversationType,
        anchor: anchor,
      );
      return;
    }
  }

  goToChatAndKeepHome(
    navigationContext,
    conversationId,
    conversationType,
    message: anchor,
  );
}

class _ChatSearchPageState extends State<ChatSearchPage> {
  TextEditingController inputController = TextEditingController();
  bool _isSelectingMember = false;

  Widget _buildQuickEntry(BuildContext context) {
    final bool disabled = _isSelectingMember;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      children: [
        Text(
          S.of(context).groupQuickSearch,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: '#8A93A3'.toColor()),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: disabled ? null : () => _openMemberSearch(context),
          child: Center(
            child: Text(
              S.of(context).messageSearchEntryMember,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color:
                    disabled ? CommonColors.color_b3b7bc : '#337EFF'.toColor(),
              ),
            ),
          ),
        ),
        if (disabled)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _openMemberSearch(BuildContext context) async {
    if (_isSelectingMember) {
      return;
    }
    setState(() {
      _isSelectingMember = true;
    });
    try {
      final String? accountId = await NavigationHelper.pushPage<String?>(
        context,
        (_) => TeamMemberQuickSelectorPage(teamId: widget.teamId),
      );
      if (accountId == null) {
        return;
      }
      if (!mounted) {
        return;
      }
      await NavigationHelper.pushPage(
        context,
        (_) => TeamMemberMessageSearchPage(
          teamId: widget.teamId,
          memberAccountId: accountId,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSelectingMember = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SearchPage(
      title: S.of(context).messageSearchTitle,
      searchHint: S.of(context).messageSearchHint,
      buildOnComplete: true,
      builder: (context, keyword) {
        if (keyword.isEmpty) {
          return _buildQuickEntry(context);
        } else {
          return FutureBuilder<List<ChatMessage>?>(
              future: ChatMessageRepo.searchMessage(
                  Encrypt.shared.encrypt(keyword),
                  widget.teamId,
                  NIMConversationType.team),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done) {
                  return ChatSearchResult(
                    keyword: keyword,
                    teamId: widget.teamId,
                    searchResult: snapshot.data,
                  );
                }
                return Center(
                  child: CircularProgressIndicator(),
                );
              });
        }
      },
    );
  }
}

class SearchItem extends StatelessWidget {
  const SearchItem(this.message, this.keyword, {Key? key, required this.teamId})
      : super(key: key);

  final ChatMessage message;

  final String keyword;
  final String teamId;

  Future<String> _getUserName() async {
    final senderId = message.nimMessage.senderId;
    if (senderId == null || senderId.isEmpty) {
      return '';
    }

    if (message.nimMessage.conversationType == NIMConversationType.p2p) {
      return senderId.getUserName();
    }

    final teamId = (await NimCore.instance.conversationIdUtil
            .conversationTargetId(message.nimMessage.conversationId!))
        .data;

    if (teamId == null || teamId.isEmpty) {
      return senderId.getUserName();
    }

    return getUserNickInTeam(teamId, senderId, showAlias: true);
  }

  Widget _hitWidget(String content) {
    TextStyle normalStyle = TextStyle(fontSize: 16, color: '#333333'.toColor());
    TextStyle highStyle = TextStyle(fontSize: 16, color: '#337EFF'.toColor());
    return TextSearcher.hitWidget(content, keyword, normalStyle, highStyle);
  }

  String _buildDigestText(BuildContext context) {
    return ChatMessageHelper.getMessageBrief(message.nimMessage);
  }

  String _messageName() {
    final senderId = message.nimMessage.senderId;
    if (senderId == null || senderId.isEmpty) {
      return '';
    }

    final contact = getIt<ContactProvider>().getContactInCache(senderId);
    if (contact?.friend?.alias?.isNotEmpty == true) {
      return contact!.friend!.alias!;
    }

    final isTeam =
        message.nimMessage.conversationType == NIMConversationType.team;
    if (isTeam) {
      final member = NIMChatCache.instance.getTeamMember(senderId, teamId);
      if (member?.teamInfo.teamNick?.isNotEmpty == true) {
        return member!.teamInfo.teamNick!;
      }
      if (member?.userInfo?.name?.isNotEmpty == true) {
        return member!.userInfo!.name!;
      }
    }

    if (contact?.user.name?.isNotEmpty == true) {
      return contact!.user.name!;
    }

    if (message.fromUser?.name?.isNotEmpty == true) {
      return message.fromUser!.name!;
    }

    return senderId;
  }

  @override
  Widget build(BuildContext context) {
    final digest = _buildDigestText(context);
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: Alignment.centerLeft,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: CustomAvatar(
              avatar: message.fromUser?.avatar,
              name: _messageName(),
              height: 42,
              width: 42,
              bgCode: CustomAvatarColor.avatarColor(
                  content: message.fromUser?.accountId),
            ),
          ),
          Positioned(
            left: 74,
            top: 10,
            right: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 90),
                  child: FutureBuilder<String>(
                      future: _getUserName(),
                      builder: (context, snap) {
                        return Text(
                          snap.data ?? '',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: const TextStyle(
                              fontSize: 16, color: CommonColors.color_333333),
                        );
                      }),
                ),
                const SizedBox(
                  height: 6,
                ),
                _hitWidget(digest),
              ],
            ),
          ),
          Positioned(
              right: 0,
              top: 17,
              child: Text(
                message.nimMessage.createTime!.formatDateTime(),
                style: const TextStyle(
                    fontSize: 12, color: CommonColors.color_cccccc),
              )),
        ],
      ),
    );
  }
}

class TeamMemberQuickSelectorPage extends StatefulWidget {
  const TeamMemberQuickSelectorPage({Key? key, required this.teamId})
      : super(key: key);

  final String teamId;

  @override
  State<TeamMemberQuickSelectorPage> createState() =>
      _TeamMemberQuickSelectorPageState();
}

class _TeamMemberQuickSelectorPageState
    extends State<TeamMemberQuickSelectorPage> {
  final TextEditingController _searchController = TextEditingController();
  List<TeamMemberSuspension> _allMembers = [];
  List<TeamMemberSuspension> _visibleMembers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onFilterChange(String text) {
    final keyword = text.trim().toLowerCase();
    setState(() {
      if (keyword.isEmpty) {
        _visibleMembers = List.from(_allMembers);
      } else {
        _visibleMembers = _allMembers.where((item) {
          final name = item.member.getName().toLowerCase();
          final account = item.member.userInfo?.accountId?.toLowerCase() ?? '';
          return name.contains(keyword) || account.contains(keyword);
        }).toList();
      }
    });
  }

  OutlineInputBorder _border() => const OutlineInputBorder(
        gapPadding: 0,
        borderSide: BorderSide(
          color: Colors.transparent,
        ),
      );

  Future<void> _loadMembers() async {
    setState(() {
      _loading = true;
    });
    await NIMChatCache.instance.fetchAllMember(widget.teamId);
    final members = NIMChatCache.instance.teamMembers
        .where((member) => member.teamInfo.teamId == widget.teamId)
        .toList();

    if (!mounted) {
      return;
    }

    final suspensionMembers = _buildSuspensionMembers(members);

    setState(() {
      _allMembers = suspensionMembers;
      _visibleMembers = List.from(suspensionMembers);
      _loading = false;
    });
  }

  List<TeamMemberSuspension> _buildSuspensionMembers(
      List<UserInfoWithTeam> members) {
    final topItems = <TeamMemberSuspension>[];
    final normalItems = <TeamMemberSuspension>[];
    for (final member in members) {
      if (_isTopMember(member)) {
        topItems.add(TeamMemberSuspension(member: member, tagIndex: '@'));
        continue;
      }
      final tag = _buildTag(member.getName());
      normalItems.add(TeamMemberSuspension(member: member, tagIndex: tag));
    }
    SuspensionUtil.sortListBySuspensionTag(normalItems);
    if (topItems.isNotEmpty) {
      topItems.sort(_compareSpecialRole);
      normalItems.insertAll(0, topItems);
    }
    return normalItems;
  }

  bool _isTopMember(UserInfoWithTeam member) {
    final role = member.teamInfo.memberRole;
    return role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager;
  }

  int _compareSpecialRole(TeamMemberSuspension a, TeamMemberSuspension b) {
    final roleA = a.member.teamInfo.memberRole;
    final roleB = b.member.teamInfo.memberRole;
    if (roleA == roleB) {
      return a.member.getName().compareTo(b.member.getName());
    }
    if (roleA == NIMTeamMemberRole.memberRoleOwner) {
      return -1;
    }
    if (roleB == NIMTeamMemberRole.memberRoleOwner) {
      return 1;
    }
    if (roleA == NIMTeamMemberRole.memberRoleManager) {
      return -1;
    }
    if (roleB == NIMTeamMemberRole.memberRoleManager) {
      return 1;
    }
    return 0;
  }

  String _buildTag(String name) {
    if (name.isEmpty) {
      return '#';
    }
    final pinyin = PinyinHelper.getPinyinE(
      name,
      separator: '',
      defPinyin: '#',
    );
    if (pinyin.isEmpty) {
      return '#';
    }
    final tag = pinyin.substring(0, 1).toUpperCase();
    return RegExp('[A-Z]').hasMatch(tag) ? tag : '#';
  }

  Widget _buildEmpty() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        const SizedBox(
          height: 170,
        ),
        SvgPicture.asset(
          'images/ic_member_empty.svg',
          package: kPackage,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Text(
            "暂无成员",
            style: TextStyle(color: '#B3B7BC'.toColor(), fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildRoleBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      margin: const EdgeInsets.only(left: 8),
      decoration: BoxDecoration(
        color: const Color(0x14337EFF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: Color(0xFF337EFF),
        ),
      ),
    );
  }

  Widget _buildListItem(TeamMemberSuspension item) {
    final teamMember = item.member;
    final role = teamMember.teamInfo.memberRole;
    final bool isPrivileged = role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager;
    final Color nameColor =
        isPrivileged ? const Color(0xFFE6605C) : '#333333'.toColor();

    return InkWell(
      onTap: () {
        final String? accountId =
            teamMember.userInfo?.accountId ?? teamMember.teamInfo.accountId;
        Navigator.pop(context, accountId);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
        child: Row(
          children: [
            CustomAvatar(
              width: 42,
              height: 42,
              avatar: teamMember.getAvatar(),
              name: teamMember.getName(needAlias: false, needTeamNick: false),
              bgCode: CustomAvatarColor.avatarColor(
                  content: teamMember.teamInfo.accountId),
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 7)),
            Expanded(
              child: Text(
                teamMember.getName(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 16, color: nameColor),
              ),
            ),
            if (teamMember.teamInfo.memberRole ==
                NIMTeamMemberRole.memberRoleOwner)
              _buildRoleBadge("群主"),
            if (teamMember.teamInfo.memberRole ==
                NIMTeamMemberRole.memberRoleManager)
              _buildRoleBadge("管理员"),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_visibleMembers.isEmpty) {
      return _buildEmpty();
    }
    final showIndexBar = _visibleMembers.any((e) => e.tagIndex != '@');
    return TeamAZListViewContainer(
      memberList: _visibleMembers,
      isShowIndexBar: showIndexBar,
      divideLineColor: '#F5F8FC'.toColor(),
      textColor: '#B3B7BC'.toColor(),
      itemBuilder: (context, index) {
        final item = _visibleMembers[index];
        return _buildListItem(item);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(S.of(context).messageSearchEntryMember),
        elevation: 0,
        centerTitle: true,
        backgroundColor: Colors.white,
        iconTheme:
            Theme.of(context).primaryIconTheme.copyWith(color: Colors.grey),
      ),
      body: Container(
        color: Colors.white,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: TextField(
                controller: _searchController,
                onChanged: (text) {
                  _onFilterChange(text);
                },
                decoration: InputDecoration(
                    fillColor: '#F2F4F5'.toColor(),
                    filled: true,
                    isCollapsed: true,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 15),
                    border: _border(),
                    enabledBorder: _border(),
                    focusedBorder: _border(),
                    hintText: S.of(context).searchTeamMember,
                    hintStyle:
                        TextStyle(fontSize: 14, color: '#A6ADB6'.toColor()),
                    prefixIcon: const Icon(Icons.search)),
              ),
            ),
            Expanded(child: _buildList()),
          ],
        ),
      ),
    );
  }
}

class TeamMemberSuspension extends ISuspensionBean {
  TeamMemberSuspension({required this.member, required this.tagIndex});

  final UserInfoWithTeam member;
  String tagIndex;

  @override
  String getSuspensionTag() => tagIndex;
}

class TeamMemberMessageSearchPage extends StatefulWidget {
  const TeamMemberMessageSearchPage({
    Key? key,
    required this.teamId,
    required this.memberAccountId,
  }) : super(key: key);

  final String teamId;
  final String memberAccountId;

  @override
  State<TeamMemberMessageSearchPage> createState() =>
      _TeamMemberMessageSearchPageState();
}

class _TeamMemberMessageSearchPageState
    extends State<TeamMemberMessageSearchPage> {
  final List<ChatMessage> _messages = [];
  final Set<String> _messageKeys = <String>{};
  final ScrollController _scrollController = ScrollController();

  bool _initialLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _nextPageToken;
  String? _conversationId;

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

  Future<void> _ensureConversationId() async {
    if (_conversationId != null) {
      return;
    }
    final result = await NimCore.instance.conversationIdUtil
        .teamConversationId(widget.teamId);
    if (result.data != null) {
      _conversationId = result.data;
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
      final params = NIMMessageSearchExParams(
        conversationId: _conversationId,
        senderAccountIds: [widget.memberAccountId],
        limit: 20,
        pageToken: reset ? null : _nextPageToken,
        direction: NIMSearchDirection.V2NIM_SEARCH_DIRECTION_BACKWARD,
        strategy: NIMSearchStrategy.V2NIM_SEARCH_STRATEGY_FTS,
      );
      final result =
          await NimCore.instance.messageService.searchCloudMessagesEx(params);
      if (!mounted) {
        return;
      }
      if (result.isSuccess && result.data != null) {
        final nimMessages = <NIMMessage>[];
        for (final item
            in result.data!.items ?? const <NIMMessageSearchItem>[]) {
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
        setState(() {
          if (reset) {
            _messages
              ..clear()
              ..addAll(filtered);
          } else {
            _messages.addAll(filtered);
          }
          _nextPageToken = result.data!.nextPageToken;
          _hasMore = result.data!.hasMore;
        });
      } else if (reset) {
        setState(() {
          _messages.clear();
          _nextPageToken = null;
          _hasMore = false;
        });
      }
    } catch (error) {
      Fluttertoast.showToast(msg: error.toString());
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
  }

  String? _messageKey(NIMMessage message) {
    if (message.messageServerId != null &&
        message.messageServerId!.isNotEmpty &&
        message.messageServerId != '-1') {
      return message.messageServerId;
    }
    return message.messageClientId;
  }

  Future<void> _jumpToMessage(ChatMessage item) async {
    if (_conversationId == null) {
      return;
    }
    await _popAndNavigateToChat(
      context,
      conversationId: _conversationId!,
      conversationType: NIMConversationType.team,
      anchor: item.nimMessage,
      teamId: widget.teamId,
      popCount: 2,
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
        SvgPicture.asset('images/ic_list_empty.svg', package: kPackage),
        const SizedBox(height: 18),
        Text(
          S.of(context).messageSearchEmpty,
          style: const TextStyle(color: Color(0xffb3b7bc), fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildMessageList() {
    final itemCount = _messages.length + (_hasMore ? 1 : 0);
    return RefreshIndicator(
      onRefresh: () => _fetchMessages(reset: true),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index < _messages.length) {
            final item = _messages[index];
            return InkWell(
              onTap: () => _jumpToMessage(item),
              child: SearchItem(item, '', teamId: widget.teamId),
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
        title: Text(S.of(context).messageSearchEntryMember),
      ),
      body: _initialLoading
          ? const Center(child: CircularProgressIndicator())
          : _messages.isEmpty
              ? RefreshIndicator(
                  onRefresh: () => _fetchMessages(reset: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      _buildEmptyView(),
                    ],
                  ),
                )
              : _buildMessageList(),
    );
  }
}
