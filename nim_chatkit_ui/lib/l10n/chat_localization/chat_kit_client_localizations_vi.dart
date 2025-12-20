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
  String get chatTranslateSure => 'Xử lý bằng AI';

  @override
  String get chatTranslating => 'AI đang xử lý...';

  @override
  String get chatTranslateUse => 'Sử dụng↓';

  @override
  String get chatTranslateLanguageTitle => 'Dịch nội dung nhập sang';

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
  String get chatMessageActionSave => 'Lưu';

  @override
  String get chatMessageActionReply => 'Trả lời';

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
  String get chatMessageSignal => 'Đánh dấu';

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
  String chatAdvancedTeamNotifyRemove(String users) {
    return '$users đã bị xóa khỏi nhóm';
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
  String chatTeamNotifyMute(String user) {
    return '$user bị quản trị viên tắt tiếng';
  }

  @override
  String chatTeamNotifyUnMute(String user) {
    return '$user được bỏ tắt tiếng';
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
  String chatTeamCancelAllMute(Object name) {
    return '$name đã tắt chế độ tắt tiếng toàn bộ';
  }

  @override
  String chatTeamFullMute(Object name) {
    return '$name đã bật tắt tiếng toàn bộ';
  }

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
  String get chatMessageYou => 'bạn';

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
  String get messageSure => 'Xác nhận';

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
  String get bottomInputTooltipVideo => 'Băng hình';

  @override
  String get bottomInputTooltipNamecard => 'Danh thiếp';
}
