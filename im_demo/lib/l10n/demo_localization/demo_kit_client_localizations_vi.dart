// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'demo_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class DemoKitClientLocalizationsVi extends DemoKitClientLocalizations {
  DemoKitClientLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appName => 'VNMarts';

  @override
  String get yunxinName => 'VNMarts';

  @override
  String get yunxinDesc => 'Dịch vụ đám mây IM cực kỳ ổn định';

  @override
  String get welcomeButton => 'Đăng ký/Đăng nhập';

  @override
  String get message => 'Tin nhắn';

  @override
  String get contact => 'Danh bạ';

  @override
  String get mine => 'Của tôi';

  @override
  String get conversation => 'Danh sách hội thoại';

  @override
  String get dataIsLoading => 'Đang tải dữ liệu...';

  @override
  String tabMineAccount(String account) {
    return 'Tài khoản:$account';
  }

  @override
  String get mineCollect => 'Yêu thích';

  @override
  String get mineWallet => 'Ví';

  @override
  String get walletMyBalance => 'Số dư của tôi';

  @override
  String get walletBalanceDetails => 'Chi tiết số dư';

  @override
  String get walletTopUp => 'Nạp tiền';

  @override
  String get walletWithdraw => 'Rút tiền';

  @override
  String get walletContactCustomerService =>
      'Vui lòng liên hệ bộ phận chăm sóc khách hàng';

  @override
  String get walletDetailsPaused => 'Tạm ngừng mở';

  @override
  String get walletServiceProvider => 'Dịch vụ này được cung cấp bởi Tenpay';

  @override
  String get walletBalanceLogRetry => 'Thử lại';

  @override
  String walletBalanceLogMonthLabel(int year, int month) {
    return 'Tháng $month/$year';
  }

  @override
  String get walletBalanceLogTypeRecharge => 'Nạp tiền';

  @override
  String get walletBalanceLogTypeRedPacketSend => 'Gửi lì xì';

  @override
  String get walletBalanceLogTypeRedPacketGrab => 'Lì xì';

  @override
  String get walletBalanceLogTypeRedPacketRefund => 'Hoàn lì xì';

  @override
  String get walletBalanceLogTypeTransferSend => 'Chuyển tiền';

  @override
  String get walletBalanceLogTypeTransferReceive => 'Nhận chuyển khoản';

  @override
  String get walletBalanceLogTypeTransferReject => 'Hoàn chuyển khoản';

  @override
  String get walletBalanceLogTypeTransferRefund => 'Hoàn tiền chuyển khoản';

  @override
  String get walletBalanceLogTypeUnknown => 'Chi tiết số dư';

  @override
  String get mineAbout => 'Giới thiệu VNMarts';

  @override
  String get mineSetting => 'Cài đặt';

  @override
  String get mineVersion => 'Phiên bản';

  @override
  String get mineProduct => 'Giới thiệu sản phẩm';

  @override
  String get mineCheckUpdate => 'Kiểm tra cập nhật';

  @override
  String get mineCheckUpdateLatest => 'Đang ở phiên bản mới nhất';

  @override
  String get mineCheckUpdateFailed => 'Kiểm tra thất bại, thử lại sau';

  @override
  String mineCheckUpdateFound(String version) {
    return 'Phát hiện bản mới $version';
  }

  @override
  String get desktopUpdaterTitle => 'Có bản cập nhật';

  @override
  String desktopUpdaterSubtitle(String appName, String version) {
    return '$appName $version sẵn sàng';
  }

  @override
  String desktopUpdaterDescription(String size) {
    return 'Bản mới đã sẵn sàng, dung lượng tải khoảng $size MB.';
  }

  @override
  String get desktopUpdaterRestart => 'Khởi động lại để cập nhật';

  @override
  String get desktopUpdaterRestartTitle => 'Bạn chắc chắn?';

  @override
  String get desktopUpdaterRestartDesc =>
      'Cần khởi động lại để hoàn tất cài đặt. Mọi thay đổi chưa lưu sẽ mất. Khởi động lại ngay?';

  @override
  String get desktopUpdaterRestartLater => 'Để sau';

  @override
  String get desktopUpdaterRestartOk => 'Khởi động lại';

  @override
  String get desktopUpdaterSkip => 'Bỏ qua phiên bản này';

  @override
  String get desktopUpdaterDownload => 'Tải xuống';

  @override
  String get userInfoTitle => 'Thông tin cá nhân';

  @override
  String get userInfoAvatar => 'Ảnh đại diện';

  @override
  String get userInfoAccount => 'Tài khoản';

  @override
  String get userInfoNickname => 'Biệt danh';

  @override
  String get userInfoSexual => 'Giới tính';

  @override
  String get userInfoBirthday => 'Sinh nhật';

  @override
  String get userInfoPhone => 'Điện thoại';

  @override
  String get userInfoEmail => 'Email';

  @override
  String get userInfoSign => 'Chữ ký cá nhân';

  @override
  String get userInfoAvatarUploadFailed => 'Tải ảnh đại diện thất bại';

  @override
  String get userInfoAvatarUpdateSuccess => 'Cập nhật ảnh đại diện thành công';

  @override
  String get userInfoSelectPhoto => 'Chọn ảnh';

  @override
  String get userInfoSelectVideo => 'Chọn video';

  @override
  String get actionCopySuccess => 'Sao chép thành công!';

  @override
  String get sexualMale => 'Nam';

  @override
  String get sexualFemale => 'Nữ';

  @override
  String get sexualUnknown => 'Không rõ';

  @override
  String get userInfoComplete => 'Hoàn tất';

  @override
  String get requestFail => 'Thao tác thất bại';

  @override
  String get mineLogout => 'Đăng xuất';

  @override
  String get logoutDialogContent => 'Xác nhận đăng xuất tài khoản hiện tại?';

  @override
  String get logoutDialogAgree => 'Có';

  @override
  String get logoutDialogDisagree => 'Không';

  @override
  String get settingNotify => 'Nhắc nhở tin nhắn';

  @override
  String get settingClearCache => 'Xóa bộ nhớ đệm';

  @override
  String get settingPlayMode => 'Chế độ tai nghe';

  @override
  String get settingFilterNotify => 'Lọc thông báo';

  @override
  String get settingFriendDeleteMode => 'Xóa bạn bè có xóa ghi chú không';

  @override
  String get settingMessageReadMode => 'Chức năng đã đọc/chưa đọc';

  @override
  String get settingNotifyInfo => 'Thông báo tin nhắn mới';

  @override
  String get settingNotifyMode => 'Chế độ nhắc nhở';

  @override
  String get settingNotifyModeRing => 'Chế độ đổ chuông';

  @override
  String get settingNotifyModeShake => 'Chế độ rung';

  @override
  String get settingNotifyPush => 'Cài đặt push';

  @override
  String get settingNotifyPushSync => 'Nhận push đồng bộ trên PC/Web';

  @override
  String get settingNotifyPushDetail =>
      'Thanh thông báo không hiển thị chi tiết tin';

  @override
  String get clearMessage => 'Xóa toàn bộ lịch sử chat';

  @override
  String get clearSdkCache => 'Xóa bộ nhớ đệm tệp SDK';

  @override
  String get clearMessageTips => 'Đã xóa lịch sử chat';

  @override
  String cacheSizeText(String size) {
    return '$size M';
  }

  @override
  String get notUsable => 'Chức năng chưa mở';

  @override
  String get settingFail => 'Cài đặt thất bại';

  @override
  String get settingSuccess => 'Cài đặt thành công';

  @override
  String get customMessage => '[Tin nhắn tùy chỉnh]';

  @override
  String get localConversation => 'Hội thoại cục bộ';

  @override
  String get settingAndResetTips =>
      'Cài đặt thành công, khởi động lại để áp dụng';

  @override
  String get swindleTips =>
      'Chỉ dùng để trải nghiệm sản phẩm IM, cảnh giác lừa đảo chuyển tiền, trúng thưởng và cuộc gọi lạ.';

  @override
  String get aiStreamMode => 'Chế độ xuất dòng AI';

  @override
  String get language => 'Ngôn ngữ';

  @override
  String get languageChinese => '简体中文';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageVietnamese => 'Tiếng Việt';

  @override
  String get save => 'Lưu';

  @override
  String get kickedOff => 'Bạn đã bị đăng xuất';

  @override
  String get commonConfirm => 'Xác nhận';

  @override
  String get commonCancel => 'Hủy';

  @override
  String get homeConversationStatusOnline => 'Tin nhắn (trực tuyến)';

  @override
  String get homeConversationStatusSynchronizing =>
      'Tin nhắn (đang đồng bộ hóa...)';

  @override
  String get homeConversationStatusOffline => 'Tin nhắn (ngoại tuyến)';

  @override
  String get homeConversationStatusConnecting => 'Tin nhắn (đang kết nối)';

  @override
  String get homeKickedOfflineOtherDevice =>
      'Tài khoản của bạn đã đăng nhập trên thiết bị khác, vui lòng đăng nhập lại.';

  @override
  String get homeKickedOfflineExpired =>
      'Trạng thái đăng nhập đã hết hạn, vui lòng đăng nhập lại.';

  @override
  String get homeKickedOfflineByServer =>
      'Tài khoản của bạn đã bị hệ thống buộc đăng xuất!';

  @override
  String get homeSecurityLoginAttemptPrompt =>
      'Tài khoản của bạn đang cố đăng nhập thiết bị mới, nếu đăng nhập thành công';

  @override
  String get homeSecurityDialogTitle => 'Cảnh báo đăng nhập bất thường';

  @override
  String get homeSecurityDialogContent =>
      'Có người đang dùng mật khẩu để đăng nhập tài khoản của bạn. Nếu không phải bạn, mật khẩu đã bị lộ. Nếu đối phương đăng nhập thành công, thiết bị này sẽ bị buộc thoát. Hãy đổi mật khẩu ngay để tránh bị đánh cắp.';

  @override
  String get homeSecurityDialogIgnore => 'Bỏ qua';

  @override
  String get homeSecurityDialogChangePassword => 'Đổi mật khẩu';

  @override
  String get homeSecurityLoginDeviceLabel => 'Thiết bị đăng nhập';

  @override
  String get discover => 'Khám phá';

  @override
  String get dataStorageTitle => 'Dữ liệu & lưu trữ';

  @override
  String get dataStorageWifiSection => 'Khi dùng WiFi';

  @override
  String get dataStoragePowerSavingSection => 'Tùy chọn tiết kiệm pin';

  @override
  String get dataStorageAutoDownloadMedia => 'Tự động tải media';

  @override
  String get dataStoragePreloadMedia => 'Tải trước media';

  @override
  String get dataStorageAutoPlayGif => 'Tự phát GIF';

  @override
  String get dataStorageAutoPlayVideo => 'Tự phát video';

  @override
  String get dataStorageClearCacheTitle => 'Xóa bộ nhớ đệm';

  @override
  String get dataStorageClearCacheConfirm =>
      'Tệp đệm đã xóa không thể khôi phục, xác nhận xóa không?';

  @override
  String get dataStorageClearPersonalHistory => 'Xóa lịch sử chat cá nhân';

  @override
  String get dataStorageClearGroupHistory => 'Xóa lịch sử chat nhóm';

  @override
  String get dataStorageClearAllHistory => 'Xóa toàn bộ lịch sử chat';

  @override
  String get dataStorageConfirmClearPersonal =>
      'Lịch sử đã xóa sẽ không thể khôi phục, xóa tất cả chat cá nhân?';

  @override
  String get dataStorageConfirmClearGroup =>
      'Lịch sử đã xóa sẽ không thể khôi phục, xóa tất cả chat nhóm?';

  @override
  String get dataStorageConfirmClearAll =>
      'Lịch sử đã xóa sẽ không thể khôi phục, xóa toàn bộ chat?';

  @override
  String get dataStoragePersonalSuccess => 'Đã xóa lịch sử chat cá nhân';

  @override
  String get dataStorageGroupSuccess => 'Đã xóa lịch sử chat nhóm';

  @override
  String get dataStorageAllSuccess => 'Đã xóa toàn bộ lịch sử chat';

  @override
  String get dataStorageCacheClearedToast => 'Đã xóa bộ nhớ đệm';

  @override
  String get dataStorageCacheFailedToast => 'Xóa bộ nhớ đệm thất bại';

  @override
  String get dataStorageNoConversationToast => 'Không có hội thoại để xóa';

  @override
  String get dataStoragePartialFailureToast =>
      'Một số cuộc trò chuyện xóa thất bại, hãy thử lại sau';

  @override
  String get discoverInvalidActivationMessage => 'mã mời đã hết hạn';

  @override
  String get discoverActivationErrorToast => 'mã mời sai';

  @override
  String get discoverBindDialogTitle => 'Ràng buộc mã mời';

  @override
  String get discoverBindHint => 'Vui lòng nhập mã mời';

  @override
  String get discoverDialogCancel => 'Hủy';

  @override
  String get discoverDialogConfirm => 'Xác nhận';

  @override
  String get discoverChangeCode => 'Đổi mã mời';

  @override
  String get discoverUnbindCode => 'Hủy liên kết mã mời';

  @override
  String get discoverUnableToOpenTitle => 'Không thể mở trang';

  @override
  String get discoverRetryButton => 'Thử lại';

  @override
  String get homeSafePasswordTitle => 'Đặt mật khẩu an toàn';

  @override
  String get homeSafePasswordDescription =>
      'Để bảo vệ tài khoản, hãy đặt mật khẩu an toàn';

  @override
  String get homeSafePasswordSet => 'Thiết lập';

  @override
  String get forgotActionBackToLogin => 'Quay lại đăng nhập';

  @override
  String get notificationSoundTitle => 'Thông báo & âm thanh';

  @override
  String get notificationSectionAppClosed => 'Khi ứng dụng đóng';

  @override
  String get notificationSectionAppOpen => 'Khi ứng dụng mở';

  @override
  String get notificationBackgroundC2C => 'Thông báo chat riêng';

  @override
  String get notificationBackgroundGroup => 'Thông báo chat nhóm';

  @override
  String get notificationBackgroundGeneral => 'Thông báo tin nhắn';

  @override
  String get notificationBackgroundSound => 'Nhắc bằng âm thanh';

  @override
  String get notificationForegroundC2C => 'Chat riêng';

  @override
  String get notificationForegroundGroup => 'Chat nhóm';

  @override
  String get notificationForegroundGeneral => 'Thông báo tin nhắn';

  @override
  String get notificationForegroundSound => 'Nhắc bằng âm thanh';

  @override
  String get notificationForegroundVibrate => 'Nhắc bằng rung';

  @override
  String get forgotHintAccount => 'Tài khoản';

  @override
  String get forgotHintSafePassword => 'Mật khẩu an toàn (8 chữ số)';

  @override
  String get forgotHintNewPassword =>
      'Mật khẩu mới 8-20 ký tự, gồm chữ hoa, chữ thường và số';

  @override
  String get forgotHintConfirmPassword => 'Xác nhận mật khẩu mới';

  @override
  String get forgotButtonReset => 'Đặt lại mật khẩu';

  @override
  String get forgotSafePasswordRequired =>
      '*Mật khẩu an toàn dùng cho xác minh đăng nhập thiết bị mới, đặt lại mật khẩu đăng nhập.\n*Vui lòng đặt mật khẩu an toàn 8 chữ số';

  @override
  String get forgotSafePasswordDigitsOnly =>
      '*Mật khẩu an toàn dùng cho xác minh đăng nhập thiết bị mới, đặt lại mật khẩu đăng nhập.\n*Mật khẩu an toàn phải là 8 chữ số';

  @override
  String get forgotSafePasswordDigitsRule =>
      '*Mật khẩu an toàn dùng cho xác minh đăng nhập thiết bị mới, đặt lại mật khẩu đăng nhập.\n*Không được dùng số lặp hoặc liên tiếp';

  @override
  String get forgotConfirmRequired => '*Vui lòng nhập lại mật khẩu mới';

  @override
  String get forgotConfirmMismatch => '*Hai lần nhập mật khẩu không khớp';

  @override
  String get forgotResetFailedPrefix => 'Đặt lại thất bại：';

  @override
  String get loginErrorPrefix => 'Đăng nhập thất bại：';

  @override
  String get loginResetSuccess =>
      'Đặt lại mật khẩu thành công, vui lòng dùng mật khẩu mới để đăng nhập';

  @override
  String get loginResetUnsupported =>
      'Tạm chưa hỗ trợ đặt lại mật khẩu, vui lòng liên hệ quản trị viên';

  @override
  String get loginActionNoAccount => 'Chưa có tài khoản? Đi đăng ký';

  @override
  String get loginHintAccount => 'Tài khoản';

  @override
  String get loginHintPassword => 'Mật khẩu';

  @override
  String get loginAccountRule =>
      '*Tài khoản phải 6-20 ký tự, bao gồm chữ và số';

  @override
  String get loginPasswordRule =>
      '*Mật khẩu phải 8-20 ký tự, bao gồm chữ và số';

  @override
  String get newPasswordRule =>
      'Định dạng mật khẩu mới không đúng (phải gồm số, chữ hoa và chữ thường)';

  @override
  String get passwordSameAsAccountRule =>
      'Mật khẩu đăng nhập không được trùng với một phần tài khoản';

  @override
  String get newPasswordSameAsAccountRule =>
      'Mật khẩu mới không được trùng với một phần tài khoản';

  @override
  String get accountContainsSafePasswordRule =>
      '*Tài khoản không được chứa mật khẩu an toàn';

  @override
  String get accountContainsLoginPasswordRule =>
      '*Tài khoản không được chứa mật khẩu đăng nhập';

  @override
  String get newSafePasswordRule =>
      'Định dạng mật khẩu an toàn không đúng (phải gồm số, chữ hoa và chữ thường)';

  @override
  String get safePasswordLengthRule => 'Mật khẩu an toàn phải là 8 chữ số';

  @override
  String get safePasswordSameAsAccountRule =>
      'Mật khẩu an toàn không được trùng với một phần tài khoản';

  @override
  String get safePasswordSameAsLoginPasswordRule =>
      'Mật khẩu an toàn không được trùng với mật khẩu đăng nhập';

  @override
  String get loginRememberPassword => 'Ghi nhớ mật khẩu';

  @override
  String get loginForgotPassword => 'Quên mật khẩu?';

  @override
  String get loginButtonText => 'Đăng nhập';

  @override
  String loginVersionLabel(String version) {
    return 'Phiên bản：$version';
  }

  @override
  String get registerActionHasAccount => 'Đã có tài khoản? Đi đăng nhập';

  @override
  String get registerHintAccount => 'Tài khoản (6-20 ký tự)';

  @override
  String get registerHintPassword =>
      'Mật khẩu (8-20 ký tự, chữ hoa/thường và số)';

  @override
  String get registerHintConfirmPassword => 'Xác nhận mật khẩu';

  @override
  String get registerSafeNote =>
      'Mật khẩu an toàn dùng cho xác minh thiết bị mới, đặt lại mật khẩu đăng nhập.';

  @override
  String get registerHintSafePassword => 'Mật khẩu an toàn (8 chữ số)';

  @override
  String get registerHintSafeConfirm => 'Xác nhận mật khẩu an toàn';

  @override
  String get registerNicknameHint => 'Biệt danh';

  @override
  String get registerConfirmRequired => '*Vui lòng nhập lại mật khẩu';

  @override
  String get registerConfirmMismatch => '*Hai lần nhập mật khẩu không khớp';

  @override
  String get registerSafeConfirmRequired =>
      '*Vui lòng nhập lại mật khẩu an toàn';

  @override
  String get registerSafeConfirmMismatch =>
      '*Hai lần nhập mật khẩu an toàn không khớp';

  @override
  String get registerAgreementPrefix => 'Đăng ký nghĩa là bạn đồng ý';

  @override
  String get registerAgreementLink => '《Thỏa thuận người dùng》';

  @override
  String get registerAgreementToast =>
      'Vui lòng đọc và đồng ý thỏa thuận người dùng trước';

  @override
  String get registerButtonText => 'Đăng ký';

  @override
  String get registerSuccess => 'Đăng ký thành công';

  @override
  String get registerErrorPrefix => 'Đăng ký thất bại：';

  @override
  String get verifyDeviceSendSuccessToast => 'Mã xác minh đã được gửi';

  @override
  String get verifyDeviceCodeRequiredToast =>
      'Vui lòng nhập mã xác minh 6 chữ số';

  @override
  String get verifyDeviceTitle => 'Xác minh thiết bị gốc';

  @override
  String verifyDeviceAccountTip(String account) {
    return 'Tài khoản $account cần xác minh thiết bị gốc.';
  }

  @override
  String get verifyDeviceInstruction =>
      'Vui lòng nhập mã xác minh 6 số được gửi đến thiết bị gốc.';

  @override
  String verifyDeviceResendWithCountdown(int countdown) {
    return 'Gửi lại ($countdown)';
  }

  @override
  String get verifyDeviceResend => 'Gửi lại';

  @override
  String get verifyWayTitle => 'Chọn phương thức xác minh';

  @override
  String get verifyWayLoginPrompt => 'Đăng nhập trên thiết bị mới cần xác minh';

  @override
  String get verifyWaySecurityNote =>
      'Để bảo vệ tài khoản, hãy chọn một trong các cách sau để xác minh';

  @override
  String get verifyWayDeviceSubtitle =>
      'Gửi mã đến thiết bị gốc, nhập mã để hoàn tất.';

  @override
  String get verifyWaySafePasswordSubtitle =>
      'Nhập mật khẩu an toàn 8 số đã đặt để xác minh.';

  @override
  String get authSubmitButton => 'Gửi';

  @override
  String get safePasswordVerifyTitle => 'Xác minh mật khẩu an toàn';

  @override
  String get safePasswordVerifyInstruction =>
      'Vui lòng nhập mật khẩu an toàn 8 chữ số đã liên kết để hoàn tất xác minh.';

  @override
  String get safePasswordFieldHint => 'Mật khẩu an toàn (8 chữ số)';

  @override
  String get safePasswordErrorRequired =>
      '*Vui lòng nhập mật khẩu an toàn 8 chữ số';

  @override
  String get safePasswordErrorDigitsOnly =>
      '*Mật khẩu an toàn phải là 8 chữ số';

  @override
  String get safePasswordErrorRule =>
      '*Mật khẩu an toàn không được là số trùng hoặc liên tiếp';

  @override
  String get verifyErrorUserNotExist => 'Người dùng không tồn tại';

  @override
  String get verifyErrorPasswordIncorrect => 'Mật khẩu không đúng';

  @override
  String get verifyErrorUntrustedDevice => 'Thiết bị không đáng tin';

  @override
  String get verifyErrorIllegalMethod => 'Phương thức xác minh không hợp lệ';

  @override
  String get verifyErrorCodeSent => 'Gửi mã xác minh thành công';

  @override
  String get verifyErrorCodeIncorrect => 'Mã xác minh không đúng';

  @override
  String get verifyErrorCodeFrequent =>
      'Gửi mã quá thường xuyên, vui lòng thử lại sau';

  @override
  String get verifyErrorSafePasswordIncorrect => 'Mật khẩu an toàn không đúng';

  @override
  String get verifyErrorService => 'Dịch vụ lỗi, vui lòng thử lại sau';

  @override
  String get splashInitErrorDescription =>
      'Khởi tạo thất bại, vui lòng kiểm tra cấu hình';

  @override
  String get splashRetryButton => 'Thử lại';

  @override
  String get splashInitFailedMessage => 'Khởi tạo IM thất bại';

  @override
  String splashInitException(String error) {
    return 'Lỗi khởi tạo IM: $error';
  }

  @override
  String get loginVerificationIncomplete => 'Xác minh chưa hoàn tất';

  @override
  String get loginInProgress => 'Đang đăng nhập...';

  @override
  String get loginForceDialogContent =>
      'Tài khoản này đã đăng nhập trên thiết bị khác. Nếu không phải bạn, mật khẩu có thể đã lộ, hãy đổi mật khẩu kịp thời';

  @override
  String get loginErrorClientTypeDisabled => 'Loại ứng dụng bị vô hiệu';

  @override
  String get loginErrorDeviceDisabled => 'Thiết bị bị vô hiệu';

  @override
  String get loginErrorIpDisabled => 'IP bị vô hiệu';

  @override
  String get loginErrorInternalIpRequired => 'Không phải IP nội bộ';

  @override
  String get loginErrorAccountClientForbidden =>
      'Loại tài khoản này không được đăng nhập loại ứng dụng này';

  @override
  String get loginErrorVersionDeprecated =>
      'Phiên bản hiện tại đã ngừng hỗ trợ, vui lòng cập nhật!';

  @override
  String get loginErrorNonInternalDevice => 'Thiết bị không nội bộ';

  @override
  String get loginCopyDeviceId => 'Sao chép ID thiết bị';

  @override
  String get loginCopyDeviceIdLoading => 'Đang sao chép ID thiết bị...';

  @override
  String get loginDeviceIdCopied => 'Đã sao chép ID thiết bị';

  @override
  String loginErrorFallback(int code) {
    return 'Đăng nhập thất bại($code)';
  }

  @override
  String get resetPasswordLengthRule => 'Mật khẩu mới phải 8-20 ký tự';

  @override
  String get resetPasswordFormatRule =>
      'Định dạng mật khẩu mới không đúng (phải gồm số, chữ hoa và chữ thường)';

  @override
  String get forgotAccountNotExist => 'Tài khoản không tồn tại';

  @override
  String get forgotFeatureMaintenance => 'Tính năng này đang được bảo trì!';

  @override
  String get commonServiceExceptionShort => 'Dịch vụ lỗi';

  @override
  String get registerAccountLengthRule => 'Tài khoản phải từ 6-20 ký tự';

  @override
  String get registerAccountFormatRule =>
      'Định dạng tài khoản không đúng (phải gồm chữ và số)';

  @override
  String get registerAccountExists => 'Tài khoản đã tồn tại';

  @override
  String get registerPasswordLengthRule => 'Mật khẩu đăng nhập phải 8-20 ký tự';

  @override
  String get registerPasswordFormatRule =>
      'Định dạng mật khẩu đăng nhập không đúng (phải gồm số, chữ hoa và chữ thường)';

  @override
  String get registerSafePasswordLengthRule =>
      'Mật khẩu an toàn phải là 8 chữ số';

  @override
  String get registerSafePasswordFormatRule =>
      'Mật khẩu an toàn phải là 8 chữ số';

  @override
  String get registerSafePasswordDigitsRule =>
      'Mật khẩu an toàn phải là 8 chữ số';

  @override
  String get registerSafePasswordDuplicateRule =>
      'Mật khẩu an toàn không được là số giống nhau';

  @override
  String get registerSafePasswordSequenceRule =>
      'Mật khẩu an toàn không được là số liên tiếp';

  @override
  String get registerNicknameLengthRule => 'Biệt danh phải từ 1-64 ký tự';

  @override
  String get registerInviteCodeFormatRule => 'Mã mời không hợp lệ';

  @override
  String get deviceManagementTitle => 'Quản lý thiết bị';

  @override
  String get deviceKickDialogTitle => 'Xác nhận thao tác';

  @override
  String get deviceKickDialogContent =>
      'Bạn có chắc muốn buộc thiết bị này đăng xuất không?';

  @override
  String get deviceKickSuccess => 'Đã buộc thiết bị đăng xuất';

  @override
  String get deviceReloadButton => 'Tải lại';

  @override
  String get deviceEmptyMessage => 'Không có thiết bị trực tuyến';

  @override
  String get deviceCurrentTag => 'Thiết bị hiện tại';

  @override
  String get deviceKickAction => 'Buộc đăng xuất';

  @override
  String get deviceInfoDeviceId => 'ID thiết bị：';

  @override
  String get deviceInfoOsVersion => 'Phiên bản hệ thống：';

  @override
  String get deviceInfoIpAddress => 'Địa chỉ IP：';

  @override
  String get deviceInfoLoginTime => 'Thời gian đăng nhập：';

  @override
  String get deviceTypeAndroid => 'Thiết bị Android';

  @override
  String get deviceTypeIOS => 'Thiết bị iOS';

  @override
  String get deviceTypePC => 'Ứng dụng PC';

  @override
  String get deviceTypeMac => 'Ứng dụng Mac';

  @override
  String get deviceTypeWeb => 'Ứng dụng Web';

  @override
  String get deviceTypeRest => 'Kết nối REST';

  @override
  String get deviceTypeHarmony => 'Thiết bị Harmony';

  @override
  String get deviceTypeWinPhone => 'Thiết bị WinPhone';

  @override
  String get deviceTypeUnknown => 'Thiết bị không xác định';

  @override
  String get changePasswordTitle => 'Đổi mật khẩu đăng nhập';

  @override
  String get changePasswordInstruction =>
      'Để bảo vệ tài khoản, hãy xác minh rồi đặt mật khẩu mới';

  @override
  String get changePasswordOldHint => 'Vui lòng nhập mật khẩu hiện tại';

  @override
  String get changePasswordSafeHint =>
      'Vui lòng nhập mật khẩu an toàn (8 chữ số)';

  @override
  String get changePasswordNewHint =>
      'Mật khẩu mới (8-20 ký tự, chữ hoa/thường và số)';

  @override
  String get changePasswordConfirmHint => 'Xác nhận mật khẩu đăng nhập mới';

  @override
  String get changePasswordSubmit => 'Xác nhận thay đổi';

  @override
  String get changePasswordSuccess =>
      'Đổi mật khẩu thành công, vui lòng đăng nhập lại!';

  @override
  String get changePasswordOldIncorrect => 'Mật khẩu cũ không đúng';

  @override
  String get changeSafePasswordTitle => 'Đổi mật khẩu an toàn';

  @override
  String get changeSafePasswordOldHint => 'Mật khẩu an toàn cũ';

  @override
  String get changeSafePasswordOldRequired =>
      '*Vui lòng nhập mật khẩu an toàn cũ';

  @override
  String get changeSafePasswordNewHint => 'Mật khẩu an toàn mới (8 chữ số)';

  @override
  String get changeSafePasswordConfirmHint =>
      'Xác nhận mật khẩu an toàn mới (8 chữ số)';

  @override
  String get changeSafePasswordSuccess => 'Đổi mật khẩu an toàn thành công';

  @override
  String get changeSafePasswordOldIncorrect => 'Mật khẩu cũ không đúng';

  @override
  String get changeSafePasswordLengthRule => 'Mật khẩu mới phải là 8 chữ số';

  @override
  String get changeSafePasswordDuplicateRule =>
      'Mật khẩu mới không được là số giống nhau';

  @override
  String get changeSafePasswordSequenceRule =>
      'Mật khẩu mới không được là số liên tiếp';

  @override
  String get changeSafePasswordFormatRule =>
      'Định dạng mật khẩu mới không đúng (phải gồm số, chữ hoa và chữ thường)';

  @override
  String get changeSafePasswordSameAsLoginPasswordRule =>
      'Mật khẩu mới không được trùng với mật khẩu đăng nhập';

  @override
  String get changeSafePasswordNewSameAsOld =>
      '*Mật khẩu an toàn mới không được trùng mật khẩu cũ';

  @override
  String get securitySettingsTitle => 'Cài đặt bảo mật';

  @override
  String get securitySettingsLoginPassword => 'Mật khẩu đăng nhập';

  @override
  String get securitySettingsChangeLoginPassword => 'Đổi mật khẩu đăng nhập';

  @override
  String get securitySettingsSafePassword => 'Mật khẩu an toàn';

  @override
  String get securitySettingsChangeSafePassword => 'Đổi mật khẩu an toàn';

  @override
  String get securitySettingsDeviceManagement => 'Quản lý thiết bị trực tuyến';

  @override
  String get teamAnnouncementTitle => 'Thông báo nhóm';

  @override
  String get teamAnnouncementUpdateFailed => 'Cập nhật thông báo nhóm thất bại';

  @override
  String get teamAnnouncementUpdated => 'Thông báo nhóm đã được cập nhật';

  @override
  String get teamAnnouncementEdit => 'Chỉnh sửa';

  @override
  String get teamAnnouncementEmpty => 'Chưa có thông báo nhóm';

  @override
  String teamSettingTeamId(String teamId) {
    return 'ID nhóm: $teamId';
  }

  @override
  String get teamSettingMemberLimitReached =>
      'Số thành viên nhóm đã đạt giới hạn';

  @override
  String get teamSettingTransferOwnerOnlyOwner =>
      'Chỉ trưởng nhóm có thể chuyển quyền nhóm';

  @override
  String get teamSettingSelectMember => 'Vui lòng chọn thành viên';

  @override
  String get teamSettingTransferSelf => 'Không thể chuyển cho chính bạn';

  @override
  String get teamSettingTransferTitle => 'Chuyển quyền trưởng nhóm';

  @override
  String teamSettingTransferConfirm(String name) {
    return 'Xác nhận chuyển trưởng nhóm cho $name?';
  }

  @override
  String get teamSettingTransferSuccess => 'Đã chuyển trưởng nhóm';

  @override
  String get teamSettingTransferFailed => 'Chuyển trưởng nhóm thất bại';

  @override
  String get teamSettingMuteNotifications => 'Tin nhắn làm phiền';

  @override
  String get teamSettingPinChat => 'Ghim cuộc trò chuyện';

  @override
  String get teamSettingSearchHistory => 'Tìm nội dung trò chuyện';

  @override
  String get teamSettingSearchCloudHistory =>
      'Tìm nội dung trò chuyện trên đám mây';

  @override
  String get teamSettingMyNickname => 'Biệt danh của tôi trong nhóm';

  @override
  String get teamSettingAddMember => 'Thêm thành viên';

  @override
  String get teamSettingRemoveMember => 'Xóa thành viên';

  @override
  String get teamSettingNoOwnerOrManager =>
      'Chưa có trưởng nhóm hoặc quản trị viên';

  @override
  String get teamSettingsNormalMembersTitle => 'Thành viên nhóm';

  @override
  String teamSettingMembersTitle(int count, int limit) {
    return 'Thành viên nhóm ($count/$limit)';
  }

  @override
  String get teamSettingClearChat => 'Xóa lịch sử trò chuyện';

  @override
  String get teamSettingClearChatConfirm =>
      'Xác nhận xóa lịch sử trò chuyện của nhóm này?';

  @override
  String get teamSettingClearChatFailed => 'Xóa lịch sử trò chuyện thất bại';

  @override
  String get teamSettingChatCleared => 'Đã xóa lịch sử trò chuyện';

  @override
  String get teamSettingEditButton => 'Chỉnh sửa';

  @override
  String get teamSettingRoleOwner => 'Trưởng nhóm';

  @override
  String get teamSettingRoleManager => 'Quản trị viên';

  @override
  String get enterpriseAuthTitle => 'Xác thực doanh nghiệp';

  @override
  String get enterpriseAuthShortNameHint =>
      'Vui lòng nhập tên viết tắt doanh nghiệp';

  @override
  String get enterpriseAuthRealNameHint => 'Vui lòng nhập tên thật';

  @override
  String get enterpriseAuthShortNameLabel => 'Tên viết tắt';

  @override
  String get enterpriseAuthRealNameLabel => 'Tên thật';

  @override
  String get enterpriseAuthCodeLabel => 'Mã số';

  @override
  String get enterpriseAuthSave => 'Lưu';

  @override
  String get otherSettingsTitle => 'Cài đặt khác';

  @override
  String get otherSettingsChatSection => 'Trò chuyện';

  @override
  String get otherSettingsShowMessageTime => 'Hiển thị thời gian mỗi tin nhắn';

  @override
  String get otherSettingsAutoTranslate => 'Tự động dịch tin nhắn';

  @override
  String get otherSettingsUploadLogs => 'Tải lên nhật ký';

  @override
  String get switchAccountRemoveTitle => 'Gỡ tài khoản';

  @override
  String get switchAccountRemoveConfirm =>
      'Bạn có chắc muốn xóa tài khoản này?';

  @override
  String get conversationPin => 'Ghim trò chuyện';

  @override
  String get conversationUnpin => 'Bỏ ghim trò chuyện';

  @override
  String get conversationEditRemark => 'Sửa ghi chú';

  @override
  String get conversationRemarkInputHint => 'Nhập ghi chú';

  @override
  String get conversationMute => 'Tắt thông báo';

  @override
  String get conversationUnmute => 'Bỏ tắt thông báo';

  @override
  String get conversationMuteEnabled => 'Đã bật không làm phiền';

  @override
  String get conversationMuteDisabled => 'Đã tắt không làm phiền';

  @override
  String get conversationMuteFailed =>
      'Thiết lập thất bại, vui lòng thử lại sau';

  @override
  String get networkUnavailableToast => 'Mạng không khả dụng';

  @override
  String get remarkCleared => 'Đã xóa ghi chú';

  @override
  String get remarkUpdated => 'Đã cập nhật ghi chú';

  @override
  String remarkUpdateFailedWithCode(Object code) {
    return 'Cập nhật thất bại ($code)';
  }

  @override
  String get conversationDeleteConfirm => 'Xác nhận xóa tin nhắn?';

  @override
  String get conversationPlaceholderSelect =>
      'Hãy chọn một cuộc trò chuyện để bắt đầu';

  @override
  String get switchAccountAdd => 'Thêm tài khoản';

  @override
  String get switchAccountEmpty => 'Chưa có tài khoản để chuyển';

  @override
  String get switchAccountTapAvatar => 'Chạm ảnh đại diện để chuyển tài khoản';

  @override
  String get switchAccountCurrent => 'Đang dùng';

  @override
  String get switchAccountSwitching => 'Đang chuyển...';

  @override
  String get switchAccountClear => 'Xóa';

  @override
  String get notificationMessageTypeText => 'Văn bản';

  @override
  String get notificationMessageTypeImage => 'Hình ảnh';

  @override
  String get notificationMessageTypeVideo => 'Video';

  @override
  String get notificationMessageTypeAudio => 'Âm thanh';

  @override
  String get notificationMessageTypeLocation => 'Vị trí';

  @override
  String get notificationMessageTypeFile => 'Tệp';

  @override
  String get notificationMessageTypeCustom => 'Tùy chỉnh';

  @override
  String get notificationMessageTypeNotification => 'Thông báo';

  @override
  String get notificationMessageTypeTip => 'Nhắc nhở';

  @override
  String get notificationMessageTypeUnknown => 'Tin nhắn';

  @override
  String get changePasswordVerifyWithCurrent =>
      'Xác minh bằng mật khẩu hiện tại';

  @override
  String get changePasswordVerifyWithSafe => 'Xác minh bằng mật khẩu an toàn';

  @override
  String get securityCodeHintSixDigits => 'Vui lòng nhập mã 6 chữ số';

  @override
  String get securityGetCode => 'Lấy mã';

  @override
  String get securityClipboardNotSixDigits =>
      'Nội dung clipboard không phải 6 chữ số';

  @override
  String get securityCodeHint => 'Vui lòng nhập mã xác minh';

  @override
  String get commonPaste => 'Dán';

  @override
  String contactNicknameLabel(String nickname) {
    return 'Biệt danh: $nickname';
  }

  @override
  String get contactRequestAddFriend => 'Yêu cầu kết bạn';

  @override
  String get contactDirectAddFriend => 'Thêm bạn trực tiếp';

  @override
  String get contactSourceWecom => 'WeCom';

  @override
  String get contactCertificateInfo => 'Thông tin giấy phép';

  @override
  String get contactEnterpriseInfo => 'Thông tin doanh nghiệp';

  @override
  String get contactFrom => 'Đến từ';

  @override
  String get contactEnterprise => 'Doanh nghiệp';

  @override
  String get contactCertification => 'Chứng nhận';

  @override
  String get contactRealName => 'Tên thật';

  @override
  String get contactComment => 'Tên ghi chú';

  @override
  String get contactSave => 'Lưu';

  @override
  String get contactNoConversation => 'Chưa có hội thoại';

  @override
  String contactDeleteSpecificFriend(String name) {
    return 'Xóa bạn $name?';
  }

  @override
  String get contactDelete => 'Xóa';

  @override
  String get contactFriendRequestSent => 'Đã gửi yêu cầu kết bạn';

  @override
  String get contactAddFriendSuccess => 'Thêm bạn thành công';

  @override
  String get verifyAgreeMessageText =>
      'Chúng ta đã là bạn, bắt đầu trò chuyện nhé~';

  @override
  String get contactNoPermissionAddFriend => 'Không có quyền thêm bạn';

  @override
  String get contactServiceException => 'Dịch vụ lỗi';

  @override
  String get contactNoChatHistory => 'Không có lịch sử trò chuyện';

  @override
  String get contactClearHistorySuccess => 'Đã xóa lịch sử trò chuyện';

  @override
  String get contactClearHistoryFailed => 'Xóa lịch sử trò chuyện thất bại';

  @override
  String get contactClearHistoryTitle => 'Xóa lịch sử trò chuyện';

  @override
  String get contactClearHistoryContent =>
      'Xác nhận xóa lịch sử trò chuyện với liên hệ này?';

  @override
  String get contactConfirm => 'Xác nhận';

  @override
  String get contactCancel => 'Hủy';

  @override
  String get contactFindChatContent => 'Tìm nội dung trò chuyện';

  @override
  String get contactDoNotDisturb => 'Không làm phiền';

  @override
  String get contactStickConversation => 'Ghim trò chuyện';

  @override
  String get contactBlockUser => 'Thêm vào danh sách đen';

  @override
  String get contactClearChatHistory => 'Xóa lịch sử trò chuyện';

  @override
  String get contactDeleteFriendAction => 'Xóa bạn';

  @override
  String get contactBlacklistNotice =>
      'Đã thêm đối phương vào danh sách đen, không thể gửi/nhận tin';

  @override
  String get contactProfileEdit => 'Chỉnh sửa';

  @override
  String get contactNickname => 'Biệt danh';

  @override
  String get contactAddFriend => 'Thêm bạn';

  @override
  String get contactSendMessage => 'Gửi tin nhắn';

  @override
  String contactIdLabel(String id) {
    return 'ID: $id';
  }

  @override
  String get searchHint => 'Tìm kiếm';

  @override
  String get loginFailed => 'Đăng nhập thất bại';

  @override
  String homeTrayTooltip(
      String service, String account, String remark, String nickname) {
    return 'Máy chủ:  $service\nTài khoản:  $account\nGhi chú:  $remark\nBiệt danh:  $nickname';
  }

  @override
  String get trayMenuShow => 'Hiển thị ứng dụng';

  @override
  String get trayMenuExit => 'Thoát';

  @override
  String get errorUnknown => 'Lỗi không xác định';

  @override
  String get homeWindowsTitleFallback => 'VNMarts';

  @override
  String get homeQuickAccountPanelLabel => 'Chuyển đổi tài khoản';

  @override
  String get quickAccountEmptyTitle => 'Chưa thêm tài khoản nào';

  @override
  String get quickAccountEmptySubtitle =>
      'Tài khoản sẽ được lưu sau khi đăng nhập, hoặc nhấn dấu + góc trên phải để thêm nhanh.';

  @override
  String get quickAccountRefresh => 'Làm mới';

  @override
  String get quickAccountAddGroup => 'Thêm nhóm';

  @override
  String get quickAccountAddAccount => 'Thêm tài khoản';

  @override
  String get quickAccountUnnamedGroup => 'Nhóm chưa đặt tên';

  @override
  String get quickAccountUnnamed => 'Chưa đặt tên';

  @override
  String get quickAccountEditGroup => 'Sửa nhóm';

  @override
  String get quickAccountCurrentTag => 'Hiện tại';

  @override
  String get quickAccountRefreshFailed => 'Làm mới thất bại, hãy thử lại sau';

  @override
  String get quickAccountSwitchFailed => 'Chuyển đổi thất bại, hãy thử lại';

  @override
  String get quickAccountRemarkTitle => 'Đặt ghi chú';

  @override
  String get quickAccountRemarkHint => 'Nhập ghi chú tài khoản';

  @override
  String quickAccountRemoveAccountConfirm(String name) {
    return 'Xóa $name khỏi danh sách?';
  }

  @override
  String get quickAccountNewGroupTitle => 'Nhóm mới';

  @override
  String get quickAccountRenameGroupTitle => 'Đổi tên nhóm';

  @override
  String get quickAccountGroupNameHint => 'Nhập tên nhóm';

  @override
  String get quickAccountDeleteGroupTitle => 'Xóa nhóm';

  @override
  String get quickAccountDeleteGroupConfirm => 'Bạn có chắc muốn xóa nhóm này?';

  @override
  String get quickAccountMenuRenameGroup => 'Đổi tên nhóm';

  @override
  String get quickAccountMenuDeleteGroup => 'Xóa nhóm';

  @override
  String get quickAccountMenuRemoveFromGroup => 'Bỏ khỏi nhóm';

  @override
  String quickAccountMenuMoveTo(String name) {
    return 'Chuyển đến $name';
  }

  @override
  String get languageFollowSystem => 'Tuân theo hệ thống';

  @override
  String get serviceButtonLabel => 'Vui lòng chọn máy chủ';

  @override
  String get serviceListTitle => 'Tiêu đề danh sách dịch vụ';

  @override
  String get serviceListEmpty => 'Không có máy chủ nào khả dụng.';

  @override
  String get serviceUnnamed => 'Dịch vụ chưa đặt tên';

  @override
  String serviceIdLabel(String id) {
    return 'ID: $id';
  }

  @override
  String get serviceCurrentTag => 'Mặc định';

  @override
  String serviceRemarkValue(String value) {
    return 'Ghi chú: $value';
  }

  @override
  String get serviceEditTitle => 'Chỉnh sửa máy chủ';

  @override
  String get serviceRemarkLabel => 'Ghi chú';

  @override
  String get serviceRemarkHint => 'Nhập ghi chú';

  @override
  String get serviceServiceIdLabel => 'ID máy chủ';

  @override
  String get serviceServiceIdHint => 'Vui lòng nhập ID máy chủ.';

  @override
  String get serviceSetDefault => 'Đặt làm mặc định';

  @override
  String get serviceSave => 'Lưu';

  @override
  String get serviceDelete => 'Xóa';

  @override
  String get serviceDeleteConfirm => 'Xác nhận xóa máy chủ này?';

  @override
  String get serviceToastRemarkRequired => 'Vui lòng nhập ghi chú';

  @override
  String get serviceToastIdRequired => 'Vui lòng nhập ID máy chủ';

  @override
  String get serviceRestartTitle => 'Cần khởi động lại';

  @override
  String get serviceRestartContent =>
      'Bạn đã chuyển dịch vụ. Khởi động lại ứng dụng để áp dụng cấu hình mới?';

  @override
  String get serviceRestartLater => 'Để sau';

  @override
  String get serviceRestartNow => 'Khởi động lại ngay';

  @override
  String get desktopSettingsCleanAccountsData =>
      'Xóa tất cả tài khoản (bảo toàn dữ liệu)';

  @override
  String get desktopSettingsCleanMediaMessage =>
      'Xóa tất cả tin nhắn đa phương tiện';

  @override
  String get desktopSettingsCleanAllData => 'Xóa tất cả thông tin';

  @override
  String get desktopSettingsCleanAccountsDataConfirm =>
      'Xóa bộ nhớ đệm tài khoản?';

  @override
  String get desktopSettingsCleanAccountsDataSuccess =>
      'Đã xóa bộ nhớ đệm tài khoản';

  @override
  String get desktopSettingsCleanAccountsDataFailed =>
      'Xóa bộ nhớ đệm tài khoản thất bại';

  @override
  String get desktopSettingsCleanMediaMessageConfirm =>
      'Are you sure you want to delete the media messages?';

  @override
  String get desktopSettingsCleanMediaMessageSuccess => 'Đã xóa dữ liệu media';

  @override
  String get desktopSettingsCleanMediaMessageFailed =>
      'Xóa dữ liệu media thất bại';

  @override
  String get desktopSettingsCleanAllDataConfirm =>
      'Bạn có chắc chắn muốn xóa tất cả dữ liệu không?';

  @override
  String get desktopSettingsCleanAllDataSuccess => 'Đã xóa toàn bộ dữ liệu';

  @override
  String get desktopSettingsCleanAllDataFailed =>
      'Xóa toàn bộ dữ liệu thất bại';

  @override
  String get cancel => 'Hủy bỏ';

  @override
  String get ok => 'Chắc chắn';

  @override
  String get notificationMessageTypeSticker => '[Nhãn dán]';

  @override
  String get notificationMessageTypeUserCard => '[Danh thiếp]';

  @override
  String get desktopSettingOpenLogDirectory => 'Mở thư mục nhật ký';

  @override
  String get pleaseAddSeverDialogContent => 'Vui lòng thêm máy chủ.';

  @override
  String get serverLocale => 'Ngôn ngữ đẩy';

  @override
  String get logUploadSuccess =>
      'Tải lên thành công, liên kết nhật ký đã được tạo. Quay lại cửa sổ trò chuyện, dán và gửi cho khách hàng.';

  @override
  String get servicePushLanguage => 'Ngôn ngữ';

  @override
  String get teamMuteAdmin => '- Các tin nhắn sau vẫn được thông báo';

  @override
  String get teamMuteAdminSubTitle =>
      'Tin nhắn @Me, @Everyone, Chủ nhóm & Quản trị viên';

  @override
  String get teamMessageHistory => 'Lịch sử trò chuyện';

  @override
  String get discoverRetryWithProxy =>
      'Hãy thử lại bằng cách sử dụng đường dây VIP.';

  @override
  String get registerInviteCode => 'Mã mời';

  @override
  String get registerInviteCodeRule =>
      '*Mã mời có độ dài từ 6 đến 20 ký tự và bao gồm sự kết hợp giữa chữ cái và số.';
}
