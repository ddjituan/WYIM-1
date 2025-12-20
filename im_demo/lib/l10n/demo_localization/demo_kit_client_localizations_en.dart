// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'demo_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class DemoKitClientLocalizationsEn extends DemoKitClientLocalizations {
  DemoKitClientLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Netease IM';

  @override
  String get yunxinName => 'Netease CommsEase';

  @override
  String get yunxinDesc => 'Stable instant messaging service';

  @override
  String get welcomeButton => 'register/login';

  @override
  String get message => 'message';

  @override
  String get contact => 'contact';

  @override
  String get mine => 'mine';

  @override
  String get conversation => 'conversation';

  @override
  String get dataIsLoading => 'Loading...';

  @override
  String tabMineAccount(String account) {
    return 'Account:$account';
  }

  @override
  String get mineCollect => 'Collect';

  @override
  String get mineAbout => 'About';

  @override
  String get mineSetting => 'Setting';

  @override
  String get mineVersion => 'Version';

  @override
  String get mineProduct => 'Product introduction';

  @override
  String get userInfoTitle => 'User info';

  @override
  String get userInfoAvatar => 'Avatar';

  @override
  String get userInfoAccount => 'Account';

  @override
  String get userInfoNickname => 'Nickname';

  @override
  String get userInfoSexual => 'Sex';

  @override
  String get userInfoBirthday => 'Birthday';

  @override
  String get userInfoPhone => 'Phone';

  @override
  String get userInfoEmail => 'Email';

  @override
  String get userInfoSign => 'Signature';

  @override
  String get userInfoAvatarUploadFailed => 'Avatar upload failed';

  @override
  String get userInfoSelectPhoto => 'Choose Photo';

  @override
  String get userInfoSelectVideo => 'Choose Video';

  @override
  String get actionCopySuccess => 'Copy success!';

  @override
  String get sexualMale => 'Male';

  @override
  String get sexualFemale => 'Female';

  @override
  String get sexualUnknown => 'Unknown';

  @override
  String get userInfoComplete => 'Complete';

  @override
  String get requestFail => 'Request fail';

  @override
  String get mineLogout => 'Logout';

  @override
  String get logoutDialogContent =>
      'Are you sure to log out of the current login account?';

  @override
  String get logoutDialogAgree => 'YES';

  @override
  String get logoutDialogDisagree => 'NO';

  @override
  String get settingNotify => 'Notify';

  @override
  String get settingClearCache => 'Clear cache';

  @override
  String get settingPlayMode => 'Handset mode';

  @override
  String get settingFilterNotify => 'Filter notify';

  @override
  String get settingFriendDeleteMode => 'Delete notes when deleting friends';

  @override
  String get settingMessageReadMode => 'Message read and unread function';

  @override
  String get settingNotifyInfo => 'New message notification';

  @override
  String get settingNotifyMode => 'Message reminder mode';

  @override
  String get settingNotifyModeRing => 'Ring Mode';

  @override
  String get settingNotifyModeShake => 'Vibration Mode';

  @override
  String get settingNotifyPush => 'Push settings';

  @override
  String get settingNotifyPushSync => 'Receive pushes synchronously on PC/Web';

  @override
  String get settingNotifyPushDetail =>
      'Notification bar does not show message details';

  @override
  String get clearMessage => 'Clear all chat history';

  @override
  String get clearSdkCache => 'Clear SDK file cache';

  @override
  String get clearMessageTips => 'Chat history has been cleaned up';

  @override
  String cacheSizeText(String size) {
    return '$size M';
  }

  @override
  String get notUsable => 'Feature not yet available';

  @override
  String get settingFail => 'Setting failed';

  @override
  String get settingSuccess => 'Set successfully';

  @override
  String get customMessage => '[Custom Message]';

  @override
  String get localConversation => 'Local Conversation';

  @override
  String get settingAndResetTips =>
      'The setting succeeds and takes effect after the restart';

  @override
  String get swindleTips =>
      'For test only. Beware of money transfer, lottery winnings & strange call scams.';

  @override
  String get aiStreamMode => 'AI Stream Mode';

  @override
  String get language => 'Language';

  @override
  String get languageChinese => '中文';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageVietnamese => 'Tiếng Việt';

  @override
  String get save => 'Save';

  @override
  String get kickedOff => 'Kicked Off';

  @override
  String get commonConfirm => '确定';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get homeConversationStatusOnline => '消息(在线)';

  @override
  String get homeConversationStatusOffline => '消息(已离线)';

  @override
  String get homeConversationStatusConnecting => '消息(正在连接)';

  @override
  String get homeKickedOfflineOtherDevice => '您的账号已在其他设备登录，请重新登录。';

  @override
  String get homeKickedOfflineExpired => '登录状态已过期，请重新登录。';

  @override
  String get homeKickedOfflineByServer => '你的账号已被系统强制下线!';

  @override
  String get homeSecurityLoginAttemptPrompt => '您的账号正尝试登录一个新设备，如果登录成功';

  @override
  String get homeSecurityDialogTitle => '账号异常登录提醒';

  @override
  String get homeSecurityDialogContent =>
      '有人正通过密码登录你的账号，如果这不是你本人操作，你的密码已经泄漏。如果对方登录成功，本设备将会被强制退出登录。请立刻修改密码，慎防盗号。';

  @override
  String get homeSecurityDialogIgnore => '忽略';

  @override
  String get homeSecurityDialogChangePassword => '修改密码';

  @override
  String get homeSecurityLoginDeviceLabel => '登录设备';

  @override
  String get discover => '发现';

  @override
  String get dataStorageTitle => 'Data & Storage';

  @override
  String get dataStorageWifiSection => 'When using Wi-Fi';

  @override
  String get dataStoragePowerSavingSection => 'Power saving options';

  @override
  String get dataStorageAutoDownloadMedia => 'Auto download media';

  @override
  String get dataStoragePreloadMedia => 'Preload media';

  @override
  String get dataStorageAutoPlayGif => 'Auto-play GIFs';

  @override
  String get dataStorageAutoPlayVideo => 'Auto-play videos';

  @override
  String get dataStorageClearCacheTitle => 'Clear cache';

  @override
  String get dataStorageClearCacheConfirm =>
      'Cleared cache files cannot be recovered. Clear cache now?';

  @override
  String get dataStorageClearPersonalHistory => 'Clear personal chat history';

  @override
  String get dataStorageClearGroupHistory => 'Clear group chat history';

  @override
  String get dataStorageClearAllHistory => 'Clear all chat history';

  @override
  String get dataStorageConfirmClearPersonal =>
      'Cleared chat history cannot be recovered. Clear all personal chats?';

  @override
  String get dataStorageConfirmClearGroup =>
      'Cleared chat history cannot be recovered. Clear all group chats?';

  @override
  String get dataStorageConfirmClearAll =>
      'Cleared chat history cannot be recovered. Clear all chats?';

  @override
  String get dataStoragePersonalSuccess => 'Personal chat history cleared';

  @override
  String get dataStorageGroupSuccess => 'Group chat history cleared';

  @override
  String get dataStorageAllSuccess => 'All chat history cleared';

  @override
  String get dataStorageCacheClearedToast => 'Cache cleared';

  @override
  String get dataStorageCacheFailedToast => 'Failed to clear cache';

  @override
  String get dataStorageNoConversationToast => 'No conversations to clean';

  @override
  String get dataStoragePartialFailureToast =>
      'Some chats failed to clear. Try again later.';

  @override
  String get discoverInvalidActivationMessage => 'Activation code expired';

  @override
  String get discoverActivationErrorToast => 'Invalid activation code';

  @override
  String get discoverBindDialogTitle => 'Bind activation code';

  @override
  String get discoverBindHint => 'Enter activation code';

  @override
  String get discoverDialogCancel => 'Cancel';

  @override
  String get discoverDialogConfirm => 'Confirm';

  @override
  String get discoverChangeCode => 'Change activation code';

  @override
  String get discoverUnbindCode => 'Unbind activation code';

  @override
  String get discoverUnableToOpenTitle => 'Unable to open page';

  @override
  String get discoverRetryButton => 'Retry';

  @override
  String get homeSafePasswordTitle => '设置安全密码';

  @override
  String get homeSafePasswordDescription => '为了您的账户安全，请设置安全密码';

  @override
  String get homeSafePasswordSet => '设置';

  @override
  String get forgotActionBackToLogin => '返回登录';

  @override
  String get notificationSoundTitle => 'Notifications & Sounds';

  @override
  String get notificationSectionAppClosed => 'When app is closed';

  @override
  String get notificationSectionAppOpen => 'When app is open';

  @override
  String get notificationBackgroundC2C => 'Private chat notifications';

  @override
  String get notificationBackgroundGroup => 'Group chat notifications';

  @override
  String get notificationBackgroundGeneral => 'Message notifications';

  @override
  String get notificationBackgroundSound => 'Sound alerts';

  @override
  String get notificationForegroundC2C => 'Private chats';

  @override
  String get notificationForegroundGroup => 'Group chats';

  @override
  String get notificationForegroundGeneral => 'Message notifications';

  @override
  String get notificationForegroundSound => 'Sound alerts';

  @override
  String get notificationForegroundVibrate => 'Vibration alerts';

  @override
  String get forgotHintAccount => '账号';

  @override
  String get forgotHintSafePassword => '安全密码';

  @override
  String get forgotHintNewPassword => '新密码为8-20位,大小写字母与数字组合';

  @override
  String get forgotHintConfirmPassword => '确认新密码';

  @override
  String get forgotButtonReset => '重置密码';

  @override
  String get forgotSafePasswordRequired =>
      '*安全密码可用于新设备登录验证,重置登录密码。\n*请设置8位安全密码';

  @override
  String get forgotSafePasswordDigitsOnly =>
      '*安全密码可用于新设备登录验证,重置登录密码。\n*安全密码为8位数字';

  @override
  String get forgotSafePasswordDigitsRule =>
      '*安全密码可用于新设备登录验证,重置登录密码。\n*不可使用相同或者连续数字';

  @override
  String get forgotConfirmRequired => '*请再次输入新密码';

  @override
  String get forgotConfirmMismatch => '*两次输入的新密码不一致';

  @override
  String get forgotResetFailedPrefix => '重置失败：';

  @override
  String get loginErrorPrefix => '登录失败：';

  @override
  String get loginResetSuccess => '密码重置成功，请使用新密码登录';

  @override
  String get loginResetUnsupported => '暂不支持重置密码，请联系管理员';

  @override
  String get loginActionNoAccount => '还没账号？ 去注册';

  @override
  String get loginHintAccount => '账号';

  @override
  String get loginHintPassword => '密码';

  @override
  String get loginRememberPassword => '记住密码';

  @override
  String get loginForgotPassword => '忘记密码？';

  @override
  String get loginButtonText => '登录';

  @override
  String loginVersionLabel(String version) {
    return '版本号：$version';
  }

  @override
  String get registerActionHasAccount => '已有账号？ 去登录';

  @override
  String get registerHintAccount => '账号(6-20位)';

  @override
  String get registerHintPassword => '密码(8-20位)';

  @override
  String get registerHintConfirmPassword => '确认密码';

  @override
  String get registerSafeNote => '安全密码可用于新设备登录验证,重置登录密码。';

  @override
  String get registerHintSafePassword => '安全密码(8位数字)';

  @override
  String get registerHintSafeConfirm => '确认安全密码';

  @override
  String get registerNicknameHint => '昵称(你的微信昵称)';

  @override
  String get registerConfirmRequired => '*请再次输入密码';

  @override
  String get registerConfirmMismatch => '*两次输入的密码不一致';

  @override
  String get registerSafeConfirmRequired => '*请再次输入安全密码';

  @override
  String get registerSafeConfirmMismatch => '*两次输入的安全密码不一致';

  @override
  String get registerAgreementPrefix => '注册代表同意';

  @override
  String get registerAgreementLink => '《用户协议》';

  @override
  String get registerAgreementToast => '请先阅读并同意用户协议';

  @override
  String get registerButtonText => '注册';

  @override
  String get registerSuccess => '注册成功，请使用账号登录';

  @override
  String get registerErrorPrefix => '注册失败：';

  @override
  String get verifyDeviceSendSuccessToast => '验证码已发送';

  @override
  String get verifyDeviceCodeRequiredToast => '请输入6位验证码';

  @override
  String get verifyDeviceTitle => '原设备验证';

  @override
  String verifyDeviceAccountTip(String account) {
    return '账号 $account 需要进行原设备验证。';
  }

  @override
  String get verifyDeviceInstruction => '请输入发送到原设备的6位数字验证码。';

  @override
  String verifyDeviceResendWithCountdown(int countdown) {
    return '重新发送($countdown)';
  }

  @override
  String get verifyDeviceResend => '重新发送';

  @override
  String get verifyWayTitle => '选择验证方式';

  @override
  String get verifyWayLoginPrompt => '在新设备登录需要验证';

  @override
  String get verifyWaySecurityNote => '为了保障你的账号安全，需选择以下任一种方式进行验证';

  @override
  String get verifyWayDeviceSubtitle => '向原设备发送验证码，输入后完成验证。';

  @override
  String get verifyWaySafePasswordSubtitle => '输入设置好的8位安全密码完成验证。';

  @override
  String get authSubmitButton => '提交';

  @override
  String get safePasswordVerifyTitle => '安全密码验证';

  @override
  String get safePasswordVerifyInstruction => '请输入绑定的8位数字安全密码完成验证。';

  @override
  String get safePasswordFieldHint => '安全密码';

  @override
  String get safePasswordErrorRequired => '*请输入8位数字安全密码';

  @override
  String get safePasswordErrorDigitsOnly => '*安全密码为8位数字';

  @override
  String get safePasswordErrorRule => '*安全密码不可为相同或连续数字';

  @override
  String get verifyErrorUserNotExist => '用户不存在';

  @override
  String get verifyErrorPasswordIncorrect => '密码错误';

  @override
  String get verifyErrorUntrustedDevice => '非信任设备';

  @override
  String get verifyErrorIllegalMethod => '验证方式非法';

  @override
  String get verifyErrorCodeSent => '验证码发送成功';

  @override
  String get verifyErrorCodeIncorrect => '验证码不正确';

  @override
  String get verifyErrorCodeFrequent => '验证码发送频繁，请稍后重试';

  @override
  String get verifyErrorSafePasswordIncorrect => '安全密码不正确';

  @override
  String get verifyErrorService => '服务异常，请稍后重试';

  @override
  String get splashInitErrorDescription => '初始化失败，请检查配置';

  @override
  String get splashRetryButton => '重新尝试';

  @override
  String get splashInitFailedMessage => 'IM 初始化失败';

  @override
  String splashInitException(String error) {
    return 'IM 初始化异常：$error';
  }

  @override
  String get loginVerificationIncomplete => '验证未完成';

  @override
  String get loginInProgress => '正在登录...';

  @override
  String get loginForceDialogContent =>
      '当前账号已在其他设备上登录。若不是本人操作，你的登录密码可能已经泄漏，请及时修改密码';

  @override
  String get loginErrorClientTypeDisabled => 'Client type disabled';

  @override
  String get loginErrorDeviceDisabled => 'Device disabled';

  @override
  String get loginErrorIpDisabled => 'IP disabled';

  @override
  String get loginErrorInternalIpRequired => 'Non-internal IP';

  @override
  String get loginErrorAccountClientForbidden => '该账号类型禁止登录该客户端类型';

  @override
  String loginErrorFallback(int code) {
    return '登录失败($code)';
  }

  @override
  String get resetPasswordLengthRule =>
      'Password must be 8-20 characters and include letters and numbers.';

  @override
  String get resetPasswordFormatRule =>
      'Invalid password format. Use 8-20 characters with letters and numbers.';

  @override
  String get commonServiceExceptionShort => '服务异常';

  @override
  String get registerAccountLengthRule => '账号必须6-20位';

  @override
  String get registerAccountFormatRule => '账号格式不正确';

  @override
  String get registerAccountExists => '账号已存在';

  @override
  String get registerPasswordLengthRule =>
      'Password must be 8-20 characters and include letters and numbers.';

  @override
  String get registerPasswordFormatRule =>
      'Invalid password format. Use 8-20 characters with letters and numbers.';

  @override
  String get registerSafePasswordDigitsRule => '安全密码必须是8位数字';

  @override
  String get registerSafePasswordDuplicateRule => '安全密码不能是相同数字';

  @override
  String get registerSafePasswordSequenceRule => '安全密码不能是连续数字';

  @override
  String get deviceManagementTitle => 'Device management';

  @override
  String get deviceKickDialogTitle => 'Confirm action';

  @override
  String get deviceKickDialogContent => 'Kick this device offline?';

  @override
  String get deviceKickSuccess => 'Device kicked offline';

  @override
  String get deviceReloadButton => 'Reload';

  @override
  String get deviceEmptyMessage => 'No online devices';

  @override
  String get deviceCurrentTag => 'Current device';

  @override
  String get deviceKickAction => 'Kick offline';

  @override
  String get deviceInfoDeviceId => 'Device ID: ';

  @override
  String get deviceInfoOsVersion => 'OS version: ';

  @override
  String get deviceInfoIpAddress => 'IP address: ';

  @override
  String get deviceInfoLoginTime => 'Login time: ';

  @override
  String get deviceTypeAndroid => 'Android device';

  @override
  String get deviceTypeIOS => 'iOS device';

  @override
  String get deviceTypePC => 'PC client';

  @override
  String get deviceTypeMac => 'Mac client';

  @override
  String get deviceTypeWeb => 'Web client';

  @override
  String get deviceTypeRest => 'REST access';

  @override
  String get deviceTypeHarmony => 'Harmony device';

  @override
  String get deviceTypeWinPhone => 'WinPhone device';

  @override
  String get deviceTypeUnknown => 'Unknown device';

  @override
  String get changePasswordTitle => 'Change login password';

  @override
  String get changePasswordInstruction =>
      'Verify your account to set a new password.';

  @override
  String get changePasswordOldHint => 'Enter current password';

  @override
  String get changePasswordSafeHint => 'Enter the 8-digit security password';

  @override
  String get changePasswordNewHint => 'Enter new login password';

  @override
  String get changePasswordConfirmHint => 'Confirm new login password';

  @override
  String get changePasswordSubmit => 'Confirm change';

  @override
  String get changePasswordSuccess =>
      'Password changed successfully. Please sign in again!';

  @override
  String get changePasswordOldIncorrect => 'Incorrect current password';

  @override
  String get changeSafePasswordTitle => 'Change security password';

  @override
  String get changeSafePasswordOldHint => 'Enter current security password';

  @override
  String get changeSafePasswordOldRequired =>
      '*Please enter the current security password';

  @override
  String get changeSafePasswordNewHint => 'Set a new security password';

  @override
  String get changeSafePasswordConfirmHint =>
      'Confirm the new security password';

  @override
  String get changeSafePasswordSuccess =>
      'Security password updated successfully';

  @override
  String get changeSafePasswordOldIncorrect =>
      'Incorrect current security password';

  @override
  String get changeSafePasswordNewSameAsOld =>
      'The new security password cannot match the current one';

  @override
  String get securitySettingsTitle => 'Security settings';

  @override
  String get securitySettingsLoginPassword => 'Login password';

  @override
  String get securitySettingsChangeLoginPassword => 'Change login password';

  @override
  String get securitySettingsSafePassword => 'Security password';

  @override
  String get securitySettingsChangeSafePassword => 'Change security password';

  @override
  String get securitySettingsDeviceManagement => 'Online device management';

  @override
  String get teamAnnouncementTitle => 'Team announcement';

  @override
  String get teamAnnouncementUpdateFailed =>
      'Failed to update the announcement';

  @override
  String get teamAnnouncementUpdated => 'Announcement updated';

  @override
  String get teamAnnouncementEdit => 'Edit';

  @override
  String get teamAnnouncementEmpty => 'No announcements yet';

  @override
  String get teamSettingMemberLimitReached =>
      'This group has reached the member limit';

  @override
  String get teamSettingTransferOwnerOnlyOwner =>
      'Only the owner can transfer ownership';

  @override
  String get teamSettingSelectMember => 'Please select a member';

  @override
  String get teamSettingTransferSelf => 'You can\'t transfer to yourself';

  @override
  String get teamSettingTransferTitle => 'Transfer ownership';

  @override
  String teamSettingTransferConfirm(String name) {
    return 'Transfer ownership to $name?';
  }

  @override
  String get teamSettingTransferSuccess => 'Ownership transferred';

  @override
  String get teamSettingTransferFailed => 'Ownership transfer failed';

  @override
  String get teamSettingMuteNotifications => 'Mute notifications';

  @override
  String get teamSettingPinChat => 'Pin conversation';

  @override
  String get teamSettingSearchHistory => 'Search chat history';

  @override
  String get teamSettingSearchCloudHistory => '查找云端聊天内容';

  @override
  String get teamSettingMyNickname => 'My group nickname';

  @override
  String get teamSettingAddMember => 'Add members';

  @override
  String get teamSettingRemoveMember => 'Remove members';

  @override
  String get teamSettingNoOwnerOrManager => 'No owner or managers yet';

  @override
  String teamSettingMembersTitle(int count, int limit) {
    return 'Members ($count/$limit)';
  }

  @override
  String get teamSettingClearChat => 'Clear chat history';

  @override
  String get teamSettingClearChatConfirm =>
      'Clear all chat history for this group?';

  @override
  String get teamSettingClearChatFailed => 'Failed to clear chat history';

  @override
  String get teamSettingChatCleared => 'Chat history cleared';

  @override
  String get teamSettingEditButton => 'Edit';

  @override
  String get teamSettingRoleOwner => 'Owner';

  @override
  String get teamSettingRoleManager => 'Manager';

  @override
  String get enterpriseAuthTitle => 'Enterprise verification';

  @override
  String get enterpriseAuthShortNameHint => 'Enter enterprise short name';

  @override
  String get enterpriseAuthRealNameHint => 'Enter real name';

  @override
  String get enterpriseAuthShortNameLabel => 'Enterprise short name';

  @override
  String get enterpriseAuthRealNameLabel => 'Real name';

  @override
  String get enterpriseAuthCodeLabel => 'Code';

  @override
  String get enterpriseAuthSave => 'Save';

  @override
  String get otherSettingsTitle => 'Other settings';

  @override
  String get otherSettingsChatSection => 'Chat';

  @override
  String get otherSettingsShowMessageTime => 'Show timestamp for each message';

  @override
  String get switchAccountRemoveTitle => 'Remove account';

  @override
  String get switchAccountRemoveConfirm => 'Remove this account?';

  @override
  String get switchAccountAdd => 'Add account';

  @override
  String get switchAccountEmpty => 'No accounts to switch';

  @override
  String get switchAccountTapAvatar => 'Tap an avatar to switch accounts';

  @override
  String get switchAccountCurrent => 'Current';

  @override
  String get switchAccountSwitching => 'Switching...';

  @override
  String get switchAccountClear => 'Clear';

  @override
  String get notificationMessageTypeText => 'Text';

  @override
  String get notificationMessageTypeImage => 'Image';

  @override
  String get notificationMessageTypeVideo => 'Video';

  @override
  String get notificationMessageTypeAudio => 'Audio';

  @override
  String get notificationMessageTypeLocation => 'Location';

  @override
  String get notificationMessageTypeFile => 'File';

  @override
  String get notificationMessageTypeCustom => 'Custom message';

  @override
  String get notificationMessageTypeNotification => 'Notification message';

  @override
  String get notificationMessageTypeTip => 'Tip message';

  @override
  String get notificationMessageTypeUnknown => 'Message';

  @override
  String get changePasswordVerifyWithCurrent => 'Verify with current password';

  @override
  String get changePasswordVerifyWithSafe => 'Verify with security password';

  @override
  String get securityCodeHintSixDigits => 'Enter the 6-digit code';

  @override
  String get securityGetCode => 'Get code';

  @override
  String get securityClipboardNotSixDigits =>
      'Clipboard does not contain a 6-digit code';

  @override
  String get securityCodeHint => 'Enter the code';

  @override
  String get commonPaste => 'Paste';

  @override
  String contactNicknameLabel(String nickname) {
    return 'Nickname: $nickname';
  }

  @override
  String get contactRequestAddFriend => 'Request to add friend';

  @override
  String get contactDirectAddFriend => 'Add as friend directly';

  @override
  String get contactSourceWecom => 'WeCom';

  @override
  String get contactCertificateInfo => 'License info';

  @override
  String get contactEnterpriseInfo => 'Enterprise info';

  @override
  String get contactFrom => 'From';

  @override
  String get contactEnterprise => 'Enterprise';

  @override
  String get contactCertification => 'Certification';

  @override
  String get contactRealName => 'Real name';

  @override
  String get contactComment => 'Remark';

  @override
  String get contactSave => 'Save';

  @override
  String get contactNoConversation => 'No conversation';

  @override
  String contactDeleteSpecificFriend(String name) {
    return 'Delete friend $name?';
  }

  @override
  String get contactDelete => 'Delete';

  @override
  String get contactFriendRequestSent => 'Friend request sent';

  @override
  String get contactAddFriendSuccess => 'Friend added successfully';

  @override
  String get verifyAgreeMessageText =>
      'I accepted your friend request. Let\'s chat!';

  @override
  String get contactNoPermissionAddFriend => 'No permission to add this friend';

  @override
  String get contactServiceException => 'Service error';

  @override
  String get contactNoChatHistory => 'No chat history';

  @override
  String get contactClearHistorySuccess => 'Chat history cleared';

  @override
  String get contactClearHistoryFailed => 'Failed to clear chat history';

  @override
  String get contactClearHistoryTitle => 'Clear chat history';

  @override
  String get contactClearHistoryContent =>
      'Clear chat history with this contact?';

  @override
  String get contactConfirm => 'Confirm';

  @override
  String get contactCancel => 'Cancel';

  @override
  String get contactFindChatContent => 'Find chat content';

  @override
  String get contactDoNotDisturb => 'Do not disturb';

  @override
  String get contactStickConversation => 'Pin conversation';

  @override
  String get contactBlockUser => 'Block user';

  @override
  String get contactClearChatHistory => 'Clear chat history';

  @override
  String get contactDeleteFriendAction => 'Delete friend';

  @override
  String get contactBlacklistNotice =>
      'This contact is in your blocklist; messaging is disabled';

  @override
  String get contactProfileEdit => 'Edit';

  @override
  String get contactNickname => 'Nickname';

  @override
  String get contactAddFriend => 'Add friend';

  @override
  String get contactSendMessage => 'Send message';

  @override
  String contactIdLabel(String id) {
    return 'ID: $id';
  }

  @override
  String get searchHint => 'Search';

  @override
  String get loginFailed => 'Login failed';

  @override
  String homeTrayTooltip(String account, String nickname) {
    return 'Account: $account\nNickname: $nickname';
  }

  @override
  String get homeWindowsTitleFallback => 'Laicai IM';

  @override
  String get homeQuickAccountPanelLabel => 'Quick account switch';
}
