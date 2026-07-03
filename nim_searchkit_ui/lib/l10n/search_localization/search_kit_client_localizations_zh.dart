// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'search_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class SearchKitClientLocalizationsZh extends SearchKitClientLocalizations {
  SearchKitClientLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get searchSearch => '搜索';

  @override
  String get searchSearchHit => '请输入你要搜索的关键字';

  @override
  String get messageSearchTitle => '历史记录';

  @override
  String get messageSearchHint => '搜索聊天内容';

  @override
  String get searchSearchFriend => '好友';

  @override
  String get searchSearchNormalTeam => '讨论组';

  @override
  String get searchSearchAdvanceTeam => '高级群';

  @override
  String get searchEmptyTips => '该用户不存在';

  @override
  String get searchTeamLeave => '离开群组';

  @override
  String get searchTeamDismissOrLeave => '您已被移除群组或群组已解散';

  @override
  String get searchSupportHint => '支持搜索联系人备注、昵称、群组名称、完整聊天记录';

  @override
  String searchConversationGroupHint(Object name) {
    return '群组 $name 的相关聊天记录';
  }

  @override
  String searchConversationP2pHint(Object name) {
    return '与 $name 的相关聊天记录';
  }

  @override
  String get searchSectionGroup => '群组';

  @override
  String get searchSectionMessage => '消息';

  @override
  String get searchNicknamePrefix => '昵称: ';

  @override
  String searchNicknameWithValue(Object name) {
    return '昵称: $name';
  }

  @override
  String searchRelatedMessageCount(int count) {
    return '共$count条相关消息';
  }

  @override
  String get searchScopedHint => '请输入你要搜索的完整一句话';

  @override
  String get searchToggleLocal => '切换本地搜索';

  @override
  String get searchToggleCloud => '切换云端搜索';

  @override
  String get searchSelfDisplayName => '我';
}
