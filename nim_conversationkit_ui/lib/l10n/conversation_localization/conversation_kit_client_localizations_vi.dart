// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'conversation_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class ConversationKitClientLocalizationsVi
    extends ConversationKitClientLocalizations {
  ConversationKitClientLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get conversationTitle => 'CommsEase IM';

  @override
  String get createAdvancedTeamSuccess => 'Tạo nhóm nâng cao thành công';

  @override
  String get stickTitle => 'Ghim';

  @override
  String get cancelStickTitle => 'Bỏ ghim';

  @override
  String get deleteTitle => 'Xóa';

  @override
  String get recentTitle => 'Trò chuyện gần đây';

  @override
  String get cancelTitle => 'Hủy';

  @override
  String get sureTitle => 'Xác nhận';

  @override
  String sureCountTitle(int size) {
    return 'Xác nhận($size)';
  }

  @override
  String get conversationNetworkErrorTip =>
      'Mạng hiện không khả dụng, hãy kiểm tra cài đặt mạng của bạn.';

  @override
  String get addFriend => 'Thêm bạn';

  @override
  String get addFriendSearchHint => 'Nhập tài khoản';

  @override
  String get addFriendSearchEmptyTips => 'Người dùng không tồn tại';

  @override
  String get createGroupTeam => 'Tạo nhóm';

  @override
  String get createAdvancedTeam => 'Tạo nhóm';

  @override
  String get teamCreateTitle => 'Tạo nhóm';

  @override
  String get teamCreateNameLabel => 'Tên nhóm';

  @override
  String get teamCreateNameHint => 'Vui lòng nhập tên nhóm';

  @override
  String get teamCreateNameEmptyTip => 'Vui lòng nhập tên nhóm';

  @override
  String get teamCreateDefaultName => 'Nhóm của tôi';

  @override
  String teamCreateDefaultNameWithBase(String name) {
    return 'Nhóm của $name';
  }

  @override
  String get teamCreateFailed => 'Tạo nhóm thất bại';

  @override
  String get teamCreateNoPermission => 'Không có quyền tạo nhóm';

  @override
  String get teamCreateOnlyAdvanced => 'Chỉ được phép tạo nhóm nâng cao';

  @override
  String get teamCreateServiceError => 'Lỗi dịch vụ, vui lòng thử lại';

  @override
  String get chatMessageNonsupportType => '[Chưa hỗ trợ loại tin nhắn này]';

  @override
  String get conversationEmpty => 'Chưa có cuộc trò chuyện';

  @override
  String get somebodyAitMe => '[Có người @ tôi]';

  @override
  String get audioMessageType => '[Âm thanh]';

  @override
  String get imageMessageType => '[Ảnh]';

  @override
  String get videoMessageType => '[Video]';

  @override
  String get locationMessageType => '[Vị trí]';

  @override
  String get fileMessageType => '[Tệp]';

  @override
  String get notificationMessageType => '[Thông báo]';

  @override
  String get tipMessageType => '[Nhắc nhở]';

  @override
  String get chatHistoryBrief => '[Lịch sử trò chuyện]';

  @override
  String get joinTeam => 'Tham gia nhóm';

  @override
  String get joinTeamSearchHint => 'Nhập mã nhóm';

  @override
  String get joinTeamSearchEmptyTips => 'Nhóm không tồn tại';

  @override
  String get chatMessageBriefVideoCall => '[Cuộc gọi video]';

  @override
  String get chatMessageBriefAudioCall => '[Cuộc gọi thoại]';

  @override
  String get draftPrefix => '[Bản nháp]';

  @override
  String get stickerMessageType => '[Nhãn dán]';

  @override
  String get nameCardMessageType => '[Danh thiếp]';

  @override
  String get pinReorderTitle => 'Sắp xếp ghim';

  @override
  String get pinReorderDone => 'Xong';

  @override
  String get pinReorderPending =>
      'Đã lưu thứ tự trên thiết bị. Đang chờ đồng bộ.';

  @override
  String get pinReorderFailed => 'Không lưu được thứ tự ghim';
}
