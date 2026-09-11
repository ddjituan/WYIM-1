// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:common/avatar.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/search_page.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit_ui/helper/display_name_extensions.dart';
import 'package:nim_chatkit/router/imkit_router.dart';
import 'package:nim_chatkit/router/imkit_router_constants.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit/model/friend_search_info.dart';
import 'package:nim_chatkit/model/hit_type.dart';
import 'package:nim_chatkit/model/team_search_info.dart';
import 'package:nim_chatkit/repo/search_repo.dart';
import 'package:nim_chatkit/repo/text_search.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit_ui/helper/desktop_navigation_helper.dart';
import 'package:nim_chatkit_ui/view/history/chat_history_date_message_page.dart';
import 'package:nim_chatkit_ui/view/history/chat_history_image_message_page.dart';
import 'package:nim_chatkit_ui/view/history/chat_history_video_message_page.dart';
import 'package:nim_searchkit_ui/model/new_search_info.dart';
import 'package:nim_searchkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart' as ChatS;

import '../l10n/S.dart';
import '../search_kit_client.dart';

class SearchKitGlobalSearchPage extends StatefulWidget {
  const SearchKitGlobalSearchPage(
      {Key? key,
      this.conversationId,
      this.initialKeyword,
      this.flattenMessages = false,
      this.conversationName,
      this.conversationType})
      : super(key: key);

  final String? conversationId;
  final String? initialKeyword;
  final bool flattenMessages;
  final String? conversationName;
  final NIMConversationType? conversationType;

  @override
  State<StatefulWidget> createState() => _SearchKitGlobalState();
}

class _SearchKitGlobalState extends State<SearchKitGlobalSearchPage> {
  bool get _scopedConversationSearch =>
      widget.conversationId?.isNotEmpty == true;

  bool get _isScopedP2PSearch {
    if (!_scopedConversationSearch) {
      return false;
    }
    final conversationId = widget.conversationId;
    if (conversationId == null || conversationId.isEmpty) {
      return false;
    }
    final type =
        widget.conversationType ?? _inferConversationType(null, conversationId);
    return type == NIMConversationType.p2p;
  }

  bool searchInCloud = false;

  String? get _conversationDetailHintText {
    if (!_scopedConversationSearch) {
      return null;
    }
    final String? name = widget.conversationName?.trim();
    if (name == null || name.isEmpty) {
      return null;
    }
    final type = widget.conversationType;
    final bool isGroup = type == NIMConversationType.team ||
        type == NIMConversationType.superTeam;
    return isGroup
        ? S.of(context).searchConversationGroupHint(name)
        : S.of(context).searchConversationP2pHint(name);
  }

  @override
  initState() {
    super.initState();
  }

  @override
  dispose() {
    super.dispose();
  }

  Future<List<CustomSearchInfo>> _search(String text) async {
    final keyword = text.trim();
    if (keyword.isEmpty) {
      return [];
    }

    if (_scopedConversationSearch) {
      final bool flattenMessages =
          widget.flattenMessages || _scopedConversationSearch;
      return await _searchMessage(keyword,
          conversationId: widget.conversationId, flatten: flattenMessages);
    }

    return [
      ...(await SearchRepo.instance.searchFriend(keyword))
          .toCustomSearchInfoList(),
      ...(await SearchRepo.instance.searchTeam(keyword))
          .toCustomSearchInfoList(),
      ...(await _searchMessage(keyword))
    ];
  }

