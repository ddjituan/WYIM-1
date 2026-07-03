// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'search_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SearchKitClientLocalizationsEn extends SearchKitClientLocalizations {
  SearchKitClientLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get searchSearch => 'Search';

  @override
  String get searchSearchHit => 'Please input your key word';

  @override
  String get messageSearchTitle => 'Search History';

  @override
  String get messageSearchHint => 'Search chat content';

  @override
  String get searchSearchFriend => 'Friend';

  @override
  String get searchSearchNormalTeam => 'Normal team';

  @override
  String get searchSearchAdvanceTeam => 'Advance Team';

  @override
  String get searchEmptyTips => 'This user not exist';

  @override
  String get searchTeamLeave => 'Leave Team';

  @override
  String get searchTeamDismissOrLeave => 'Dismiss or leave team';

  @override
  String get searchSupportHint =>
      'You can search contact notes, nicknames, team names, and full chat history.';

  @override
  String searchConversationGroupHint(Object name) {
    return 'Related chat history of group $name';
  }

  @override
  String searchConversationP2pHint(Object name) {
    return 'Chat history related to $name';
  }

  @override
  String get searchSectionGroup => 'Group';

  @override
  String get searchSectionMessage => 'Messages';

  @override
  String get searchNicknamePrefix => 'Nickname: ';

  @override
  String searchNicknameWithValue(Object name) {
    return 'Nickname: $name';
  }

  @override
  String searchRelatedMessageCount(int count) {
    return '$count related messages';
  }

  @override
  String get searchScopedHint =>
      'Please enter the full sentence you want to search';

  @override
  String get searchToggleLocal => 'Switch to local search';

  @override
  String get searchToggleCloud => 'Switch to cloud search';

  @override
  String get searchSelfDisplayName => 'Me';
}
