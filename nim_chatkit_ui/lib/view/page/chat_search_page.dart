// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:azlistview_plus/azlistview_plus.dart';
import 'package:netease_common_ui/ui/avatar.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_teamkit_ui/widgets/team_az_list_view.dart';
import 'package:netease_common_ui/base/base_state.dart';
import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:intl/intl.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:netease_common_ui/extension.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/text_search.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/chat_navigation_helper.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/widgets/chat_thumb_view.dart';
import 'package:nim_chatkit_ui/model/sticker_attachment.dart';
import 'package:nim_chatkit_ui/model/user_card_attachment.dart';
import 'package:lottie/lottie.dart';
import 'package:nim_core_v2/nim_core.dart';

import '../../chat_kit_client.dart';
import '../../l10n/S.dart';
import '../history/chat_history_date_message_page.dart';
import '../history/chat_history_image_message_page.dart';
import '../history/chat_history_video_message_page.dart';

class ChatSearchPage extends StatefulWidget {
  const ChatSearchPage(this.teamId, this.searchInCloud, {Key? key})
      : super(key: key);

  final String teamId;
  final bool searchInCloud;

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
              CommonSvgPicture.asset(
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
  String? teamId,
  int popCount = 2,
}) async {
  await popAndNavigateToChat(
    context,
    conversationId: conversationId,
    conversationType: conversationType,
    anchor: anchor,
    teamId: teamId,
    popCount: popCount,
  );
}

class _ChatSearchPageState extends State<ChatSearchPage> {
  TextEditingController inputController = TextEditingController();
  bool _isSelectingMember = false;
  String _keyword = '';