  Future<List<CustomSearchInfo>> _searchMessage(String text,
      {String? conversationId, bool flatten = false}) async {
    final decryptText = Encrypt.shared.encrypt(text);
    final params = NIMMessageSearchExParams(
      keywordList: [decryptText],
      conversationId: conversationId,
    );
    final result = searchInCloud
        ? await NimCore.instance.messageService.searchCloudMessagesEx(params)
        : await NimCore.instance.messageService.searchLocalMessages(params);

    if (result.isSuccess && result.data != null) {
      List<CustomSearchInfo> messageSearchList = List.empty(growable: true);
      for (NIMMessageSearchItem item in result.data?.items ?? []) {
        final convResult = await NimCore.instance.localConversationService
            .getConversation(item.conversationId);
        final conv = convResult.data;
        final displayName =
            await _resolveConversationDisplayName(conv, item.conversationId);

        if (flatten) {
          for (final message in item.messages ?? const <NIMMessage>[]) {
            final senderName = await _resolveSenderDisplayName(message,
                conversation: conv, conversationId: item.conversationId);
            messageSearchList.add(CustomSearchInfo.fromMessageSearch(item, text,
                conv: conv,
                message: message,
                displayName: displayName,
                scoped: true,
                senderName: senderName));
          }
        } else {
          final NIMMessage? firstMessage =
              (item.messages?.isNotEmpty == true) ? item.messages!.first : null;
          final String? senderName = firstMessage != null
              ? await _resolveSenderDisplayName(firstMessage,
                  conversation: conv, conversationId: item.conversationId)
              : null;
          messageSearchList.add(CustomSearchInfo.fromMessageSearch(item, text,
              conv: conv,
              message: item.count == 1 ? firstMessage : null,
              displayName: displayName,
              senderName: senderName));
        }
      }
      return messageSearchList;
    } else {
      return [];
    }
  }

  Future<ContactInfo?> _safeGetContact(String accountId) async {
    if (accountId.isEmpty) {
      return null;
    }
    if (!getIt.isRegistered<ContactProvider>()) {
      return null;
    }
    try {
      ContactProvider provider = getIt<ContactProvider>();
      ContactInfo? contact = provider.getContactInCache(accountId);
      contact ??= await provider.getContact(accountId,
          needRefresh: false, needFriend: false);
      return contact;
    } catch (_) {
      return null;
    }
  }

  Future<String> _resolveConversationDisplayName(
      NIMConversation? conversation, String conversationId) async {
    if (conversation?.type == NIMConversationType.team) {
      return conversation?.name?.isNotEmpty == true
          ? conversation!.name!
          : conversation?.conversationId.split("|").last ?? conversationId;
    }

    final String accountId = _extractAccountId(conversationId);
    if (accountId.isEmpty) {
      return conversation?.name ?? conversationId;
    }

    final contact = await _safeGetContact(accountId);
    if (contact != null) {
      if (contact.friend?.alias?.isNotEmpty == true) {
        return contact.friend!.alias!;
      }
      if (contact.user.name?.isNotEmpty == true) {
        return contact.user.name!;
      }
      if (contact.user.accountId?.isNotEmpty == true) {
        return contact.user.accountId!;
      }
    }

    if (conversation?.name?.isNotEmpty == true) {
      return conversation!.name!;
    }

    return accountId;
  }

  Future<String> _resolveUserDisplayName(String accountId,
      {bool allowAlias = true}) async {
    if (accountId.isEmpty) {
      return accountId;
    }
    final contact = await _safeGetContact(accountId);
    if (contact != null) {
      if (allowAlias && contact.friend?.alias?.isNotEmpty == true) {
        return contact.friend!.alias!;
      }
      if (contact.user.name?.isNotEmpty == true) {
        return contact.user.name!;
      }
      if (contact.user.accountId?.isNotEmpty == true) {
        return contact.user.accountId!;
      }
    }
    return accountId;
  }

  Future<String> _resolveTeamMemberDisplayName(String teamId, String accountId,
      {NIMConversationType? conversationType}) async {
    if (teamId.isEmpty || accountId.isEmpty) {
      return accountId;
    }

    final contact = await _safeGetContact(accountId);
    if (contact?.friend?.alias?.isNotEmpty == true) {
      return contact!.friend!.alias!;
    }

    final teamType = conversationType == NIMConversationType.superTeam
        ? NIMTeamType.typeSuper
        : NIMTeamType.typeNormal;

    try {
      final memberResult = await NimCore.instance.teamService
          .getTeamMemberListByIds(teamId, teamType, [accountId]);
      if (memberResult.isSuccess &&
          memberResult.data?.isNotEmpty == true &&
          memberResult.data!.first.teamNick?.isNotEmpty == true) {
        return memberResult.data!.first.teamNick!;
      }
    } catch (_) {
      // ignore member fetch failure
    }

    if (contact?.user.name?.isNotEmpty == true) {
      return contact!.user.name!;
    }
    if (contact?.user.accountId?.isNotEmpty == true) {
      return contact!.user.accountId!;
    }
    return accountId;
  }

