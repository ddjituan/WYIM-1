// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'team_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class TeamKitClientLocalizationsVi extends TeamKitClientLocalizations {
  TeamKitClientLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get teamSettingTitle => 'Cài đặt';

  @override
  String get teamInfoTitle => 'Thông tin nhóm';

  @override
  String get teamGroupInfoTitle => 'Thông tin nhóm thảo luận';

  @override
  String get teamNameTitle => 'Tên nhóm';

  @override
  String get teamGroupNameTitle => 'Tên nhóm thảo luận';

  @override
  String get teamMemberTitle => 'Thành viên nhóm';

  @override
  String get teamGroupMemberTitle => 'Thành viên nhóm thảo luận';

  @override
  String get teamIconTitle => 'Ảnh nhóm';

  @override
  String get teamGroupIconTitle => 'Ảnh nhóm thảo luận';

  @override
  String get teamIntroduceTitle => 'Giới thiệu nhóm';

  @override
  String get teamMyNicknameTitle => 'Biệt danh của tôi trong nhóm';

  @override
  String get teamMark => 'Đã ghim';

  @override
  String get teamHistory => 'Lịch sử';

  @override
  String get teamMessageTip => 'Bật thông báo';

  @override
  String get teamSessionPin => 'Ghim trò chuyện';

  @override
  String get teamMute => 'Tắt tiếng nhóm';

  @override
  String get teamInviteOtherPermission => 'Ai có thể thêm thành viên';

  @override
  String get teamUpdateInfoPermission => 'Ai có thể chỉnh sửa thông tin nhóm';

  @override
  String get teamNeedAgreedWhenBeInvitedPermission =>
      'Cần được mời đồng ý hay không';

  @override
  String get teamAdvancedDismiss => 'Giải tán nhóm';

  @override
  String get teamAdvancedQuit => 'Rời nhóm';

  @override
  String get teamGroupQuit => 'Rời nhóm thảo luận';

  @override
  String get teamDefaultIcon => 'Chọn biểu tượng mặc định';

  @override
  String get teamAllMember => 'Tất cả';

  @override
  String get teamOwner => 'Chủ nhóm';

  @override
  String get teamUpdateIcon => 'Đổi ảnh nhóm';

  @override
  String get teamCancel => 'Hủy';

  @override
  String get teamConfirm => 'Xác nhận';

  @override
  String get teamQuitAdvancedTeamQuery => 'Bạn có muốn rời nhóm?';

  @override
  String get teamQuitGroupTeamQuery => 'Bạn có muốn rời nhóm thảo luận?';

  @override
  String get teamDismissAdvancedTeamQuery => 'Bạn có muốn giải tán nhóm?';

  @override
  String get teamSave => 'Lưu';

  @override
  String get teamSearchMember => 'Tìm thành viên';

  @override
  String get teamNoPermission => 'Không có quyền';

  @override
  String get teamNameMustNotEmpty => 'Tên nhóm không được để trống';

  @override
  String get teamManage => 'Quản lý nhóm';

  @override
  String get teamAitPermission => 'Ai có thể @all';

  @override
  String get teamManager => 'Quản trị viên';

  @override
  String get teamAddManagers => 'Thêm quản trị viên';

  @override
  String get teamOwnerManager => 'Chủ nhóm và quản trị viên';

  @override
  String get teamMemberRemove => 'Xóa';

  @override
  String get teamRemoveConfirm => 'Xác nhận xóa';

  @override
  String get teamRemoveConfirmContent =>
      'Xóa sẽ mất quyền quản trị của thành viên này';

  @override
  String get teamSettingFailed => 'Thiết lập thất bại';

  @override
  String get teamMsgAitAllPrivilegeIsAll =>
      'Quyền @mọi người cập nhật cho tất cả';

  @override
  String get teamMsgAitAllPrivilegeIsOwner =>
      'Quyền @mọi người cập nhật cho chủ nhóm và quản trị viên';

  @override
  String get teamManagers => 'Quản trị viên nhóm';

  @override
  String get teamSelectMembers => 'Vui lòng chọn thành viên';

  @override
  String teamManagerLimit(String number) {
    return 'Tối đa đặt $number quản trị viên';
  }

  @override
  String get teamNoOperatePermission => 'Bạn không có quyền操作';

  @override
  String get teamManagerEmpty => 'Chưa có quản trị viên';

  @override
  String get teamMemberRemoveContent => 'Xóa sẽ khiến thành viên rời nhóm';

  @override
  String get teamRemoveRecent50Messages =>
      'Đồng thời xóa 50 tin nhắn gần nhất của thành viên này';

  @override
  String get teamMemberRemoveFailed => 'Xóa thất bại';

  @override
  String get teamManagerManagers => 'Quản lý quản trị viên';

  @override
  String get teamMemberSelect => 'Chọn thành viên';

  @override
  String get teamPermissionDeny => 'Bạn không có quyền操作';

  @override
  String get teamManagerRemoveFailed => 'Gỡ quản trị viên thất bại';

  @override
  String get teamMemberEmpty => 'Chưa có thành viên';

  @override
  String get teamEnterManager => 'Vào trang quản lý';

  @override
  String get teamManageJoinNeedAccept => 'Mời vào nhóm cần đồng ý';

  @override
  String get teamManageJoinNeedAcceptDetail =>
      'Bật lên: mời vào nhóm phải được người được mời đồng ý mới thành công';

  @override
  String get teamManageApplyNeedAccept => 'Duyệt yêu cầu vào nhóm';

  @override
  String get teamManageApplyNeedAcceptDetail =>
      'Bật lên: yêu cầu vào nhóm cần chủ nhóm/ quản trị duyệt';

  @override
  String get teamManageMutedLoadFailed => 'Tải danh sách bị tắt tiếng thất bại';

  @override
  String get teamManageNoOperableMember => 'Không có thành viên khả dụng';

  @override
  String get teamManageMutedAlready => 'Thành viên đã ở danh sách tắt tiếng';

  @override
  String get teamManageMutedSuccess => 'Đã tắt tiếng thành viên đã chọn';

  @override
  String get teamManageMutedFailed => 'Tắt tiếng thất bại';

  @override
  String get teamManageMutedPartialFailed =>
      'Một số thành viên tắt tiếng thất bại';

  @override
  String get teamManageUnmuteFailed => 'Bỏ tắt tiếng thất bại';

  @override
  String get teamManageUnmuteSuccess => 'Đã bỏ tắt tiếng';

  @override
  String get teamManageMutedLoading => 'Đang tải danh sách tắt tiếng...';

  @override
  String get teamManageUnmuteAction => 'Bỏ tắt tiếng';

  @override
  String get teamManageSetManager => 'Quản lý quản trị viên';

  @override
  String get teamManageSensitiveWords => 'Thiết lập từ nhạy cảm';

  @override
  String get teamManageSensitiveWordsNoPermission =>
      'Bạn không có quyền chỉnh sửa';

  @override
  String get teamManageSensitiveWordsSaveSuccess => 'Lưu thành công';

  @override
  String get teamManageSensitiveWordsSaveFailed => 'Lưu thất bại';

  @override
  String get teamManageSensitiveWordsHint =>
      'Nhập từ nhạy cảm, mỗi dòng một từ';

  @override
  String get teamManageJoinVerify => 'Xác minh yêu cầu vào nhóm';

  @override
  String get teamManageInviteMembers => 'Mời thành viên';

  @override
  String get teamManageBeInvitedVerify => 'Duyệt lời mời';

  @override
  String get teamManageUpdateProfilePermission =>
      'Ai có thể chỉnh sửa hồ sơ nhóm';

  @override
  String get teamManageUpdating => 'Đang cập nhật...';

  @override
  String get teamManageForbidRecall => 'Cấm thành viên thu hồi';

  @override
  String get teamManageForbidAddFriend => 'Cấm thành viên kết bạn lẫn nhau';

  @override
  String get teamManageTextOnly => 'Chỉ cho phép văn bản';

  @override
  String get teamManageAnnouncePopup => 'Thông báo bật lên';

  @override
  String get teamManageMuteAll => 'Bật tắt tiếng toàn bộ';

  @override
  String get teamManageSpeakInterval => 'Giới hạn tần suất gửi (giây)';

  @override
  String get teamManageVirtualMemberCount => 'Số lượng thành viên ảo';

  @override
  String get teamManageMemberLimit => 'Giới hạn số thành viên nhóm';

  @override
  String get teamManageMemberLimitRangeInvalid =>
      'Giới hạn thành viên phải từ 3000 đến 5000';

  @override
  String get teamManageSpeakIntervalOff => 'Tắt';

  @override
  String teamManageSpeakIntervalValue(int seconds) {
    return '$seconds giây';
  }

  @override
  String get teamManageMuteAllHint =>
      'Bật lên chỉ chủ nhóm và quản trị viên mới gửi được tin nhắn.';

  @override
  String get teamManageAddMuted => 'Thêm thành viên tắt tiếng';

  @override
  String get teamManageOptionAutoApprove => 'Tự động đồng ý';

  @override
  String get teamManageOptionAdminReview => 'Quản trị viên duyệt';

  @override
  String get teamManageOptionRejectJoin => 'Cấm vào nhóm';

  @override
  String get teamManageOptionAllInvite => 'Ai cũng có thể mời';

  @override
  String get teamManageOptionAllEdit => 'Ai cũng có thể chỉnh sửa';

  @override
  String get teamManageOptionOnlyManagers => 'Chỉ chủ nhóm & quản trị';

  @override
  String get teamManageOptionNeedInviteeAgree => 'Cần người được mời đồng ý';

  @override
  String get teamManageOptionNoInviteeAgree =>
      'Không cần người được mời đồng ý';

  @override
  String get teamManageOptionAllMention => 'Ai cũng có thể @all';

  @override
  String get teamManageOptionOnlyManagersMention => 'Chỉ chủ nhóm & quản trị';

  @override
  String get teamManageOptionAutoPass => 'Tự động thông qua';

  @override
  String get teamManageOptionNeedMemberAgree => 'Cần thành viên đồng ý';

  @override
  String get teamManageEditButton => 'Chỉnh sửa';

  @override
  String teamId(String teamId) {
    return 'Mã nhóm: $teamId';
  }

  @override
  String teamOwnerName(String userName) {
    return 'Chủ nhóm: $userName';
  }

  @override
  String teamIntro(String intro) {
    return 'Giới thiệu nhóm: $intro';
  }

  @override
  String get teamJoinApply => 'Tham gia nhóm';

  @override
  String get teamChat => 'Trò chuyện';

  @override
  String get teamJoinApplicationHaveSent => 'Đã gửi yêu cầu';

  @override
  String get teamJoinApplicationSendError => 'Gửi yêu cầu thất bại';

  @override
  String get teamMemberProfileTitle => 'Hồ sơ thành viên';

  @override
  String get teamMemberProfileSendMessage => 'Gửi tin nhắn';

  @override
  String get teamMemberProfileTeamNick => 'Biệt danh nhóm';

  @override
  String get teamMemberProfileAccount => 'ID';

  @override
  String get teamMemberProfileJoinTime => 'Thời gian tham gia';

  @override
  String get teamMemberProfileRole => 'Vai trò';

  @override
  String get teamMemberProfileRoleMember => 'Thành viên';

  @override
  String get teamMemberProfileMuteMember => 'Bị tắt tiếng';

  @override
  String get teamMemberProfileNicknameUnset => 'Chưa đặt';

  @override
  String get teamMemberProfileManagerSet => 'Đặt làm quản trị viên';

  @override
  String get teamMemberProfileManagerUnset => 'Gỡ quản trị viên';

  @override
  String get teamMemberProfileNickname => 'Biệt danh';

  @override
  String get teamMemberProfileSignature => 'Giới thiệu';

  @override
  String get teamMemberProfileRemoveFromTeam => 'Xóa khỏi nhóm';

  @override
  String get teamMemberProfileStickTop => 'Ghim chat';

  @override
  String get teamMemberProfileBlockUser => 'Chặn người dùng';

  @override
  String get teamMemberProfileClearHistory => 'Xóa lịch sử chat';

  @override
  String get teamMemberProfileClearHistoryConfirm =>
      'Xóa lịch sử cuộc trò chuyện này?';

  @override
  String get teamMemberProfileClearHistorySuccess => 'Đã xóa lịch sử';

  @override
  String get teamMemberProfileClearHistoryFailed => 'Xóa lịch sử thất bại';

  @override
  String get teamMemberProfileDeleteFriend => 'Xóa bạn';

  @override
  String teamMemberProfileDeleteFriendConfirm(String name) {
    return 'Xóa bạn $name?';
  }

  @override
  String get teamMemberProfileDeleteFriendSuccess => 'Đã xóa bạn';

  @override
  String get teamMemberProfileNoConversation => 'Chưa có cuộc trò chuyện';

  @override
  String get teamMemberProfileAddFriend => 'Thêm bạn';

  @override
  String get teamMemberProfileRequestSent => 'Đã gửi yêu cầu';

  @override
  String get teamMemberProfileFriendRequestSent => 'Yêu cầu kết bạn đã gửi';

  @override
  String get teamMemberProfileRemark => 'Ghi chú';

  @override
  String get teamMemberProfileAddFriendNoPermission =>
      'Không có quyền thêm bạn';

  @override
  String teamMemberProfileRemarkLabel(String name) {
    return 'Ghi chú: $name';
  }

  @override
  String teamMemberProfileNicknameLabel(String name) {
    return 'Biệt danh: $name';
  }

  @override
  String get teamMemberProfileRequestAddFriend => 'Yêu cầu kết bạn';

  @override
  String get teamMemberProfileDirectAddFriend => 'Thêm bạn trực tiếp';

  @override
  String get teamMemberSelectOnlyOne => 'Chỉ được chọn một thành viên';

  @override
  String teamMemberSelectMaxCount(int count) {
    return 'Chọn tối đa $count người';
  }

  @override
  String get teamAvatarUploadFailed => 'Tải ảnh nhóm thất bại';

  @override
  String get teamAvatarUploading => 'Đang tải ảnh nhóm, vui lòng đợi';

  @override
  String get avatarEditTitle => 'Chỉnh sửa ảnh đại diện';

  @override
  String get avatarEditDone => 'Xong';

  @override
  String get avatarEditFailed => 'Chỉnh sửa ảnh thất bại';

  @override
  String get avatarLowResolutionTip =>
      'Độ phân giải ảnh thấp, ảnh cắt có thể mờ. Vui lòng chọn ảnh có độ phân giải cao hơn.';

  @override
  String teamUnmuteConfirmContent(String name) {
    return 'Hủy lệnh cấm đối với $name?';
  }

  @override
  String get teamRoleLabel => 'Vai trò';

  @override
  String get teamJoinTeamTimeLabel => 'Tham gia thời gian nhóm';
}
