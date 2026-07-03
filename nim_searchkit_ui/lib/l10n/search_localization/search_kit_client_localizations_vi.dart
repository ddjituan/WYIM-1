// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'search_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class SearchKitClientLocalizationsVi extends SearchKitClientLocalizations {
  SearchKitClientLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get searchSearch => 'Tìm kiếm';

  @override
  String get searchSearchHit => 'Nhập từ khóa cần tìm';

  @override
  String get messageSearchTitle => 'Lịch sử';

  @override
  String get messageSearchHint => 'Tìm nội dung chat';

  @override
  String get searchSearchFriend => 'Bạn bè';

  @override
  String get searchSearchNormalTeam => 'Nhóm thảo luận';

  @override
  String get searchSearchAdvanceTeam => 'Nhóm nâng cao';

  @override
  String get searchEmptyTips => 'Người dùng không tồn tại';

  @override
  String get searchTeamLeave => 'Rời nhóm';

  @override
  String get searchTeamDismissOrLeave =>
      'Bạn đã bị xóa khỏi nhóm hoặc nhóm đã giải tán';

  @override
  String get searchSupportHint =>
      'Hỗ trợ tìm ghi chú liên hệ, biệt danh, tên nhóm và toàn bộ lịch sử chat';

  @override
  String searchConversationGroupHint(Object name) {
    return 'Lịch sử chat liên quan của nhóm $name';
  }

  @override
  String searchConversationP2pHint(Object name) {
    return 'Lịch sử chat liên quan với $name';
  }

  @override
  String get searchSectionGroup => 'Nhóm';

  @override
  String get searchSectionMessage => 'Tin nhắn';

  @override
  String get searchNicknamePrefix => 'Biệt danh: ';

  @override
  String searchNicknameWithValue(Object name) {
    return 'Biệt danh: $name';
  }

  @override
  String searchRelatedMessageCount(int count) {
    return '$count tin nhắn liên quan';
  }

  @override
  String get searchScopedHint => 'Nhập đầy đủ câu bạn muốn tìm';

  @override
  String get searchToggleLocal => 'Chuyển sang tìm cục bộ';

  @override
  String get searchToggleCloud => 'Chuyển sang tìm trên đám mây';

  @override
  String get searchSelfDisplayName => 'Tôi';
}
