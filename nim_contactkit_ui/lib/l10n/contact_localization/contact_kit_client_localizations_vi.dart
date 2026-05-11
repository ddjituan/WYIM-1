// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'contact_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class ContactKitClientLocalizationsVi extends ContactKitClientLocalizations {
  ContactKitClientLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get contactTitle => 'Danh bạ';

  @override
  String contactNick(String userName) {
    return 'Biệt danh:$userName';
  }

  @override
  String contactAccount(String userName) {
    return 'Tài khoản:$userName';
  }

  @override
  String get contactVerifyMessage => 'Tin nhắn xác minh';

  @override
  String get contactBlackList => 'Danh sách đen';

  @override
  String get contactTeam => 'Nhóm của tôi';

  @override
  String get contactAIUserList => 'Người AI của tôi';

  @override
  String get contactComment => 'Ghi chú';

  @override
  String get contactBirthday => 'Sinh nhật';

  @override
  String get contactPhone => 'Điện thoại';

  @override
  String get contactMail => 'Email';

  @override
  String get contactSignature => 'Chữ ký';

  @override
  String get contactMessageNotice => 'Thông báo tin nhắn';

  @override
  String get contactAddToBlacklist => 'Thêm vào danh sách đen';

  @override
  String get contactChat => 'Trò chuyện';

  @override
  String get contactDelete => 'Xóa bạn';

  @override
  String contactDeleteSpecificFriend(String userName) {
    return 'Xóa liên hệ\"$userName\"';
  }

  @override
  String get contactCancel => 'Hủy';

  @override
  String get contactAddFriend => 'Thêm bạn';

  @override
  String get contactYouWillNeverReceiveAnyMessageFromThosePerson =>
      'Bạn sẽ không nhận tin nhắn từ các liên hệ trong danh sách';

  @override
  String get contactRelease => 'Gỡ bỏ';

  @override
  String get contactUserSelector => 'Chọn người';

  @override
  String contactSureWithCount(String count) {
    return 'Xong($count)';
  }

  @override
  String get contactSelectAsMost => 'Đã đạt giới hạn lựa chọn';

  @override
  String get contactClean => 'Xóa';

  @override
  String get contactAccept => 'Đồng ý';

  @override
  String get contactAccepted => 'Đã đồng ý';

  @override
  String get contactRejected => 'Đã từ chối';

  @override
  String get contactIgnored => 'Đã bỏ qua';

  @override
  String get contactExpired => 'Đã hết hạn';

  @override
  String get contactReject => 'Từ chối';

  @override
  String get contactYouAreNowFriends => 'Tôi đã thêm bạn vào danh sách bạn bè.';

  @override
  String get contactHeIsNowFriends => 'Đã thêm người kia vào danh sách bạn bè.';

  @override
  String contactApplyFrom(String user) {
    return 'Yêu cầu kết bạn từ $user';
  }

  @override
  String contactSomeoneInviteYourJoinTeam(String user, String team) {
    return '$user mời bạn tham gia nhóm \"$team\"';
  }

  @override
  String contactSomeAcceptYourApply(String user) {
    return '$user đã chấp nhận yêu cầu của bạn';
  }

  @override
  String contactSomeRejectYourApply(String user) {
    return '$user đã từ chối yêu cầu của bạn';
  }

  @override
  String contactSomeAcceptYourInvitation(String user) {
    return '$user đã chấp nhận lời mời của bạn';
  }

  @override
  String contactSomeRejectYourInvitation(String user) {
    return '$user đã từ chối lời mời của bạn';
  }

  @override
  String contactSomeAddYourAsFriend(String user) {
    return '$user đã thêm bạn làm bạn';
  }

  @override
  String contactSomeoneApplyJoinTeam(String user, String team) {
    return '$user yêu cầu tham gia $team';
  }

  @override
  String contactSomeRejectYourTeamApply(String user) {
    return '$user đã từ chối yêu cầu vào nhóm của bạn';
  }

  @override
  String get contactSave => 'Lưu';

  @override
  String get contactHaveSendApply => 'Đã gửi yêu cầu';

  @override
  String get systemVerifyMessageEmpty => 'Chưa có tin nhắn xác minh';

  @override
  String get verifyAgreeMessageText =>
      'Tôi đã đồng ý lời mời kết bạn, chúng ta có thể bắt đầu trò chuyện';

  @override
  String get verifyMessageHaveBeenHandled =>
      'Tin nhắn này đã được xử lý trên thiết bị khác';

  @override
  String operationFailed(String code) {
    return 'Thao tác thất bại:$code';
  }

  @override
  String get contactSelectEmptyTip => 'Vui lòng chọn liên hệ';

  @override
  String get contactFriendEmpty => 'Chưa có bạn bè';

  @override
  String get contactUserOnline => 'Trực tuyến';

  @override
  String get contactUserOffline => 'Ngoại tuyến';

  @override
  String get myFriend => 'Bạn bè của tôi';

  @override
  String get aiUsers => 'Người AI';

  @override
  String get aiUsersEmpty => 'Chưa có người AI';

  @override
  String get team => 'Nhóm';

  @override
  String get friend => 'Bạn';

  @override
  String teamJoinApply(String teamName) {
    return 'Yêu cầu tham gia:$teamName';
  }

  @override
  String teamJoinApplyReject(String teamName) {
    return 'Từ chối yêu cầu tham gia:$teamName';
  }

  @override
  String teamJoinInvitation(String teamName) {
    return 'Mời bạn tham gia:$teamName';
  }

  @override
  String teamJoinInvitationReject(String teamName) {
    return 'Từ chối lời mời tham gia:$teamName';
  }

  @override
  String get teamJoinedTip => 'Bạn đã tham gia nhóm';

  @override
  String get teamMemberLimited => 'Số lượng thành viên đạt giới hạn';

  @override
  String get teamMemberAlreadyExist => 'Đã ở trong nhóm';

  @override
  String get teamNotExist => 'Nhóm đã giải tán';

  @override
  String get teamVerifyNoPermission => 'Không có quyền';

  @override
  String get contactNoConversation => 'Chưa có cuộc trò chuyện';

  @override
  String get contactFriendRequestSent => 'Đã gửi yêu cầu kết bạn';

  @override
  String get contactAddFriendSuccess => 'Thêm thành công!';

  @override
  String get contactNoPermissionAddFriend => 'Không có quyền thêm bạn';

  @override
  String get contactServiceException => 'Lỗi dịch vụ';

  @override
  String get contactNoChatHistory => 'Chưa có lịch sử chat';

  @override
  String get contactClearHistorySuccess => 'Đã xóa lịch sử chat';

  @override
  String get contactClearHistoryFailed => 'Xóa lịch sử chat thất bại';

  @override
  String get contactClearHistoryTitle => 'Xóa lịch sử chat';

  @override
  String get contactClearHistoryContent =>
      'Xóa lịch sử chat của cuộc trò chuyện này?';

  @override
  String get contactConfirm => 'Xác nhận';

  @override
  String get contactFindChatContent => 'Tìm nội dung chat';

  @override
  String get contactDoNotDisturb => 'Không làm phiền';

  @override
  String get contactStickConversation => 'Ghim trò chuyện';

  @override
  String get contactBlockUser => 'Chặn người dùng';

  @override
  String get contactClearChatHistory => 'Xóa lịch sử chat';

  @override
  String get contactDeleteFriendAction => 'Xóa bạn';

  @override
  String get contactBlacklistNotice =>
      'Đã thêm vào danh sách đen, bạn sẽ không còn nhận tin nhắn';

  @override
  String get contactNickname => 'Biệt danh';

  @override
  String get contactSendMessage => 'Gửi tin nhắn';

  @override
  String get contactProfileEdit => 'Chỉnh sửa';

  @override
  String get contactSearchHint => 'Tìm kiếm liên hệ';

  @override
  String contactLastOnline(String time) {
    return 'Lần cuối online:$time';
  }

  @override
  String get contactSearchTeamHint => 'Tìm kiếm nhóm';
}