  Future<String> _resolveSenderDisplayName(NIMMessage message,
      {NIMConversation? conversation, required String conversationId}) async {
    if (message.isSelf == true) {
      return S.of(context).searchSelfDisplayName;
    }

    final senderId = message.senderId ?? '';
    if (senderId.isEmpty) {
      return '';
    }

    final NIMConversationType? convType =
        conversation?.type ?? message.conversationType;

    if (convType == NIMConversationType.team ||
        convType == NIMConversationType.superTeam) {
      final teamId = conversation?.conversationId.split('|').last ??
          _extractAccountId(conversationId);
      return await _resolveTeamMemberDisplayName(teamId, senderId,
          conversationType: convType);
    }

    return await _resolveUserDisplayName(senderId);
  }

  String _extractAccountId(String conversationId) {
    if (conversationId.isEmpty) {
      return '';
    }
    final parts = conversationId.split('|');
    if (parts.length >= 2) {
      return parts[1];
    }
    return conversationId;
  }

  NIMConversationType _inferConversationType(
      NIMConversation? conversation, String conversationId) {
    if (conversation != null) {
      return conversation.type;
    }
    final prefix = conversationId.split('|').first;
    switch (prefix) {
      case 'team':
        return NIMConversationType.team;
      case 'superTeam':
        return NIMConversationType.superTeam;
      default:
        return NIMConversationType.p2p;
    }
  }