  Widget _buildSearchTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF2F4F5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: inputController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                style: const TextStyle(
                  color: CommonColors.color_333333,
                  fontSize: 16,
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: false,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  hintText: S.of(context).messageSearchHint,
                  hintStyle: const TextStyle(
                    color: CommonColors.color_a8adb6,
                    fontSize: 16,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: CommonColors.color_a8adb6,
                  ),
                  suffixIcon: inputController.text.isNotEmpty
                      ? IconButton(
                          icon: CommonSvgPicture.asset(
                            'images/ic_clear.svg',
                            package: 'netease_common_ui',
                          ),
                          onPressed: () {
                            inputController.clear();
                            setState(() {
                              _keyword = '';
                            });
                          },
                        )
                      : null,
                ),
                onChanged: (value) {
                  if (value.isEmpty && _keyword.isNotEmpty) {
                    setState(() {
                      _keyword = '';
                    });
                    return;
                  }
                  if (value.isNotEmpty || _keyword.isNotEmpty) {
                    setState(() {});
                  }
                },
                onSubmitted: (value) {
                  FocusScope.of(context).unfocus();
                  setState(() {
                    _keyword = value.trim();
                  });
                },
                onEditingComplete: () {
                  FocusScope.of(context).unfocus();
                  setState(() {
                    _keyword = inputController.text.trim();
                  });
                },
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
              child: Text(
                S.of(context).messageCancel,
                style: const TextStyle(
                  color: Color(0xFF4A4A4A),
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickEntry(BuildContext context) {
    final bool memberDisabled = _isSelectingMember;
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
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            _quickEntryButton(
              label: S.of(context).messageSearchEntryMember,
              onTap: memberDisabled ? null : () => _openMemberSearch(context),
              busy: memberDisabled,
            ),
            _quickEntryButton(
              label: S.of(context).messageSearchEntryDate,
              onTap: () => _openDateSearch(context),
            ),
            _quickEntryButton(
              label: S.of(context).historyImageTitle,
              onTap: () => _openImageSearch(context),
            ),
            _quickEntryButton(
              label: S.of(context).chatMessagePickVideo,
              onTap: () => _openVideoSearch(context),
            ),
          ],
        ),
      ],
    );
  }

  Widget _quickEntryButton(
      {required String label,
      required VoidCallback? onTap,
      bool busy = false}) {
    return InkWell(
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: '#337EFF'.toColor(),
              ),
            ),
            if (busy) ...[
              const SizedBox(width: 8),
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            ],
          ],
        ),
      ),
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
          searchInCloud: widget.searchInCloud,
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

  Future<void> _openDateSearch(BuildContext context) async {
    final selection = await NavigationHelper.pushPage<_DateSearchSelection?>(
      context,
      (_) => const _DateSearchPickerPage(),
    );
    if (selection == null || !mounted) {
      return;
    }

    final result = await NimCore.instance.conversationIdUtil
        .teamConversationId(widget.teamId);
    final conversationId = result.data;
    if (conversationId == null || !mounted) {
      return;
    }
    await NavigationHelper.pushPage(
      context,
      (_) => ChatHistoryDateMessagePage(
        teamId: widget.teamId,
        conversationId: conversationId,
        conversationType: NIMConversationType.team,
        searchInCloud: widget.searchInCloud,
        searchStartTime: selection.searchStartTime,
        searchTimePeriod: selection.searchTimePeriod,
      ),
    );
  }

  Future<void> _openImageSearch(BuildContext context) async {
    final result = await NimCore.instance.conversationIdUtil
        .teamConversationId(widget.teamId);
    final conversationId = result.data;
    if (conversationId == null || !mounted) {
      return;
    }
    await NavigationHelper.pushPage(
      context,
      (_) => ChatHistoryImageMessagePage(
        conversationId: conversationId,
        conversationType: NIMConversationType.team,
      ),
    );
  }

  Future<void> _openVideoSearch(BuildContext context) async {
    final result = await NimCore.instance.conversationIdUtil
        .teamConversationId(widget.teamId);
    final conversationId = result.data;
    if (conversationId == null || !mounted) {
      return;
    }
    await NavigationHelper.pushPage(
      context,
      (_) => ChatHistoryVideoMessagePage(
        conversationId: conversationId,
        conversationType: NIMConversationType.team,
      ),
    );
  }

  Future<List<ChatMessage>?> searchMessage(String keyWord, String sessionId,
      NIMConversationType conversationType) async {
    NIMMessageSearchParams params = NIMMessageSearchParams(
        keyword: keyWord, sortOrder: NIMSortOrder.sortOrderDesc);

    if (conversationType == NIMConversationType.team) {
      params.teamIds = [sessionId];
    } else if (conversationType == NIMConversationType.p2p) {
      params.p2pAccountIds = [sessionId];
    }
    NIMResult<List<NIMMessage>> res;
    if (widget.searchInCloud) {
      res = await NimCore.instance.messageService
          .searchCloudMessages(params: params);
    } else {
      final myId = getIt<IMLoginService>().userInfo?.accountId ?? '';
      final localParams = NIMMessageSearchExParams(
          keywordList: [keyWord], conversationId: '$myId|2|$sessionId');
      final result = await NimCore.instance.messageService
          .searchLocalMessages(localParams);
      final items = result.data?.items;
      final List<NIMMessage>? messages =
          (items != null && items.isNotEmpty) ? items.first.messages : null;
      res = NIMResult(result.code, messages, result.errorDetails);
    }
    if (res.isSuccess && res.data != null) {
      List<ChatMessage> tmp = await fillUserInfo(res.data!);
      return tmp.toList();
    }
    return null;
  }

  Future<List<ChatMessage>> fillUserInfo(List<NIMMessage> list) async {
    List<ChatMessage> result = [];
    for (var element in list) {
      ChatMessage message = ChatMessage(element);
      var contact = await getIt<ContactProvider>()
          .getContact(element.senderId!, needFriend: false);
      message.fromUser = contact?.user;
      result.add(message);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchTopBar(context),
            Expanded(
              child: _keyword.isEmpty
                  ? _buildQuickEntry(context)
                  : FutureBuilder<List<ChatMessage>?>(
                      future: searchMessage(
                        Encrypt.shared.encrypt(_keyword),
                        widget.teamId,
                        NIMConversationType.team,
                      ),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.done) {
                          return ChatSearchResult(
                            keyword: _keyword,
                            teamId: widget.teamId,
                            searchResult: snapshot.data,
                          );
                        }
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateSearchSelection {
  final int searchStartTime;
  final int searchTimePeriod;

  const _DateSearchSelection({
    required this.searchStartTime,
    required this.searchTimePeriod,
  });
}

class _DateSearchPickerPage extends StatefulWidget {
  const _DateSearchPickerPage();

  @override
  State<_DateSearchPickerPage> createState() => _DateSearchPickerPageState();
}

class _DateSearchPickerPageState extends State<_DateSearchPickerPage> {
  static const int _dayMs = 24 * 60 * 60 * 1000;
  int _quickDays = 1;
  DateTime _selectedDate = DateTime.now();
  DateTime _displayedMonth = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final localeName = s.localeName;
    final localeParts = localeName.split('_');
    final pickerLocale = Locale.fromSubtags(
      languageCode: localeParts.first,
      countryCode: localeParts.length > 1 ? localeParts[1] : null,
    );
    final now = DateTime.now();
    final firstDate = DateTime(now.year - 5, 1, 1);
    final lastDate = DateTime(now.year, now.month, now.day);
    final monthText = DateFormat.yMMMM(localeName).format(_displayedMonth);
    final weekStart = DateTime.utc(2024, 1, 7);
    final weekLabels = List.generate(
      7,
      (index) =>
          DateFormat.E(localeName).format(weekStart.add(Duration(days: index))),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1F2329)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Text(
          s.dateSearchPickerTitle,
          style: const TextStyle(
            color: Color(0xFF1F2329),
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _confirm,
            child: Text(
              s.dateSearchPickerDone,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                _buildQuickButton(s.dateSearchPickerToday, 1),
                const SizedBox(width: 12),
                _buildQuickButton(s.dateSearchPickerLast7Days, 7),
                const SizedBox(width: 12),
                _buildQuickButton(s.dateSearchPickerLast30Days, 30),
              ],
            ),
          ),
          // Padding(
          //   padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
          //   child: Align(
          //     alignment: Alignment.centerLeft,
          //     child: Text(
          //       monthText,
          //       style: const TextStyle(
          //         color: Color(0xFF9EA4AD),
          //         fontSize: 16,
          //         fontWeight: FontWeight.w500,
          //       ),
          //     ),
          //   ),
          // ),
          // Padding(
          //   padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
          //   child: Row(
          //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
          //     children: weekLabels
          //         .map(
          //           (label) => Text(
          //             label,
          //             style: const TextStyle(
          //               color: Color(0xFFA5ABB3),
          //               fontSize: 16,
          //             ),
          //           ),
          //         )
          //         .toList(),
          //   ),
          // ),
          Expanded(
            child: Localizations.override(
              context: context,
              locale: pickerLocale,
              child: CalendarDatePicker(
                initialDate: _selectedDate,
                firstDate: firstDate,
                lastDate: lastDate,
                currentDate: now,
                onDateChanged: (date) {
                  setState(() {
                    _quickDays = 0;
                    _selectedDate = date;
                    _displayedMonth = DateTime(date.year, date.month, 1);
                  });
                },
                onDisplayedMonthChanged: (month) {
                  setState(() {
                    _displayedMonth = DateTime(month.year, month.month, 1);
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickButton(String text, int days) {
    final selected = _quickDays == days;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _quickDays = days;
            _selectedDate = DateTime.now();
            _displayedMonth =
                DateTime(_selectedDate.year, _selectedDate.month, 1);
          });
        },
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Theme.of(context).primaryColor : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected
                  ? Theme.of(context).primaryColor
                  : const Color(0xFFD4D8DD),
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: selected ? Colors.white : const Color(0xFF4E545E),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  void _confirm() {
    final now = DateTime.now();
    late final int searchStartTime;
    late final int searchTimePeriod;

    if (_quickDays == 7 || _quickDays == 30) {
      final endExclusive = DateTime(now.year, now.month, now.day + 1);
      searchStartTime = endExclusive.millisecondsSinceEpoch;
      searchTimePeriod = _quickDays * _dayMs;
    } else {
      final day =
          DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
      final endExclusive = day.add(const Duration(days: 1));
      searchStartTime = endExclusive.millisecondsSinceEpoch;
      searchTimePeriod = _dayMs;
    }

    Navigator.of(context).pop(
      _DateSearchSelection(
        searchStartTime: searchStartTime,
        searchTimePeriod: searchTimePeriod,
      ),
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

  Widget _buildPreview(BuildContext context) {
    final nimMessage = message.nimMessage;
    final attachment = nimMessage.attachment;
    if (nimMessage.messageType == NIMMessageType.image &&
        attachment is NIMMessageImageAttachment) {
      return _mediaThumb(isVideo: false);
    }
    if (nimMessage.messageType == NIMMessageType.video &&
        attachment is NIMMessageVideoAttachment) {
      return _mediaThumb(isVideo: true);
    }
    final userCard = UserCardAttachment.fromMessage(nimMessage);
    if (userCard != null) {
      return _userCardPreview(userCard);
    }
    final sticker = StickerAttachment.fromMessage(nimMessage);
    if (sticker != null && sticker.path.isNotEmpty) {
      return _stickerPreview(sticker);
    }
    final digest = _buildDigestText(context);
    return _hitWidget(digest);
  }

  Widget _mediaThumb({required bool isVideo}) {
    final radius = BorderRadius.circular(0);
    final thumb = ChatThumbView(
      message: message.nimMessage,
      radius: radius,
      size: const Size(72, 56),
      thumbFromRemote: true,
    );
    if (!isVideo) {
      return thumb;
    }
    return Stack(
      alignment: Alignment.center,
      children: [
        thumb,
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: Colors.black54,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.play_arrow,
            color: Colors.white,
            size: 16,
          ),
        ),
      ],
    );
  }

  Widget _userCardPreview(UserCardAttachment userCard) {
    return Container(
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
            width: 32,
            height: 32,
            radius: 16,
            bgCode: CustomAvatarColor.avatarColor(content: userCard.id),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                userCard.name,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: CommonColors.color_333333),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                'ID: ${userCard.id}',
                style: const TextStyle(
                    fontSize: 12, color: CommonColors.color_999999),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stickerPreview(StickerAttachment sticker) {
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

  dynamic _messageLevel() {
    final senderId = message.nimMessage.senderId;
    if (senderId == null || senderId.isEmpty) {
      return null;
    }

    final isTeam =
        message.nimMessage.conversationType == NIMConversationType.team;
    if (isTeam) {
      final member = NIMChatCache.instance.getTeamMember(senderId, teamId);
      final memberLevel = member?.userInfo?.mobile;
      if (memberLevel != null) {
        return memberLevel;
      }
    }

    final contact = getIt<ContactProvider>().getContactInCache(senderId);
    if (contact?.user.mobile != null) {
      return contact?.user.mobile;
    }
    return message.fromUser?.mobile;
  }

  bool _isPrivilegedMember() {
    if (message.nimMessage.conversationType != NIMConversationType.team) {
      return false;
    }
    final senderId = message.nimMessage.senderId;
    if (senderId == null || senderId.isEmpty) {
      return false;
    }
    final member = NIMChatCache.instance.getTeamMember(senderId, teamId);
    final role = member?.teamInfo.memberRole;
    return role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 86,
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
            left: 54,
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
                        return MemberLevelName(
                          name: snap.data ?? '',
                          accountId: message.nimMessage.senderId,
                          level: _messageLevel(),
                          forceRedColor: _isPrivilegedMember(),
                          style: const TextStyle(
                              fontSize: 16, color: CommonColors.color_333333),
                        );
                      }),
                ),
                const SizedBox(
                  height: 6,
                ),
                _buildPreview(context),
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
    normalItems.sort((a, b) {
      if (a.tagIndex == '#' && b.tagIndex != '#') return 1;
      if (b.tagIndex == '#' && a.tagIndex != '#') return -1;
      return a.tagIndex.compareTo(b.tagIndex);
    });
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
    final s = S.of(context);
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        const SizedBox(
          height: 170,
        ),
        CommonSvgPicture.asset(
          'images/ic_member_empty.svg',
          package: kPackage,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Text(
            s.chatSearchNoMembers,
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
              child: MemberLevelName(
                name: teamMember.getName(),
                accountId: teamMember.teamInfo.accountId,
                level: teamMember.userInfo?.mobile,
                forceRedColor: isPrivileged,
                style: TextStyle(fontSize: 16, color: nameColor),
              ),
            ),
            if (teamMember.teamInfo.memberRole ==
                NIMTeamMemberRole.memberRoleOwner)
              _buildRoleBadge(S.of(context).chatSearchRoleOwner),
            if (teamMember.teamInfo.memberRole ==
                NIMTeamMemberRole.memberRoleManager)
              _buildRoleBadge(S.of(context).chatSearchRoleManager),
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
      indexBarOptions: IndexBarOptions(
        selectItemDecoration: BoxDecoration(
          color: Theme.of(context).primaryColor,
          shape: BoxShape.circle,
        ),
        selectTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 12,
        ),
      ),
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
    this.searchInCloud = false,
  }) : super(key: key);

  final String teamId;
  final String memberAccountId;
  final bool searchInCloud;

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
    if (!_scrollController.hasClients) {
      return;
    }
    if (!_hasMore || _isLoadingMore || _initialLoading) {
      return;
    }
    final position = _scrollController.position;
    if (position.maxScrollExtent <= 0) {
      return;
    }
    if (position.pixels >= position.maxScrollExtent - 80) {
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
      if (widget.searchInCloud) {
        _hasMore = false;
        return;
      }

      final params = NIMMessageSearchExParams(
          conversationId: _conversationId,
          senderAccountIds: [widget.memberAccountId],
          limit: 20,
          pageToken: reset ? null : _nextPageToken,
          direction: NIMSearchDirection.V2NIM_SEARCH_DIRECTION_BACKWARD,
          strategy: NIMSearchStrategy.V2NIM_SEARCH_STRATEGY_FTS,
          messageTypes: [
            NIMMessageType.custom,
            NIMMessageType.audio,
            NIMMessageType.image,
            NIMMessageType.text,
            NIMMessageType.video,
          ]);

      final result = widget.searchInCloud
          ? await NimCore.instance.messageService.searchCloudMessagesEx(params)
          : await NimCore.instance.messageService.searchLocalMessages(params);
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
        final String? nextToken = result.data!.nextPageToken;
        final bool hasMore = nextToken != null &&
            nextToken.isNotEmpty &&
            (result.data?.hasMore ?? false);
        setState(() {
          if (reset) {
            _messages
              ..clear()
              ..addAll(filtered);
          } else {
            _messages.addAll(filtered);
          }
          _nextPageToken = hasMore ? nextToken : null;
          _hasMore = hasMore;
        });
      } else if (reset) {
        setState(() {
          _messages.clear();
          _nextPageToken = null;
          _hasMore = false;
        });
      }
    } catch (error) {
      ChatToast.toast(error.toString());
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
      popCount: 3,
    );
  }

  Widget _buildEmptyView() {
    return Column(
      children: [
        const SizedBox(height: 120),
        CommonSvgPicture.asset('images/ic_list_empty.svg', package: kPackage),
        const SizedBox(height: 18),
        Text(
          S.of(context).messageSearchEmpty,
          style: const TextStyle(color: Color(0xffb3b7bc), fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    if (_isLoadingMore) {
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
            style: const TextStyle(
              fontSize: 12,
              color: CommonColors.color_999999,
            ),
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildItem(ChatMessage message) {
    final time = message.nimMessage.createTime != null
        ? getFormatTime(message.nimMessage.createTime!, context)
        : '';
    final senderId = message.nimMessage.senderId ?? '';
    final senderName = _senderName(message);
    final avatar = message.fromUser?.avatar;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      child: InkWell(
        onTap: () {
          _jumpToMessage(message);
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
                    MemberLevelName(
                      name: senderName,
                      accountId: senderId,
                      level: _senderLevel(message),
                      forceRedColor: _isPrivilegedMember(message),
                      style: const TextStyle(
                        fontSize: 14,
                        color: CommonColors.color_333333,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    buildHistoryMessage(
                      context,
                      message.nimMessage,
                    ),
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

  dynamic _senderLevel(ChatMessage message) {
    final senderId = message.nimMessage.senderId;
    if (senderId == null || senderId.isEmpty) {
      return null;
    }
    final member = NIMChatCache.instance.getTeamMember(senderId, widget.teamId);
    if (member?.userInfo?.mobile != null) {
      return member!.userInfo!.mobile;
    }
    return message.fromUser?.mobile;
  }

  bool _isPrivilegedMember(ChatMessage message) {
    if (message.nimMessage.conversationType != NIMConversationType.team) {
      return false;
    }
    final senderId = message.nimMessage.senderId;
    if (senderId == null || senderId.isEmpty) {
      return false;
    }
    final member = NIMChatCache.instance.getTeamMember(senderId, widget.teamId);
    final role = member?.teamInfo.memberRole;
    return role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager;
  }

  Widget _buildMessageList() {
    final itemCount = _messages.length + 1;
    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index < _messages.length) {
          return _buildItem(_messages[index]);
        }
        return _buildFooter();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(S.of(context).messageSearchResultMember),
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

typedef ChatMessageFilter = bool Function(ChatMessage message);

class TeamCategoryMessageSearchPage extends StatefulWidget {
  const TeamCategoryMessageSearchPage({
    Key? key,
    required this.teamId,
    required this.title,
    required this.filter,
    required this.searchInCloud,
    this.messageTypes,
    this.searchStartTime,
    this.searchTimePeriod,
    this.stopBeforeTime,
    this.conversationIdOverride,
    this.conversationTypeOverride,
  }) : super(key: key);

  final String teamId;
  final String title;
  final ChatMessageFilter filter;
  final bool searchInCloud;
  final List<NIMMessageType>? messageTypes;
  final int? searchStartTime;
  final int? searchTimePeriod;
  final int? stopBeforeTime;
  final String? conversationIdOverride;
  final NIMConversationType? conversationTypeOverride;

  @override
  State<TeamCategoryMessageSearchPage> createState() =>
      _TeamCategoryMessageSearchPageState();
}

class _TeamCategoryMessageSearchPageState
    extends State<TeamCategoryMessageSearchPage> {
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
    if (widget.conversationIdOverride?.isNotEmpty == true) {
      _conversationId = widget.conversationIdOverride;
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
      String? localPageToken = reset ? null : _nextPageToken;
      bool localHasMore = true;
      final List<ChatMessage> filteredMessages = [];
      int loopGuard = 0;

      while (mounted && localHasMore) {
        final params = NIMMessageSearchExParams(
          conversationId: _conversationId,
          limit: 30,
          pageToken: localPageToken,
          direction: NIMSearchDirection.V2NIM_SEARCH_DIRECTION_BACKWARD,
          strategy: NIMSearchStrategy.V2NIM_SEARCH_STRATEGY_FTS,
          messageTypes: widget.messageTypes,
          searchStartTime: widget.searchStartTime,
          searchTimePeriod: widget.searchTimePeriod,
        );

        final result = widget.searchInCloud
            ? await NimCore.instance.messageService
                .searchCloudMessagesEx(params)
            : await NimCore.instance.messageService.searchLocalMessages(params);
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

        final int? earliestTime = nimMessages.isEmpty
            ? null
            : nimMessages
                .map((e) => e.createTime ?? 0)
                .reduce((a, b) => a < b ? a : b);

        final converted = await ChatMessageRepo.fillUserInfo(nimMessages);
        converted.sort((a, b) => (b.nimMessage.createTime ?? 0)
            .compareTo(a.nimMessage.createTime ?? 0));

        final newOnes = <ChatMessage>[];
        for (final msg in converted) {
          if (msg.nimMessage.messageType == NIMMessageType.notification) {
            continue;
          }
          final key = _messageKey(msg.nimMessage);
          if (key == null || _messageKeys.contains(key)) {
            continue;
          }
          if (!widget.filter(msg)) {
            continue;
          }
          _messageKeys.add(key);
          newOnes.add(msg);
        }
        filteredMessages.addAll(newOnes);
        final bool stopDueToTime = widget.stopBeforeTime != null &&
            earliestTime != null &&
            earliestTime < widget.stopBeforeTime!;

        localPageToken = result.data?.nextPageToken;
        localHasMore = (localPageToken != null && localPageToken.isNotEmpty) &&
            (result.data?.hasMore ?? false);
        if (stopDueToTime) {
          localHasMore = false;
        }

        final bool reachedEnd =
            !localHasMore || stopDueToTime || nimMessages.isEmpty;
        if (newOnes.isNotEmpty || reachedEnd) {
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
      if (filteredMessages.length < 20 && hasMore) {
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
            ..addAll(filteredMessages);
        } else {
          _messages.addAll(filteredMessages);
        }
        _nextPageToken = nextToken;
        _hasMore = hasMore;
      });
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

  Future<void> _jumpToMessage(ChatMessage item) async {
    if (_conversationId == null) {
      return;
    }
    final conversationType =
        widget.conversationTypeOverride ?? NIMConversationType.team;
    await _popAndNavigateToChat(
      context,
      conversationId: _conversationId!,
      conversationType: conversationType,
      anchor: item.nimMessage,
      teamId: conversationType == NIMConversationType.team ||
              conversationType == NIMConversationType.superTeam
          ? widget.teamId
          : null,
      popCount: 3,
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
          S.of(context).messageSearchEmpty,
          style: const TextStyle(color: Color(0xffb3b7bc), fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildMessageList() {
    final itemCount = _messages.length + (_hasMore ? 1 : 0);
    return ListView.builder(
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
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
