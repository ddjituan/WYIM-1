// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'chat_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class ChatKitClientLocalizationsVi extends ChatKitClientLocalizations {
  ChatKitClientLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String chatMessageSendHint(String userName) {
    return 'Gửi cho $userName';
  }

  @override
  String get chatPressedToSpeak => 'Nhấn để nói';

  @override
  String get chatMessageVoiceIn =>
      'Thả để gửi, giữ và trượt ra vùng trống để hủy';

  @override
  String get chatMessagePickPhoto => 'Ảnh';

  @override
  String get chatMessagePickVideo => 'Video';

  @override
  String get chatMessageMoreShoot => 'Quay/chụp';

  @override
  String get chatMessageTakePhoto => 'Chụp ảnh';

  @override
  String get chatMessageTakeVideo => 'Quay video';

  @override
  String get chatMessageNonsupport =>
      'Phiên bản hiện tại chưa hỗ trợ loại tin nhắn này';

  @override
  String get chatMessageMoreFile => 'Tệp';

  @override
  String get chatMessageMoreTranslate => 'Dịch';

  @override
  String get chatTranslateTo => 'Dịch sang...';

  @override
  String get chatTranslateSure => 'Bản dịch';

  @override
  String get chatTranslating => 'Đang trong quá trình dịch...';

  @override
  String get chatTranslateUse => 'Sử dụng↓';

  @override
  String get chatTranslateLanguageTitle => 'Dịch nội dung nhập sang';

  @override
  String get chatTranslateChangeLanguage => 'Thay đổi ngôn ngữ dịch';

  @override
  String get chatMessageCancelTranslate => 'Hủy dịch';

  @override
  String get chatMessageVoiceToText => 'Chuyển giọng nói thành văn bản';

  @override
  String get chatMessageCancelVoiceToText =>
      'Hủy chuyển giọng nói thành văn bản';

  @override
  String get chatMessageMoreLocation => 'Vị trí';

  @override
  String get chatMessageAMapNotFound => 'Không phát hiện AMap';

  @override
  String get chatMessageTencentMapNotFound => 'Không phát hiện Tencent Map';

  @override
  String get chatMessageAMap => 'Bản đồ AMap';

  @override
  String get chatMessageTencentMap => 'Bản đồ Tencent';

  @override
  String get chatMessageUnknownType => 'Loại không xác định';

  @override
  String get chatMessageImageSave => 'Ảnh đã lưu';

  @override
  String get chatMessageImageSaveFail => 'Lưu ảnh thất bại';

  @override
  String get chatMessageVideoSave => 'Video đã lưu';

  @override
  String get chatMessageVideoSaveFail => 'Lưu video thất bại';

  @override
  String get chatMessageActionCopy => 'Sao chép';

  @override
  String get chatMessageActionCopyData => 'Sao chép dữ liệu';

  @override
  String get chatMessageActionCopyText => 'Sao chép văn bản';

  @override
  String get chatMessageActionCopyMoneyAnalysis => 'Sao chép dữ liệu phân tích';

  @override
  String get chatMessageCopyMoneyAnalysisSuccess => 'Đã sao chép dữ liệu';

  @override
  String get chatMessageActionSave => 'Lưu';

  @override
  String get chatMessageActionReply => 'Trả lời';

  @override
  String get chatMessageActionEdit => 'Chỉnh sửa';

  @override
  String get chatMessageActionForward => 'Chuyển tiếp';

  @override
  String get chatMessageActionPin => 'Ghim';

  @override
  String get chatMessageActionUnPin => 'Bỏ ghim';

  @override
  String get chatMessageActionMultiSelect => 'Chọn nhiều';

  @override
  String get chatMessageActionCollect => 'Lưu trữ';

  @override
  String get chatSearchLocateMessage => 'Tìm cuộc trò chuyện';

  @override
  String get chatMessageActionDelete => 'Xóa';

  @override
  String get chatMessageActionRevoke => 'Thu hồi';

  @override
  String chatMessagePopSeen(String count) {
    return 'Đã đọc $count';
  }

  @override
  String chatMessagePopUnseen(String count) {
    return 'Chưa đọc $count';
  }

  @override
  String get chatMessageAckAllUnread => 'Tất cả thành viên chưa đọc';

  @override
  String get chatMessageAckAllRead => 'Tất cả thành viên đã đọc';

  @override
  String chatMessageAckReadCount(int count) {
    return '$count thành viên đã đọc';
  }

  @override
  String get chatMessageCopySuccess => 'Sao chép thành công';

  @override
  String get chatMessageCollectSuccess => 'Lưu trữ thành công';

  @override
  String get chatMessageDeleteConfirm => 'Xóa tin nhắn này?';

  @override
  String get chatMessageRevokeConfirm => 'Thu hồi tin nhắn này?';

  @override
  String get chatMessageHaveBeenRevokedOrDelete =>
      'Tin nhắn đã bị thu hồi hoặc xóa';

  @override
  String chatMessageRevokedOperatorTip(
      String revoker, String target, String message) {
    return '$revoker đã thu hồi $message của $target';
  }

  @override
  String chatMessageRevokeSelfTip(String message) {
    return 'Bạn đã thu hồi $message';
  }

  @override
  String chatMessageRevokeUserTip(String revoker, String message) {
    return '$revoker đã thu hồi $message';
  }

  @override
  String get chatMessageRevokedContentText => 'một tin nhắn văn bản';

  @override
  String get chatMessageRevokedContentImage => 'một hình ảnh';

  @override
  String get chatMessageRevokedContentAudio => 'một tin nhắn thoại';

  @override
  String get chatMessageRevokedContentVideo => 'một video';

  @override
  String get chatMessageRevokedContentFile => 'một tệp';

  @override
  String get chatMessageRevokedContentLocation => 'một vị trí';

  @override
  String get chatMessageRevokedContentCall => 'một cuộc gọi';

  @override
  String get chatMessageRevokedContentGeneric => 'một tin nhắn';

  @override
  String get chatMessageRevokedContentSticker => 'một nhãn dán';

  @override
  String chatMessagePinMessage(String userName) {
    return '$userName đã ghim, cả hai đều thấy';
  }

  @override
  String chatMessagePinMessageForTeam(String userName) {
    return '$userName đã ghim, mọi thành viên đều thấy';
  }

  @override
  String get chatMessageHaveBeenRevoked => 'Tin nhắn đã bị thu hồi';

  @override
  String get chatMessageReedit => ' Soạn lại >';

  @override
  String get chatMessageYou => 'Bạn';

  @override
  String chatMessageEditedHint(String displayName, String time) {
    return '$displayName đã chỉnh sửa vào $time';
  }

  @override
  String get chatMessageEditTitle => 'Chỉnh sửa tin nhắn';

  @override
  String get chatMessageEditOriginalContent =>
      'Nội dung trước khi chỉnh sửa sẽ hiển thị ở đây';

  @override
  String get chatMessageEditOriginalContentInInput =>
      'Nội dung trước khi chỉnh sửa bên dưới';

  @override
  String get chatMessageRevokeOverTime => 'Quá thời gian, không thể thu hồi';

  @override
  String get chatMessageRevokeFailed => 'Thu hồi thất bại';

  @override
  String chatMessageReplySomeone(String content) {
    return 'Trả lời $content';
  }

  @override
  String get chatMessageBriefImage => '[Ảnh]';

  @override
  String get chatSendImageTitle => 'Gửi ảnh';

  @override
  String get chatImageCaptionHint => 'Thêm chú thích';

  @override
  String get chatMessageBriefAudio => '[Âm thanh]';

  @override
  String get chatMessageBriefVideo => '[Video]';

  @override
  String get chatMessageBriefLocation => '[Vị trí]';

  @override
  String get chatMessageBriefFile => '[Tệp]';

  @override
  String get chatMessageBriefCustom => '[Tin nhắn tùy chỉnh]';

  @override
  String get chatMessageBriefChatHistory => '[Lịch sử trò chuyện]';

  @override
  String get chatSetting => 'Cài đặt trò chuyện';

  @override
  String get chatMessageSignal => 'Tin nhắn được ghim';

  @override
  String get chatMessageOpenMessageNotice => 'Bật thông báo';

  @override
  String get chatMessageSetTop => 'Ghim cuộc trò chuyện';

  @override
  String get chatMessageSetPin => 'Ghim';

  @override
  String get chatMessageSend => 'Gửi';

  @override
  String chatAdviceTeamNotifyInvite(String user, String members) {
    return '$user mời $members vào nhóm';
  }

  @override
  String chatDiscussTeamNotifyInvite(String user, String members) {
    return '$user mời $members vào nhóm thảo luận';
  }

  @override
  String chatDiscussTeamNotifyRemove(String users) {
    return '$users đã bị xóa khỏi nhóm thảo luận';
  }

  @override
  String chatAdvancedTeamNotifyRemove(String users, String admin) {
    return '$users đã bị $admin xóa khỏi nhóm';
  }

  @override
  String chatDiscussTeamNotifyLeave(String users) {
    return '$users rời nhóm thảo luận';
  }

  @override
  String chatAdvancedTeamNotifyLeave(String user) {
    return '$user đã rời nhóm';
  }

  @override
  String chatTeamNotifyDismiss(String users) {
    return '$users đã giải tán nhóm';
  }

  @override
  String chatTeamNotifyManagerPass(String members) {
    return 'Quản trị viên đã duyệt $members vào nhóm';
  }

  @override
  String chatTeamNotifyTransOwner(String members, String user) {
    return '$user chuyển quyền nhóm cho $members';
  }

  @override
  String chatTeamNotifyAddManager(String member) {
    return '$member được bổ nhiệm quản trị';
  }

  @override
  String chatTeamNotifyRemoveManager(String member) {
    return '$member bị hủy quyền quản trị';
  }

  @override
  String chatTeamNotifyAcceptInvite(String members, String user) {
    return '$user đã chấp nhận lời mời của $members';
  }

  @override
  String chatTeamNotifyMute(String user, String admin) {
    return '$user bị $admin tắt tiếng';
  }

  @override
  String chatTeamNotifyUnMute(String user, String admin) {
    return '$user được $admin bỏ tắt tiếng';
  }

  @override
  String get chatMessageUnknownNotification => 'Thông báo chưa biết';

  @override
  String chatTeamNotifyUpdateName(String user, String name) {
    return '$user đổi tên nhóm thành \"$name\"';
  }

  @override
  String chatTeamNotifyUpdateIntroduction(String user) {
    return '$user đã cập nhật giới thiệu nhóm';
  }

  @override
  String chatTeamNoticeUpdate(String notice) {
    return 'Thông báo nhóm đổi thành $notice';
  }

  @override
  String chatTeamVerifyUpdateAsNeedVerify(String name) {
    return '$name bật duyệt vào nhóm';
  }

  @override
  String chatTeamVerifyUpdateAsNeedNoVerify(String name) {
    return '$name tắt duyệt vào nhóm';
  }

  @override
  String chatTeamInviteUpdateAsNeedVerify(String name) {
    return '$name bật duyệt lời mời vào nhóm';
  }

  @override
  String chatTeamInviteUpdateAsNeedNoVerify(String name) {
    return '$name tắt duyệt lời mời vào nhóm';
  }

  @override
  String get chatTeamVerifyUpdateAsDisallowAnyoneJoin =>
      'Cập nhật: không cho phép ai xin vào';

  @override
  String chatTeamNotifyUpdateExtension(String name) {
    return 'Trường mở rộng đổi thành $name';
  }

  @override
  String chatTeamNotifyUpdateExtensionServer(String name) {
    return 'Trường mở rộng (server) đổi thành $name';
  }

  @override
  String chatTeamNotifyUpdateTeamAvatar(String user) {
    return '$user đã đổi ảnh nhóm';
  }

  @override
  String chatTeamInvitationPermissionUpdate(String user, String permission) {
    return '$user cập nhật quyền mời thành \"$permission\"';
  }

  @override
  String chatTeamModifyResourcePermissionUpdate(
      String user, String permission) {
    return '$user cập nhật quyền chỉnh sửa thông tin nhóm thành \"$permission\"';
  }

  @override
  String chatTeamInvitedIdVerifyPermissionUpdate(String permission) {
    return 'Quyền xác minh người được mời cập nhật thành $permission';
  }

  @override
  String chatTeamModifyExtensionPermissionUpdate(String permission) {
    return 'Quyền sửa trường mở rộng cập nhật thành $permission';
  }

  @override
  String get chatTeamAllMute => 'Nhóm đang bật tắt tiếng toàn bộ';

  @override
  String chatTeamCancelAllMute(String name) {
    return '$name đã tắt chế độ tắt tiếng toàn bộ';
  }

  @override
  String chatTeamFullMute(String name) {
    return '$name đã bật tắt tiếng toàn bộ';
  }

  @override
  String get chatMuteNicknameForbiddenUser =>
      'Biệt danh của bạn chứa từ cấm, hãy đổi trước khi gửi.';

  @override
  String get chatMuteNicknameForbiddenTeam =>
      'Tên nhóm chứa từ cấm, hãy chờ chủ nhóm đổi trước khi gửi.';

  @override
  String get chatSensitiveContentForbidden =>
      'Tin nhắn chứa từ cấm, gửi thất bại.';

  @override
  String get chatMuteAllEnabled => 'Đang bật chế độ tắt tiếng toàn bộ';

  @override
  String get chatMuteYouAreMuted => 'Bạn đang bị tắt tiếng';

  @override
  String chatTeamUpdate(String key, String value) {
    return '$key của nhóm được cập nhật thành $value';
  }

  @override
  String get chatAvatarMuteMember => 'Tắt tiếng';

  @override
  String get chatAvatarUnmuteMember => 'Bỏ tắt tiếng';

  @override
  String get chatAvatarViewHistory => 'Xem lịch sử phát biểu';

  @override
  String get chatAvatarViewCloudHistory => 'Xem lịch sử phát biểu trên đám mây';

  @override
  String get chatAvatarRemoveMember => 'Xóa khỏi nhóm';

  @override
  String get chatAvatarRemoveConfirm => 'Xóa thành viên này?';

  @override
  String get chatAvatarRemoveRecent50Messages =>
      'Đồng thời xóa 50 tin nhắn gần nhất của thành viên này';

  @override
  String get chatAvatarDeleteAllMessages =>
      'Xóa toàn bộ tin nhắn của người này';

  @override
  String get chatAvatarRevokeAllMessages =>
      'Thu hồi 10 tin nhắn gần nhất của người này';

  @override
  String get chatAvatarDeleteAllMessagesConfirm =>
      'Xóa toàn bộ tin nhắn người này đã gửi trong nhóm?';

  @override
  String get chatAvatarRevokeAllMessagesConfirm =>
      'Thu hồi 10 tin nhắn gần nhất người này đã gửi trong nhóm?';

  @override
  String get chatAvatarMemberMessagesProcessing => 'Đang xử lý tin nhắn...';

  @override
  String get chatAvatarMemberMessagesEmpty => 'Không có tin nhắn để xử lý';

  @override
  String get chatAvatarDeleteMessagesSuccess => 'Đã xóa tin nhắn của người này';

  @override
  String get chatAvatarDeleteMessagesFallback =>
      'Tin không xóa được đã được thu hồi';

  @override
  String get chatAvatarDeleteMessagesRevoked =>
      'Xóa thất bại, đã chuyển sang thu hồi';

  @override
  String get chatAvatarDeleteMessagesPartial =>
      'Đã xử lý một phần tin nhắn của người này';

  @override
  String get chatAvatarDeleteMessagesFailed => 'Xóa tin nhắn thất bại';

  @override
  String get chatAvatarRevokeMessagesSuccess =>
      'Đã thu hồi tin nhắn của người này';

  @override
  String get chatAvatarRevokeMessagesPartial =>
      'Đã thu hồi một phần tin nhắn của người này';

  @override
  String get chatAvatarRevokeMessagesFailed => 'Thu hồi tin nhắn thất bại';

  @override
  String get messageSearchTitle => 'Lịch sử';

  @override
  String get messageSearchHint => 'Tìm nội dung chat';

  @override
  String get searchTeamMember => 'Tìm thành viên nhóm';

  @override
  String get messageSearchEmpty => 'Chưa có lịch sử chat';

  @override
  String get messageSearchEntryMember => 'Thành viên nhóm';

  @override
  String get messageSearchEntryDate => 'Ngày';

  @override
  String get messageSearchEntryMedia => 'Ảnh và video';

  @override
  String get messageSearchEntryUserCard => 'Danh thiếp';

  @override
  String get messageSearchEntrySticker => 'Nhãn dán';

  @override
  String get messageSearchResultMember => 'Tìm theo thành viên';

  @override
  String get messageSearchResultDate => 'Tìm theo ngày';

  @override
  String get messageSearchResultMedia => 'Tìm tin nhắn ảnh/video';

  @override
  String get messageSearchResultUserCard => 'Tìm tin nhắn danh thiếp';

  @override
  String get messageSearchResultSticker => 'Tìm tin nhắn nhãn dán';

  @override
  String get historyImageTitle => 'Hình ảnh';

  @override
  String get historyNoRelatedMessages => 'Không có tin nhắn phù hợp';

  @override
  String get historyNoMoreMessages => 'Không còn tin nhắn';

  @override
  String get historyCustomMessageFallback => '[Tin nhắn tùy chỉnh]';

  @override
  String get dateSearchPickerTitle => 'Tìm theo ngày';

  @override
  String get dateSearchPickerDone => 'Xong';

  @override
  String get dateSearchPickerToday => 'Hôm nay';

  @override
  String get dateSearchPickerLast7Days => '7 ngày gần đây';

  @override
  String get dateSearchPickerLast30Days => '30 ngày gần đây';

  @override
  String get messageForwardToP2p => 'Chuyển tiếp cho cá nhân';

  @override
  String get messageForwardToTeam => 'Chuyển tiếp cho nhóm';

  @override
  String get messageForwardTo => 'Gửi cho';

  @override
  String get messageCancel => 'Hủy';

  @override
  String messageForwardMessageTips(String user) {
    return '[Chuyển tiếp] hội thoại của $user';
  }

  @override
  String get messageReadStatus => 'Trạng thái đọc';

  @override
  String get messageReadLoading => 'Đang tải...';

  @override
  String get messageReadLoadFailed => 'Tải không thành công';

  @override
  String get messageReadDetailBack => 'Quay lại';

  @override
  String messageReadWithNumber(String num) {
    return 'Đã đọc ($num)';
  }

  @override
  String messageUnreadWithNumber(String num) {
    return 'Chưa đọc ($num)';
  }

  @override
  String get messageAllRead => 'Tất cả thành viên đã đọc';

  @override
  String get messageAllUnread => 'Tất cả thành viên chưa đọc';

  @override
  String get chatIsTyping => 'Đang nhập...';

  @override
  String get chatMessageAitContactTitle => 'Chọn người nhắc';

  @override
  String get chatAitMemberEmpty => 'Không có thành viên phù hợp';

  @override
  String get chatTeamAitAll => 'Mọi người';

  @override
  String chatMessageFileSizeOverLimit(String size) {
    return 'Tệp vượt giới hạn ${size}M, vui lòng chọn lại';
  }

  @override
  String get chatTeamPermissionInviteAll => 'Tất cả';

  @override
  String get chatTeamPermissionInviteOnlyOwner => 'Chỉ chủ nhóm';

  @override
  String get chatTeamPermissionUpdateAll => 'Tất cả';

  @override
  String get chatTeamPermissionUpdateOnlyOwner => 'Chỉ chủ nhóm';

  @override
  String get microphoneDeniedTips => 'Hãy cấp quyền micro trong cài đặt';

  @override
  String get locationDeniedTips => 'Hãy cấp quyền vị trí trong cài đặt';

  @override
  String get chatSpeakTooShort => 'Thời gian nói quá ngắn';

  @override
  String get chatTeamBeRemovedTitle => 'Nhắc';

  @override
  String get chatTeamBeRemovedContent => 'Nhóm đã bị giải tán';

  @override
  String get chatMessageSendFailedByBlackList =>
      'Đối phương đã chặn bạn, gửi thất bại';

  @override
  String get chatHaveNoPinMessage => 'Chưa có tin nhắn ghim';

  @override
  String get chatPinnedMessageTitle => 'Tin nhắn ghim';

  @override
  String get chatMessageMergeForward => 'Gộp chuyển tiếp';

  @override
  String get chatMessageItemsForward => 'Chuyển tiếp từng tin';

  @override
  String chatMessageMergedTitle(String user) {
    return 'Tin nhắn của $user';
  }

  @override
  String get chatMessageChatHistory => 'Lịch sử trò chuyện';

  @override
  String get chatMessagePostScript => 'Lời nhắn';

  @override
  String get chatMessageMergeMessageError =>
      'Lỗi hệ thống, chuyển tiếp thất bại';

  @override
  String get chatMessageInputTitle => 'Nhập tiêu đề';

  @override
  String get chatMessageNotSupportEmptyMessage => 'Không hỗ trợ gửi trống';

  @override
  String chatSpeakIntervalCountdown(int seconds) {
    return '$seconds giây nữa có thể gửi';
  }

  @override
  String chatMessageMergedForwardLimitOut(String number) {
    return 'Gộp chuyển tiếp tối đa $number tin';
  }

  @override
  String chatMessageForwardOneByOneLimitOut(String number) {
    return 'Chuyển tiếp từng tin tối đa $number tin';
  }

  @override
  String messageForwardMessageOneByOneTips(String user) {
    return '[Chuyển tiếp từng tin] hội thoại của $user';
  }

  @override
  String messageForwardMessageMergedTips(String user) {
    return '[Chuyển tiếp gộp] hội thoại của $user';
  }

  @override
  String get chatMessageHaveMessageCantForward =>
      'Có tin nhắn không thể chuyển tiếp';

  @override
  String get chatMessageInfoError => 'Lỗi lấy thông tin';

  @override
  String get chatMessageMergeDepthOut =>
      'Có tin vượt giới hạn gộp, không thể gộp chuyển tiếp. Gửi sau khi bỏ chúng?';

  @override
  String get chatMessageExitMessageCannotForward =>
      'Có tin nhắn không thể chuyển tiếp';

  @override
  String get chatTeamPermissionInviteOnlyOwnerAndManagers =>
      'Chủ nhóm và quản trị viên';

  @override
  String get chatTeamPermissionUpdateOnlyOwnerAndManagers =>
      'Chủ nhóm và quản trị viên';

  @override
  String get chatTeamHaveBeenKick => 'Bạn đã bị xóa khỏi nhóm';

  @override
  String get chatMessageHaveCannotForwardMessages =>
      'Có tin không thể chuyển tiếp, bỏ chúng để gửi?';

  @override
  String get teamMsgAitAllPrivilegeIsAll =>
      'Quyền @mọi người cập nhật cho tất cả';

  @override
  String get teamMsgAitAllPrivilegeIsOwner =>
      'Quyền @mọi người cập nhật cho chủ nhóm và quản trị';

  @override
  String get chatMessagePinLimitTips => 'Số lượng ghim vượt giới hạn';

  @override
  String get chatMessageRemovedTip => 'Tin nhắn đã bị thu hồi hoặc xóa';

  @override
  String get chatAiSearchError => 'Lỗi mô hình';

  @override
  String get chatAiMessageTypeUnsupport => 'Chưa hỗ trợ định dạng này';

  @override
  String get chatAiErrorUserNotExist => 'Người dùng không tồn tại';

  @override
  String get chatAiErrorFailedRequestToTheLlm =>
      'Gửi yêu cầu tới mô hình thất bại';

  @override
  String get chatAiErrorAiMessagesFunctionDisabled => 'Chức năng AI chưa mở';

  @override
  String get chatAiErrorUserBanned => 'Người dùng bị cấm';

  @override
  String get chatAiErrorUserChatBanned => 'Người dùng bị cấm chat';

  @override
  String get chatAiErrorMessageHitAntispam => 'Tin nhắn bị chặn spam';

  @override
  String get chatAiErrorNotAnAiAccount => 'Không phải tài khoản AI';

  @override
  String get chatAiErrorTeamMemberNotExist => 'Thành viên nhóm không tồn tại';

  @override
  String get chatAiErrorTeamNormalMemberChatBanned =>
      'Thành viên thường bị cấm chat';

  @override
  String get chatAiErrorTeamMemberChatBanned => 'Thành viên nhóm bị cấm chat';

  @override
  String get chatAiErrorCannotBlocklistAnAiAccount =>
      'Không thể chặn tài khoản AI';

  @override
  String get chatAiErrorRateLimitExceeded => 'Vượt giới hạn tần suất';

  @override
  String get chatAiErrorParameter => 'Lỗi tham số';

  @override
  String get chatUserOnline => '[Trực tuyến]';

  @override
  String get chatUserOffline => '[Ngoại tuyến]';

  @override
  String chatUserLastOnline(String time) {
    return 'Lần online cuối: $time';
  }

  @override
  String get chatAnnouncementTitle => 'Thông báo nhóm';

  @override
  String get chatAnnouncementIKnow => 'Đã hiểu';

  @override
  String get chatSystemSecuritySettings => 'Cài đặt bảo mật';

  @override
  String get chatSystemOnlineDevices => 'Thiết bị trực tuyến';

  @override
  String get forwardSelect => 'Chọn';

  @override
  String get multiSelect => 'Chọn nhiều';

  @override
  String get forwardSearch => 'Tìm kiếm';

  @override
  String get forwardRecentForward => 'Chuyển tiếp gần đây';

  @override
  String get forwardRecentConversation => 'Cuộc trò chuyện gần đây';

  @override
  String get forwardMyFriends => 'Bạn bè';

  @override
  String get forwardTeam => 'Nhóm';

  @override
  String get forwardConversationEmpty => 'Chưa có cuộc trò chuyện';

  @override
  String get forwardContactEmpty => 'Chưa có bạn bè';

  @override
  String get forwardTeamEmpty => 'Chưa có nhóm';

  @override
  String get forwardSelectedTitle => 'Đã chọn';

  @override
  String get messageSure => 'Xác nhận';

  @override
  String get chatNewMessagesBelow => 'Tin nhắn mới bên dưới';

  @override
  String get chatMessageCallError => 'Lỗi cuộc gọi';

  @override
  String get chatMessageCopyNumber => 'Sao chép số';

  @override
  String get chatMessageCall => 'Gọi';

  @override
  String messagePhoneCallTips(String number) {
    return '$number có thể là số điện thoại, bạn có thể';
  }

  @override
  String searchResultEmpty(String keyword) {
    return 'Không tìm thấy kết quả cho $keyword';
  }

  @override
  String get chatSearchNoMembers => 'Chưa có thành viên';

  @override
  String get chatSearchRoleOwner => 'Chủ nhóm';

  @override
  String get chatSearchRoleManager => 'Quản trị viên';

  @override
  String chatLastLoginInfo(String location) {
    return 'IP đăng nhập cuối: $location';
  }

  @override
  String get chatAvatarAt => '@họ';

  @override
  String get chatMessageNameCard => 'Danh thiếp';

  @override
  String maxSelectConversationLimit(String number) {
    return 'Chỉ chọn tối đa $number cuộc chat';
  }

  @override
  String get webConnectError => 'Tải trang thất bại';

  @override
  String get chatMessageCallFile => 'Cuộc gọi âm thanh/hình ảnh';

  @override
  String get chatMessageVideoCallAction => 'Gọi video';

  @override
  String get chatMessageAudioCallAction => 'Gọi thoại';

  @override
  String get chatMessageBriefVideoCall => '[Gọi video]';

  @override
  String get chatMessageBriefAudioCall => '[Gọi thoại]';

  @override
  String get chatMessageAudioCallText => '[Gọi thoại]';

  @override
  String get chatMessageVideoCallText => '[Gọi video]';

  @override
  String get chatMessageCallCancel => 'Đã hủy';

  @override
  String get chatMessageCallRefused => 'Từ chối';

  @override
  String get chatMessageCallTimeout => 'Không trả lời';

  @override
  String get chatMessageCallBusy => 'Máy bận';

  @override
  String get chatMessageCallCompleted => 'Thời lượng cuộc gọi';

  @override
  String get chatVoiceFromSpeaker => 'Loa ngoài';

  @override
  String get chatVoiceFromEarSpeaker => 'Nghe bằng tai nghe';

  @override
  String get chatVoiceFromSpeakerTips => 'Phát bằng loa ngoài';

  @override
  String get chatVoiceFromEarSpeakerTips =>
      'Chuyển sang tai nghe, áp sát tai để nghe';

  @override
  String get chatBeenBlockByOthers => 'Bạn đã bị chặn';

  @override
  String get chatPermissionDeniedTitle => 'Quyền bị từ chối';

  @override
  String get chatPermissionGoSetting => 'Đến cài đặt';

  @override
  String get chatPermissionSystemCheck =>
      'Không lấy được quyền, hãy mở trong cài đặt hệ thống';

  @override
  String get permissionCameraTitle => 'Quyền camera được dùng cho';

  @override
  String get permissionCameraContent => 'Chụp ảnh, quay video, gọi video...';

  @override
  String get permissionStorageTitle => 'Quyền bộ nhớ được dùng cho';

  @override
  String get permissionStorageContent => 'Gửi tệp, ảnh, video...';

  @override
  String get permissionAudioTitle => 'Quyền micro được dùng cho';

  @override
  String get permissionAudioContent => 'Ghi âm, gọi thoại...';

  @override
  String get chatMessageDesktopHint =>
      'Nhấn \"Enter\" để gửi, \"Shift + Enter\" để xuống dòng.';

  @override
  String get chatMessageSendAction => 'Gửi';

  @override
  String get groupQuickSearch => 'Tìm nhanh nội dung chat';

  @override
  String get stickerMessageType => '[Nhãn dán]';

  @override
  String get nameCardMessageType => '[Danh thiếp]';

  @override
  String get bottomInputTooltipSticker => 'mức độ emo';

  @override
  String get bottomInputTooltipImage => 'Hình ảnh';

  @override
  String get bottomInputTooltipAudio => 'Âm thanh';

  @override
  String get bottomInputTooltipVideo => 'Băng hình';

  @override
  String get bottomInputTooltipNamecard => 'Danh thiếp';

  @override
  String get bottomInputAttachmentAlbum => 'Album';

  @override
  String get chatTextOnlyModeToast => 'Hiện chỉ có thể gửi tin nhắn văn bản';

  @override
  String get chatQuickReplyMultiSendTip =>
      'Nhấn đúp để gửi nhiều câu trả lời nhanh';

  @override
  String get chatQuickReplyImageAutofillUnsupported =>
      'Trả lời nhanh bằng ảnh không hỗ trợ tự điền';

  @override
  String get chatQuickReplyImageInvalidPath =>
      'Đường dẫn ảnh không hợp lệ, gửi thất bại';

  @override
  String get chatQuickReplyImageMissing =>
      'Ảnh không tồn tại hoặc đã bị xóa, gửi thất bại';

  @override
  String get chatQuickReplyImageSendFailed =>
      'Gửi ảnh thất bại, vui lòng thử lại sau';

  @override
  String get chatAitSectionOwnerAndManagers => 'Chủ nhóm và quản trị viên';

  @override
  String get chatAitSectionMembers => 'Thành viên';

  @override
  String chatUserCardId(String id) {
    return 'ID: $id';
  }

  @override
  String get chatRoleOwner => 'Trưởng nhóm';

  @override
  String get chatRoleManager => 'Quản trị viên';

  @override
  String get chatPronounSelf => 'Bạn';

  @override
  String get chatUnknownUserDisplayName => 'Người dùng chưa biết';

  @override
  String get quickReplyImageNotFound => 'Ảnh không tồn tại';

  @override
  String get quickReplyImageLoading => 'Đang tải...';

  @override
  String get quickReplyImageLoadFailed => 'Tải ảnh thất bại';

  @override
  String get quickReplyImageInvalid => '[Ảnh không hợp lệ]';

  @override
  String get quickReplyImagePathInvalid => 'Đường dẫn ảnh không hợp lệ';

  @override
  String get quickReplyTitleRequired => 'Vui lòng nhập tiêu đề';

  @override
  String get quickReplyContentRequired => 'Vui lòng thêm ít nhất một nội dung';

  @override
  String get quickReplyAddTitle => 'Thêm trả lời nhanh';

  @override
  String get quickReplyEditTitle => 'Sửa trả lời nhanh';

  @override
  String get quickReplyDeleteTitle => 'Xóa trả lời nhanh';

  @override
  String quickReplyDeleteConfirm(String title) {
    return 'Xóa \"$title\"?';
  }

  @override
  String get quickReplyClose => 'Đóng';

  @override
  String get quickReplyTitleLabel => 'Tiêu đề';

  @override
  String get quickReplyTitleHint => 'Nhập tiêu đề trả lời nhanh';

  @override
  String get quickReplyContentLabel => 'Nội dung';

  @override
  String get quickReplyAddText => 'Thêm văn bản';

  @override
  String get quickReplyAddImage => 'Thêm ảnh';

  @override
  String quickReplyItemCount(int count) {
    return 'Tổng $count mục';
  }

  @override
  String get quickReplyContentHint => 'Nhập nội dung trả lời nhanh';

  @override
  String get quickReplyCancel => 'Hủy';

  @override
  String get quickReplySave => 'Lưu';

  @override
  String get quickReplyReplaceImage => 'Thay ảnh';

  @override
  String get quickReplyNoData => 'Chưa có trả lời nhanh';

  @override
  String get quickReplyClearTitle => 'Xóa tất cả';

  @override
  String get quickReplyClearConfirm => 'Xóa tất cả trả lời nhanh?';

  @override
  String get quickReplyClearSuccess => 'Đã xóa hết';

  @override
  String get quickReplyImportFailedEmpty => 'Nhập thất bại: tệp rỗng';

  @override
  String get quickReplyImportFinishedEmpty =>
      'Nhập xong: không có dữ liệu hợp lệ';

  @override
  String quickReplyImportFinishedCount(int count) {
    return 'Nhập xong: $count mục';
  }

  @override
  String quickReplyImportFailedMessage(String error) {
    return 'Nhập thất bại: $error';
  }

  @override
  String get quickReplyExportNoData => 'Không có dữ liệu để xuất';

  @override
  String get quickReplyExportDialogTitle => 'Chọn vị trí lưu';

  @override
  String get quickReplyExportFileName => 'tra_loi_nhanh.txt';

  @override
  String get quickReplyExportSuccess => 'Xuất thành công';

  @override
  String quickReplyExportFailedMessage(String error) {
    return 'Xuất thất bại: $error';
  }

  @override
  String get quickReplyTemplateFileName => 'mau_tra_loi_nhanh.txt';

  @override
  String get quickReplyTemplateExported => 'Đã xuất mẫu';

  @override
  String get quickReplyManageTitle => 'Trả lời nhanh';

  @override
  String get quickReplyManageIntro =>
      'Cấu hình sẵn câu trả lời thường dùng để tăng hiệu suất.\nNhấn đúp trong cửa sổ chat để gửi, nhấn một lần để sửa rồi gửi.\nNhập hàng loạt: dùng | để tách tiêu đề và nội dung (tiêu đề|nội dung), dùng ---- để ngăn cách từng mục; trong một mục, dùng (++) để tách nhiều nội dung.';

  @override
  String get quickReplyManageSaveTemplate => 'Lưu mẫu';

  @override
  String get quickReplyManageAdd => '+ Thêm trả lời nhanh';

  @override
  String get quickReplyManageImport => '↑ Nhập trả lời nhanh';

  @override
  String get quickReplyManageExport => '↓ Xuất trả lời nhanh';

  @override
  String get quickReplyManageClear => '- Xóa tất cả';

  @override
  String get quickReplyPreviewNoContent => 'Chưa có nội dung';

  @override
  String quickReplyTemplateSampleTitle(int index) {
    return 'Tiêu đề $index';
  }

  @override
  String quickReplyTemplateSampleContent(int index) {
    return 'Nội dung $index';
  }

  @override
  String quickReplyTemplateSampleContentLine2(int index) {
    return 'Nội dung $index dòng 2';
  }

  @override
  String get newMessagePush => 'Bạn vừa nhận được một tin nhắn mới';

  @override
  String get chatUserNotInTeam => 'Thành viên này không còn thuộc nhóm nữa!';

  @override
  String get teamGetMemberInfoError =>
      'Không thể truy xuất thông tin thành viên nhóm. Vui lòng thử lại sau.';

  @override
  String chatTeamMemberCount(int count) {
    return '$count thành viên';
  }

  @override
  String pendingNewMessageCountTips(int count) {
    return '${count}tin nhắn chưa đọc';
  }

  @override
  String get notFriendLocalTips =>
      'Bạn chưa phải là bạn của người đó. Vui lòng đăng ký thêm người đó một lần nữa. Bạn có thể trò chuyện sau khi người đó chấp nhận lời mời kết bạn của bạn.';

  @override
  String get translateFailed => 'Bản dịch thất bại';

  @override
  String get selectAll => 'Chọn tất cả';

  @override
  String get teamMessageHistory => 'Lịch sử trò chuyện';

  @override
  String chatMessageRevokeOtherTip(String message) {
    return 'Bạn đã thu hồi $message của đối phương';
  }

  @override
  String chatMessageDeleteOtherTip(String message) {
    return 'Bạn đã xóa $message của đối phương';
  }

  @override
  String chatMessageDeleteSelfTip(String message) {
    return 'Bạn đã xóa $message của chính mình';
  }

  @override
  String get bottomInputTooltipMessageTime => 'Thời gian tin nhắn';

  @override
  String get bottomInputTooltipRedPacket => 'Lì xì';

  @override
  String get bottomInputTooltipTransfer => 'Chuyển tiền';

  @override
  String get bottomInputToggleAccountType => 'Loại tài khoản';

  @override
  String get bottomInputToggleDeviceInfo => 'Thông tin thiết bị';

  @override
  String get chatDeviceInfoCopied => 'Đã sao chép thông tin thiết bị';

  @override
  String get chatAccountTypeInternal => 'Tài khoản nội bộ';

  @override
  String get chatAccountTypeNormal => 'Tài khoản thường';

  @override
  String get chatUserLevelNormal => 'Sao thường';

  @override
  String get chatUserLevelAdvanced => 'Sao cao cấp';

  @override
  String get chatUserLevelCore => 'Sao cốt lõi';

  @override
  String get moneyActionSendRedPacket => 'Lì xì';

  @override
  String get moneyActionTransfer => 'Chuyển tiền';

  @override
  String get moneyTeamOwnerOnly =>
      'Chỉ chủ nhóm mới được gửi lì xì và chuyển tiền';

  @override
  String get luckyBagAction => 'Túi may mắn';

  @override
  String get luckyBagSendTitle => 'Gửi túi may mắn';

  @override
  String get luckyBagSendAction => 'Gửi';

  @override
  String get luckyBagPrizeName => 'Tên phần thưởng';

  @override
  String get luckyBagPrizeNameHint => 'Nhập tên phần thưởng';

  @override
  String get luckyBagPrizeLabel => 'Phần thưởng';

  @override
  String get luckyBagWinnerSlotsLabel => 'Suất trúng';

  @override
  String get luckyBagEnterPrizeName => 'Vui lòng nhập tên phần thưởng';

  @override
  String get luckyBagWinnerCount => 'Số người trúng';

  @override
  String get luckyBagNumRangeHint => 'Phạm vi 1-200';

  @override
  String get luckyBagJoinCondition => 'Điều kiện tham gia';

  @override
  String get luckyBagJoinMethod => 'Cách tham gia';

  @override
  String luckyBagNumberLabel(String id) {
    return 'Mã túi may mắn: $id';
  }

  @override
  String get luckyBagCountdownLabel => 'Đếm ngược';

  @override
  String luckyBagDetailCountdown(String mm, String ss) {
    return 'Đếm ngược $mm:$ss';
  }

  @override
  String luckyBagJoinCodeDisplay(String code) {
    return 'Mã tham gia $code';
  }

  @override
  String get luckyBagDurationMinutes => 'Thời gian mở thưởng';

  @override
  String get luckyBagDurationRangeHint => 'Phạm vi 1-99 phút';

  @override
  String get luckyBagMinuteUnit => 'phút';

  @override
  String get luckyBagConditionNone => 'Không yêu cầu';

  @override
  String get luckyBagConditionFollow => 'Theo dõi chủ nhóm';

  @override
  String get luckyBagConditionComment => 'Gửi bình luận';

  @override
  String get luckyBagMethodTap => 'Nhấn để tham gia';

  @override
  String get luckyBagMethodComment => 'Bình luận từ khóa';

  @override
  String get luckyBagSelectOption => 'Chọn';

  @override
  String get luckyBagOwnerOnly => 'Chỉ chủ nhóm mới được gửi';

  @override
  String get luckyBagJoinAction => 'Tham gia';

  @override
  String get luckyBagGoJoin => 'Tham gia ngay';

  @override
  String get luckyBagResultTitle => 'Kết quả túi may mắn';

  @override
  String get luckyBagResultWinners => 'Người trúng thưởng';

  @override
  String get luckyBagResultEmpty => 'Không có người trúng';

  @override
  String get luckyBagKnow => 'Đã hiểu';

  @override
  String get luckyBagJoined => 'Đã tham gia';

  @override
  String get luckyBagWinTitle => 'Chúc mừng!';

  @override
  String get luckyBagWinSubtitle => 'Phần thưởng sẽ được gửi sớm';

  @override
  String get luckyBagViewWinnersList => 'Xem danh sách trúng thưởng >';

  @override
  String get luckyBagContactClaimPrize =>
      'Vui lòng liên hệ CSKH để nhận thưởng!';

  @override
  String get luckyBagLoseTitle => 'Chưa trúng túi may mắn';

  @override
  String get luckyBagLoseSubtitle => 'Chúc bạn may mắn lần sau~';

  @override
  String get luckyBagWinnersListTitle => 'Danh sách trúng thưởng';

  @override
  String luckyBagWinnersCount(int count) {
    return 'Tổng $count người';
  }

  @override
  String get luckyBagWinnerObtained => 'Trúng';

  @override
  String get luckyBagDrawing => 'Đang mở thưởng';

  @override
  String get luckyBagInProgress => 'Đang diễn ra';

  @override
  String get luckyBagDrawn => 'Đã mở thưởng';

  @override
  String luckyBagCountdown(String mm, String ss) {
    return 'Mở thưởng sau $mm:$ss';
  }

  @override
  String luckyBagWinnerCountLabel(int count) {
    return '$count suất trúng';
  }

  @override
  String luckyBagBagCountLabel(int count) {
    return '$count túi may mắn';
  }

  @override
  String luckyBagSendMessageJoinCode(String code) {
    return 'Gửi tin nhắn: $code';
  }

  @override
  String get luckyBagConditionMet => 'Đã đạt';

  @override
  String get luckyBagConditionNotMet => 'Chưa đạt';

  @override
  String get luckyBagConditionUnlimited => 'Không giới hạn';

  @override
  String get luckyBagJoinFailed => 'Tham gia thất bại';

  @override
  String get luckyBagJoinCode => 'Mã tham gia';

  @override
  String get luckyBagJoinCodeHint => 'Nhập mã tham gia';

  @override
  String get luckyBagEnterJoinCode => 'Vui lòng nhập mã tham gia';

  @override
  String get luckyBagFixedWinners => 'Người thắng chỉ định';

  @override
  String luckyBagFixedWinnersHint(int count) {
    return 'Tối đa $count, không bắt buộc chọn đủ';
  }

  @override
  String get luckyBagFixedWinnersSelect => 'Chọn thành viên';

  @override
  String get luckyBagFixedWinnersOverLimit =>
      'Số người chỉ định không được vượt quá số người trúng';

  @override
  String get moneySendRedPacketTitle => 'Gửi lì xì';

  @override
  String get moneySendTransferTitle => 'Chuyển tiền';

  @override
  String get moneyGreetingDefault => 'Chúc mừng phát tài';

  @override
  String get moneyModeLuck => 'Lì xì may mắn';

  @override
  String get moneyModeNormal => 'Lì xì đồng đều';

  @override
  String get moneyModeExclusive => 'Lì xì riêng';

  @override
  String get moneyExclusiveTo => 'Gửi cho';

  @override
  String get moneyRedPacketCount => 'Số lượng';

  @override
  String get moneySingleAmount => 'Mỗi phần';

  @override
  String get moneyTotalAmount => 'Tổng số tiền';

  @override
  String get moneyAmount => 'Số tiền';

  @override
  String get moneyGreeting => 'Lời chúc';

  @override
  String get moneyFillCount => 'Nhập số lượng lì xì';

  @override
  String get moneyCountUnit => 'phần';

  @override
  String moneyGroupMemberCount(int count) {
    return 'Nhóm có $count thành viên';
  }

  @override
  String get moneyRedPacketClaimVisibleHint =>
      'Số tiền nhận được sẽ hiện với thành viên nhóm';

  @override
  String get moneyRedPacketPayHint => 'Có thể dùng số dư để gửi lì xì';

  @override
  String get moneyLoadingMembers => 'Đang tải...';

  @override
  String get moneySelectMember => 'Chọn';

  @override
  String get moneySelectExclusive => 'Vui lòng chọn người nhận';

  @override
  String get moneyEnterAmount => 'Vui lòng nhập số tiền';

  @override
  String get moneyEnterCount => 'Vui lòng nhập số lượng';

  @override
  String get moneyNoMembers => 'Không có thành viên';

  @override
  String moneyRedPacketNormalHint(int count, String amount) {
    return '$count phần, tổng ¥$amount';
  }

  @override
  String get moneyRedPacketLuckHint => 'Tổng số tiền sẽ được chia ngẫu nhiên';

  @override
  String get moneyRedPacketExclusiveHint =>
      'Chỉ thành viên được chọn mới nhận được';

  @override
  String get moneyRedPacketSubmit => 'Gửi lì xì';

  @override
  String get moneyRedPacketSingleAmountMax =>
      'Số tiền mỗi lì xì không được vượt quá 200 CNY';

  @override
  String get moneyRedPacketCountExceedsGroup =>
      'Số lượng lì xì không được vượt quá số thành viên nhóm';

  @override
  String get moneyRedPacketCountExceedsMax =>
      'Số lượng lì xì không được vượt quá 200';

  @override
  String get moneyRedPacketRefundHint => 'Lì xì chưa nhận sẽ hoàn trong 24 giờ';

  @override
  String get moneyRedPacketExpiredRefundHint =>
      'Lì xì chưa nhận sẽ được hoàn sau khi hết hạn';

  @override
  String moneyRedPacketExpiredSummary(
      int claimed, int total, String claimedAmount, String totalAmount) {
    return 'Lì xì đã hết hạn, đã nhận $claimed/$total, tổng $claimedAmount/$totalAmount CNY';
  }

  @override
  String moneyRedPacketExpiredSummaryCountOnly(int claimed, int total) {
    return 'Lì xì đã hết hạn, đã nhận $claimed/$total';
  }

  @override
  String moneyTransferTo(String name) {
    return 'Chuyển cho $name';
  }

  @override
  String get moneyTransferAddRemark => 'Thêm ghi chú';

  @override
  String get moneyRemarkHint => 'Cả hai bên đều thấy, tối đa 60 ký tự.';

  @override
  String get moneyTransferRemarkTitle => 'Ghi chú chuyển tiền';

  @override
  String get moneyTransferAmountLabel => 'Số tiền chuyển';

  @override
  String moneyTransferIdLabel(String id) {
    return 'ID: $id';
  }

  @override
  String moneyTransferPayTo(String name) {
    return 'Chuyển cho $name';
  }

  @override
  String get moneyPay => 'Thanh toán';

  @override
  String get moneyPaymentSuccess => 'Thanh toán thành công';

  @override
  String moneyTransferWaitNameConfirm(String name) {
    return 'Chờ $name xác nhận nhận';
  }

  @override
  String get moneyEnterTransferAmount => 'Vui lòng nhập số tiền chuyển';

  @override
  String get moneyPaying => 'Đang thanh toán...';

  @override
  String get moneyBrandRedPacket => 'Lì xì';

  @override
  String get moneyBrandTransfer => 'Chuyển tiền';

  @override
  String get moneyBubbleTransfer => 'Chuyển tiền';

  @override
  String get moneyBubbleExpired => 'Đã hết hạn';

  @override
  String get moneyBubbleAllClaimed => 'Đã hết';

  @override
  String get moneyBubbleClaimed => 'Đã nhận';

  @override
  String get moneyBubbleWasClaimed => 'Đã được nhận';

  @override
  String get moneyBubbleRefunded => 'Đã hoàn';

  @override
  String get moneyBubbleWasRefunded => 'Đã được hoàn';

  @override
  String get moneyBubbleReceived => 'Đã nhận tiền';

  @override
  String get moneyBubblePeerReceived => 'Đã được nhận';

  @override
  String get moneyBubbleWaitPeer => 'Bạn đã khởi tạo chuyển tiền';

  @override
  String get moneyBubbleWaitYou => 'Vui lòng nhận tiền';

  @override
  String get moneyBubbleNoNeedReceive => 'Bạn không cần nhận tiền';

  @override
  String get moneyBubbleNoNeedClaim => 'Bạn không cần nhận lì xì';

  @override
  String moneyTipsYouClaimed(String name) {
    return '🧧 Bạn đã nhận lì xì của $name';
  }

  @override
  String get moneyTipsYouClaimedOwn => '🧧 Bạn đã nhận lì xì của chính mình';

  @override
  String moneyTipsClaimedYours(String name) {
    return '🧧 $name đã nhận lì xì của bạn';
  }

  @override
  String moneyBubbleExclusiveFor(String name) {
    return 'Lì xì cho $name';
  }

  @override
  String moneyBubbleGroupTransferTo(String name) {
    return 'Chuyển tiền cho $name';
  }

  @override
  String moneyBubbleGroupTransferToAmount(String name, String amount) {
    return 'Chuyển tiền cho $name ¥$amount';
  }

  @override
  String moneyBubbleGroupTransferFrom(String name) {
    return 'Chuyển tiền từ $name';
  }

  @override
  String moneyBubbleGroupTransferFromAmount(String name, String amount) {
    return '¥$amount từ $name';
  }

  @override
  String get moneyToastExpired => 'Lì xì đã hết hạn';

  @override
  String get moneyToastEmpty => 'Quá chậm, đã hết lì xì';

  @override
  String get moneyRedPacketDetailTitle => 'Chi tiết lì xì';

  @override
  String moneyRedPacketFrom(String name) {
    return 'Lì xì từ $name';
  }

  @override
  String get moneySavedToBalance => 'Đã gửi vào số dư, có thể dùng gửi lì xì >';

  @override
  String moneyClaimProgress(
      int claimed, int total, String claimedAmount, String totalAmount) {
    return 'Đã nhận $claimed/$total, ¥$claimedAmount/$totalAmount';
  }

  @override
  String moneyClaimProgressCountOnly(int claimed, int total) {
    return 'Đã nhận $claimed/$total';
  }

  @override
  String get moneyNoClaimYet => 'Chưa có ai nhận';

  @override
  String get moneyBestLuck => 'May mắn nhất';

  @override
  String get moneyOpenDetail => 'Xem chi tiết >';

  @override
  String get moneyViewClaimDetail => 'Xem chi tiết nhận';

  @override
  String moneyRedPacketExpiredOnDate(String date) {
    return 'Lì xì này đã hết hạn vào $date';
  }

  @override
  String get moneyRedPacketExpiredOver24Hours => 'Lì xì này đã quá 24 giờ.';

  @override
  String get moneyClaimedLabel => 'Đã nhận';

  @override
  String get moneyTransferRejectTitle => 'Hoàn chuyển tiền';

  @override
  String get moneyTransferRejectConfirm => 'Xác nhận hoàn khoản chuyển này?';

  @override
  String get moneyTransferSelfInit => 'Bạn đã khởi tạo chuyển tiền';

  @override
  String get moneyTransferReceived => 'Bạn đã nhận, tiền đã gửi vào số dư';

  @override
  String get moneyTransferRejected => 'Đã hoàn, tiền sẽ trả lại đối phương';

  @override
  String get moneyTransferWaitPeer => 'Chờ đối phương nhận';

  @override
  String moneyTransferGroupObserverInit(String sender, String receiver) {
    return '$sender chuyển tiền cho $receiver';
  }

  @override
  String get moneyTransferWaitYou => 'Chờ bạn nhận';

  @override
  String get moneyTransferPeerReceived => 'Đối phương đã nhận';

  @override
  String get moneyTransferPeerRefunded => 'Đối phương đã hoàn';

  @override
  String moneyTransferNameReceived(String name) {
    return '$name đã nhận';
  }

  @override
  String moneyTransferNameRefunded(String name) {
    return '$name đã hoàn';
  }

  @override
  String get moneyConfirmReceive => 'Xác nhận nhận';

  @override
  String get moneyReceive => 'Nhận tiền';

  @override
  String get moneyRefund => 'Hoàn lại';

  @override
  String get moneyDone => 'Hoàn tất';

  @override
  String get moneyTransferExpireHint =>
      'Hoàn lại nếu không xác nhận trong 1 ngày';

  @override
  String get moneyTransferExpireHintSender =>
      'Nếu đối phương không nhận trong 1 ngày, sẽ hoàn lại cho bạn. ';

  @override
  String get moneyTransferExpireHintReceiver =>
      'Nếu không xác nhận trong 1 ngày, sẽ hoàn lại đối phương. ';

  @override
  String get moneyRemindPeerReceive => 'Nhắc đối phương nhận';

  @override
  String get moneyRemindDialogTitle => 'Nhắc đối phương nhận';

  @override
  String get moneyTransferRemindMessage =>
      'Bạn có một khoản chuyển đang chờ nhận';

  @override
  String get moneyRemindDialogDesc =>
      'Bạn sẽ gửi một tin nhắn trong chat, đối phương sẽ nhận được nhắc nhận tiền (không thể thu hồi).';

  @override
  String get moneyRemindSend => 'Gửi nhắc nhở';

  @override
  String get moneyTransferTime => 'Thời gian chuyển';

  @override
  String get moneyTransferStatusLabel => 'Trạng thái chuyển tiền';

  @override
  String get moneyTransferStatusWaitPeer => 'Chờ người nhận';

  @override
  String get moneyTransferStatusPeerReceived => 'Người nhận đã nhận tiền';

  @override
  String get moneyTransferStatusPeerExpiredRefunded =>
      'Người nhận quá hạn chưa nhận, đã hoàn';

  @override
  String get moneyTransferStatusPeerRefunded => 'Người nhận đã hoàn';

  @override
  String get moneyReceiveTime => 'Thời gian nhận';

  @override
  String get moneyRefundTime => 'Thời gian hoàn';

  @override
  String moneyTransferExpiredRefunded(String name) {
    return '$name quá hạn chưa nhận, đã hoàn';
  }

  @override
  String get moneyTransferSelfExpiredRefunded =>
      'Bạn quá hạn chưa nhận, đã hoàn';

  @override
  String get moneyRefundedToBalance => 'Đã hoàn vào số dư';

  @override
  String get moneyBillDetail => 'Chi tiết hóa đơn';

  @override
  String get moneyBalanceLabel => 'Số dư';

  @override
  String get moneyTransferSavedToBalanceBefore => 'Đã gửi vào ';

  @override
  String get moneyPaymentMethod => 'Phương thức thanh toán';

  @override
  String get moneyPaymentMethodChange => 'Đổi';

  @override
  String moneyOnlyExclusive(String name) {
    return 'Chỉ $name mới nhận được';
  }

  @override
  String get moneyExclusivePacket => 'Lì xì riêng';

  @override
  String moneyBriefRedPacket(String greeting) {
    return '[Lì xì] $greeting';
  }

  @override
  String moneyBriefTransfer(String title) {
    return '[Chuyển tiền] $title';
  }

  @override
  String get moneyBriefTransferDone => '[Chuyển tiền] Đã xử lý';

  @override
  String get moneyConversationRedPacket => '[Lì xì]';

  @override
  String get moneyConversationTransfer => '[Chuyển tiền]';

  @override
  String get moneyConversationPendingTransfer => 'Vui lòng nhận tiền';

  @override
  String moneyRedPacketOf(String name) {
    return 'Lì xì của $name';
  }

  @override
  String moneyClaimFinished(int count, String amount) {
    return '$count phần, tổng $amount CNY';
  }

  @override
  String moneyClaimFinishedCountOnly(int count) {
    return '$count phần';
  }

  @override
  String moneyClaimFinishedWithDuration(
      int count, String amount, String duration) {
    return '$count phần, tổng $amount CNY, hết trong $duration';
  }

  @override
  String moneyClaimFinishedWithDurationCountOnly(int count, String duration) {
    return '$count phần, hết trong $duration';
  }

  @override
  String moneyGrabDurationSeconds(int seconds) {
    return '$seconds giây';
  }

  @override
  String moneyGrabDurationMinutes(int minutes) {
    return '$minutes phút';
  }

  @override
  String moneyGrabDurationMinutesSeconds(int minutes, int seconds) {
    return '$minutes phút $seconds giây';
  }

  @override
  String moneyGrabDurationHoursMinutes(int hours, int minutes) {
    return '$hours giờ $minutes phút';
  }

  @override
  String get moneyCurrencyYuan => 'CNY';

  @override
  String moneyAmountWithUnit(String amount) {
    return '$amount CNY';
  }

  @override
  String get chatImageConvertFailed => 'Lỗi chuyển đổi ảnh';

  @override
  String get chatImageSendFailed => 'Lỗi gửi ảnh';
}