  Widget _buildQuickEntry(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      children: [
        Text(
          ChatS.S.of(context).groupQuickSearch,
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
              label: ChatS.S.of(context).messageSearchEntryDate,
              onTap: () => _openDateSearch(context),
            ),
            _quickEntryButton(
              label: ChatS.S.of(context).historyImageTitle,
              onTap: () => _openImageSearch(context),
            ),
            _quickEntryButton(
              label: ChatS.S.of(context).chatMessagePickVideo,
              onTap: () => _openVideoSearch(context),
            ),
          ],
        ),
      ],
    );
  }

  Widget _quickEntryButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: '#337EFF'.toColor(),
          ),
        ),
      ),
    );
  }

  Future<void> _openDateSearch(BuildContext context) async {
    final selection = await NavigationHelper.pushPage<_DateSearchSelection?>(
      context,
      (_) => const _DateSearchPickerPage(),
    );
    if (selection == null || !mounted) {
      return;
    }

    final conversationId = widget.conversationId;
    if (conversationId == null || conversationId.isEmpty || !mounted) {
      return;
    }

    await NavigationHelper.pushPage(
      context,
      (_) => ChatHistoryDateMessagePage(
        teamId: _extractAccountId(conversationId),
        conversationId: conversationId,
        conversationType: NIMConversationType.p2p,
        searchInCloud: searchInCloud,
        searchStartTime: selection.searchStartTime,
        searchTimePeriod: selection.searchTimePeriod,
      ),
    );
  }

  Future<void> _openImageSearch(BuildContext context) {
    final conversationId = widget.conversationId;
    if (conversationId == null || conversationId.isEmpty) {
      return Future.value();
    }
    return NavigationHelper.pushPage(
      context,
      (_) => ChatHistoryImageMessagePage(
        conversationId: conversationId,
        conversationType: NIMConversationType.p2p,
      ),
    );
  }

  Future<void> _openVideoSearch(BuildContext context) {
    final conversationId = widget.conversationId;
    if (conversationId == null || conversationId.isEmpty) {
      return Future.value();
    }
    return NavigationHelper.pushPage(
      context,
      (_) => ChatHistoryVideoMessagePage(
        conversationId: conversationId,
        conversationType: NIMConversationType.p2p,
      ),
    );
  }

  Widget _buildItem(BuildContext context, CustomSearchInfo currentItem,
      CustomSearchInfo? lastItem, String keyword) {
    RecordHitInfo record = currentItem.hitInfo!;
    TextStyle normalStyle = TextStyle(fontSize: 16, color: '#333333'.toColor());
    TextStyle highStyle = TextStyle(fontSize: 16, color: '#337EFF'.toColor());
    final String trimmedKeyword = keyword.trim();
    final String lowerKeyword = trimmedKeyword.toLowerCase();

    List<TextSpan> _buildHighlightSpans(
        String text, TextStyle textStyle, TextStyle highlightStyle) {
      if (trimmedKeyword.isEmpty) {
        return [TextSpan(text: text, style: textStyle)];
      }
      final List<TextSpan> spans = <TextSpan>[];
      final String lowerText = text.toLowerCase();
      int searchStart = 0;
      while (true) {
        final int matchIndex = lowerText.indexOf(lowerKeyword, searchStart);
        if (matchIndex < 0) {
          if (searchStart < text.length) {
            spans.add(
                TextSpan(text: text.substring(searchStart), style: textStyle));
          }
          break;
        }
        if (matchIndex > searchStart) {
          spans.add(TextSpan(
              text: text.substring(searchStart, matchIndex), style: textStyle));
        }
        final int highlightEnd = matchIndex + trimmedKeyword.length;
        spans.add(TextSpan(
            text: text.substring(matchIndex, highlightEnd),
            style: highlightStyle));
        searchStart = highlightEnd;
      }
      if (spans.isEmpty) {
        spans.add(TextSpan(text: text, style: textStyle));
      }
      return spans;
    }

    Widget _buildHighlightedText(
        String text, TextStyle textStyle, TextStyle highlightStyle) {
      if (text.isEmpty) {
        return const SizedBox.shrink();
      }
      final bool hasHighlight = trimmedKeyword.isNotEmpty &&
          text.toLowerCase().contains(lowerKeyword);
      if (!hasHighlight) {
        return Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textStyle,
        );
      }
      return RichText(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
            children: _buildHighlightSpans(text, textStyle, highlightStyle)),
      );
    }

    String _getTitle() {
      switch (currentItem.type) {
        case CustomSearchType.contact:
          return S.of(context).searchSearchFriend;
        case CustomSearchType.normalTeam:
        case CustomSearchType.advancedTeam:
          return S.of(context).searchSectionGroup;
        case CustomSearchType.message:
          return S.of(context).searchSectionMessage;
      }
    }

    String _buildSectionTitle() {
      final baseTitle = _getTitle();
      if (currentItem.type != CustomSearchType.message) {
        return baseTitle;
      }
      final hint = _conversationDetailHintText;
      if (hint == null) {
        return baseTitle;
      }
      return '$baseTitle  $hint';
    }

    Widget _getContactWidget() {
      ContactInfo contact = (currentItem.oldInfo as FriendSearchInfo).contact;

      final String primaryName = contact.getName(needAlias: false);
      final String visiblePrimaryName =
          contact.getVisibleName(needAlias: false);
      final String? alias = contact.friend?.alias?.isNotEmpty == true
          ? contact.friend!.alias
          : null;
      final String account = contact.user.accountId ?? '';

      final TextStyle secondaryStyle =
          TextStyle(fontSize: 12, color: '#333333'.toColor());
      final TextStyle secondaryHighlightStyle =
          secondaryStyle.copyWith(color: '#337EFF'.toColor());

      final List<Widget> infoWidgets = [];

      if (alias != null && alias.isNotEmpty) {
        infoWidgets.add(_buildHighlightedText(alias, normalStyle, highStyle));

        infoWidgets.add(const SizedBox(height: 4));

        final bool highlightName = trimmedKeyword.isNotEmpty &&
            primaryName.toLowerCase().contains(lowerKeyword);

        if (highlightName) {
          infoWidgets.add(RichText(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(children: [
              TextSpan(
                  text: S.of(context).searchNicknamePrefix,
                  style: secondaryStyle),
              ..._buildHighlightSpans(
                  primaryName, secondaryStyle, secondaryHighlightStyle),
            ]),
          ));
        } else {
          infoWidgets.add(Text(
            S.of(context).searchNicknameWithValue(visiblePrimaryName),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: secondaryStyle,
          ));
        }
      } else {
        infoWidgets.add(
            _buildHighlightedText(visiblePrimaryName, normalStyle, highStyle));
      }

      final bool shouldShowAccountLine =
          currentItem.hitType == HitType.account &&
              account.isNotEmpty &&
              account != primaryName;
      if (shouldShowAccountLine) {
        if (infoWidgets.isNotEmpty) {
          infoWidgets.add(const SizedBox(height: 4));
        }
        final bool highlightAccount = trimmedKeyword.isNotEmpty &&
            account.toLowerCase().contains(lowerKeyword);
        if (highlightAccount) {
          infoWidgets.add(RichText(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
                children: _buildHighlightSpans(
                    account, secondaryStyle, secondaryHighlightStyle)),
          ));
        } else {
          infoWidgets.add(Text(
            account,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: secondaryStyle,
          ));
        }
      }

      return InkWell(
        onTap: () async {
          final targetAccount = contact.user.accountId;
          if (targetAccount == null || targetAccount.isEmpty) {
            return;
          }

          if (NavigationHelper.isDesktop) {
            final registry = DesktopNavigatorRegistry.instance;
            if (registry.navigator != null) {
              await registry.navigateToChat(userID: targetAccount);
              if (!mounted) {
                return;
              }
              Navigator.of(context).pop();
              return;
            }

            final result = await NimCore.instance.conversationIdUtil
                .p2pConversationId(targetAccount);
            final conversationId = result.data;
            if (conversationId == null) {
              return;
            }
            goToChatAndKeepHome(
              context,
              conversationId,
              NIMConversationType.p2p,
            );
            return;
          }

          goToP2pChat(context, targetAccount);
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CustomAvatar(
              avatar: contact.user.avatar,
              name: contact.getName(),
              width: 36,
              height: 36,
              bgCode: CustomAvatarColor.avatarColor(
                  content: contact.user.accountId),
            ),
            Expanded(
              child: Container(
                  margin: const EdgeInsets.only(left: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: infoWidgets,
                  )),
            ),
          ],
        ),
      );
    }

    Widget _getTeamWidget() {
      NIMTeam team = (currentItem.oldInfo as TeamSearchInfo).team;
      return InkWell(
        onTap: () async {
          final value = await NimCore.instance.teamService
              .getTeamInfo(team.teamId, NIMTeamType.typeNormal);
          if (value.isSuccess &&
              value.data != null &&
              value.data!.isValidTeam == true) {
            if (NavigationHelper.isDesktop) {
              final result = await NimCore.instance.conversationIdUtil
                  .teamConversationId(team.teamId);
              final conversationId = result.data;
              if (conversationId == null) {
                return;
              }
              final conversationType = team.teamType == NIMTeamType.typeSuper
                  ? NIMConversationType.superTeam
                  : NIMConversationType.team;
              final registry = DesktopNavigatorRegistry.instance;
              if (registry.navigator != null) {
                await registry.navigateToChat(
                  groupID: team.teamId,
                  conversationId: conversationId,
                  conversationType: conversationType,
                );
                if (!mounted) {
                  return;
                }
                Navigator.of(context).pop();
                return;
              }
              goToChatAndKeepHome(
                context,
                conversationId,
                conversationType,
              );
              return;
            }
            goToTeamChat(context, team.teamId);
          } else {
            showCommonDialog(
                context: context,
                title: S.of(context).searchTeamLeave,
                content: S.of(context).searchTeamDismissOrLeave);
          }
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CustomAvatar(
              avatar: team.avatar,
              name: team.name,
              width: 32,
              height: 32,
              bgCode: CustomAvatarColor.avatarColor(content: team.teamId),
            ),
            Expanded(
              child: Container(
                  margin: const EdgeInsets.only(left: 12),
                  child: RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(children: [
                      if (record.start > 0)
                        TextSpan(
                          text: team.name.substring(0, record.start),
                          style: normalStyle,
                        ),
                      TextSpan(
                          text: team.name.substring(record.start, record.end),
                          style: highStyle),
                      if (record.end <= team.name.length - 1)
                        TextSpan(
                            text: team.name.substring(record.end),
                            style: normalStyle)
                    ]),
                  )),
            )
          ],
        ),
      );
    }

    Widget _getMessageWidget() {
      NIMMessageSearchItem item = currentItem.messageItem!;
      NIMConversation? conv = currentItem.conversation;
      final bool showAggregate =
          currentItem.isMessageAggregate && (item.count > 1);
      final NIMMessage? targetMessage = currentItem.singleMessage ??
          (item.messages?.isNotEmpty == true ? item.messages!.first : null);
      final TextStyle secondaryStyle =
          TextStyle(fontSize: 12, color: '#333333'.toColor());

      Widget _buildMessageContent() {
        if (showAggregate) {
          final String firstLine = currentItem.conversationDisplayName ??
              conv?.name ??
              _extractAccountId(item.conversationId);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHighlightedText(firstLine, normalStyle, highStyle),
              const SizedBox(height: 4),
              Text(
                S.of(context).searchRelatedMessageCount(item.count),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: secondaryStyle,
              ),
            ],
          );
        }

        final String messageText =
            Encrypt.shared.decrypt(targetMessage?.text ?? '');
        final String senderName = currentItem.senderDisplayName ?? '';
        final bool hasSender = senderName.isNotEmpty;
        final String displayText = hasSender
            ? '$senderName：${messageText.isNotEmpty ? messageText : ''}'
            : messageText;
        return _buildHighlightedText(displayText, normalStyle, highStyle);
      }

      Future<void> _openMessageResult() async {
        if (showAggregate) {
          final NIMConversationType conversationType =
              _inferConversationType(conv, item.conversationId);
          final String conversationName = currentItem.conversationDisplayName ??
              conv?.name ??
              _extractAccountId(item.conversationId);
          final arguments = {
            'conversationId': item.conversationId,
            'keyword': keyword,
            'flattenMessages': true,
            'conversationType': conversationType,
            'conversationName': conversationName,
          };
          if (IMKitRouter.instance.enableGoRouter) {
            if (NavigationHelper.isDesktop) {
              context.pushReplacementNamed(
                RouterConstants.PATH_GLOBAL_SEARCH_PAGE,
                extra: arguments,
              );
              return;
            } else {
              await context.pushNamed(
                RouterConstants.PATH_GLOBAL_SEARCH_PAGE,
                extra: arguments,
              );
            }
          } else {
            if (NavigationHelper.isDesktop) {
              await NavigationHelper.pushReplacementNamed(
                context,
                RouterConstants.PATH_GLOBAL_SEARCH_PAGE,
                arguments: arguments,
              );
              return;
            } else {
              await NavigationHelper.pushNamed(
                context,
                RouterConstants.PATH_GLOBAL_SEARCH_PAGE,
                arguments: arguments,
              );
              return;
            }
          }
          return;
        }

        if (targetMessage == null) {
          return;
        }

        final NIMConversationType conversationType =
            targetMessage.conversationType ??
                _inferConversationType(conv, item.conversationId);
        final Map<String, Object?> arguments = {
          'conversationId': item.conversationId,
          'conversationType': conversationType,
          'anchor': targetMessage,
        };

        if (NavigationHelper.isDesktop) {
          final registry = DesktopNavigatorRegistry.instance;
          if (registry.navigator != null) {
            await registry.navigateToChat(
              conversationId: item.conversationId,
              conversationType: conversationType,
              anchor: targetMessage,
            );
            if (!mounted) {
              return;
            }
            Navigator.of(context).pop();
            return;
          }
          goToChatAndKeepHome(
            context,
            item.conversationId,
            conversationType,
            message: targetMessage,
          );
          return;
        }

        if (IMKitRouter.instance.enableGoRouter) {
          await context.pushNamed(
            RouterConstants.PATH_CHAT_PAGE,
            extra: arguments,
          );
        } else {
          await NavigationHelper.pushNamed(
            context,
            RouterConstants.PATH_CHAT_PAGE,
            arguments: arguments,
          );
        }
      }

      return InkWell(
        onTap: _openMessageResult,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CustomAvatar(
              avatar: conv?.avatar,
              name: conv?.name,
              width: 32,
              height: 32,
              bgCode: CustomAvatarColor.avatarColor(
                  content: _extractAccountId(item.conversationId)),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(left: 12),
                child: _buildMessageContent(),
              ),
            )
          ],
        ),
      );
    }

    TextStyle titleStyle = TextStyle(fontSize: 14, color: '#B3B7BC'.toColor());

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (lastItem == null || lastItem.type != currentItem.type) ...[
            Text(
              _buildSectionTitle(),
              style: titleStyle,
            ),
            Container(
              height: 1,
              color: '#DBE0E8'.toColor(),
              margin: const EdgeInsets.only(bottom: 8, top: 8),
            )
          ],
          if (currentItem.type == CustomSearchType.contact) _getContactWidget(),
          if (currentItem.type == CustomSearchType.normalTeam ||
              currentItem.type == CustomSearchType.advancedTeam)
            _getTeamWidget(),
          if (currentItem.type == CustomSearchType.message) _getMessageWidget(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SearchPage(
      key: widget.key,
      title: S.of(context).messageSearchTitle,
      searchHint: widget.conversationId == null
          ? S.of(context).searchSearchHit
          : S.of(context).messageSearchHint,
      keyword: widget.initialKeyword,
      builder: (context, keyword) {
        if (keyword.isEmpty && widget.conversationId == null) {
          return Column(
            children: [
              Text(
                S.of(context).searchSupportHint,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: '#8F9399'.toColor(),
                ),
              ),
              if (getIt<IMLoginService>().userInfo?.gender ==
                  CustomUserType.admin) ...[
                const SizedBox(
                  height: 12,
                ),
                SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        searchInCloud = !searchInCloud;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: CommonColors.color_337eff,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      searchInCloud
                          ? S.of(context).searchToggleLocal
                          : S.of(context).searchToggleCloud,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ],
          );
        } else if (keyword.isEmpty && _isScopedP2PSearch) {
          return _buildQuickEntry(context);
        } else {
          return FutureBuilder<List<CustomSearchInfo>>(
              future: _search(keyword),
              builder: (context, snapShot) {
                List<CustomSearchInfo> searchList =
                    snapShot.data ?? List.empty();
                if (searchList.isEmpty) {
                  return Column(
                    children: [
                      const SizedBox(
                        height: 68,
                      ),
                      CommonSvgPicture.asset(
                        'images/ic_search_empty.svg',
                        package: kPackage,
                      ),
                      const SizedBox(
                        height: 18,
                      ),
                    ],
                  );
                } else {
                  return ListView.builder(
                      itemCount: searchList.length,
                      itemBuilder: (context, index) {
                        CustomSearchInfo currentItem = searchList[index];
                        var lastItem = index > 0 ? searchList[index - 1] : null;
                        return _buildItem(
                            context, currentItem, lastItem, keyword);
                      });
                }
              });
        }
      },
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
    final s = ChatS.S.of(context);
    final localeName = s.localeName;
    final localeParts = localeName.split('_');
    final pickerLocale = Locale.fromSubtags(
      languageCode: localeParts.first,
      countryCode: localeParts.length > 1 ? localeParts[1] : null,
    );
    final now = DateTime.now();
    final firstDate = DateTime(now.year - 5, 1, 1);
    final lastDate = DateTime(now.year, now.month, now.day);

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
