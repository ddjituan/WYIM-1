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
  String get appName => '职业新推荐';

  @override
  String get yunxinName => '职业新推荐';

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
  String get mineWallet => 'Wallet';

  @override
  String get walletMyBalance => 'My balance';

  @override
  String get walletBalanceDetails => 'Balance details';

  @override
  String get walletTopUp => 'Top up';

  @override
  String get walletWithdraw => 'Withdraw';

  @override
  String get walletContactCustomerService => 'Please contact customer service';

  @override
  String get walletDetailsPaused => 'Temporarily unavailable';

  @override
  String get walletServiceProvider => 'This service is provided by Tenpay';

  @override
  String get walletBalanceLogRetry => 'Retry';

  @override
  String walletBalanceLogMonthLabel(int year, int month) {
    return '$month/$year';
  }

  @override
  String get walletBalanceLogTypeRecharge => 'Top up';

  @override
  String get walletBalanceLogTypeRedPacketSend => 'Red packet sent';

  @override
  String get walletBalanceLogTypeRedPacketGrab => 'Red packet';

  @override
  String get walletBalanceLogTypeRedPacketRefund => 'Red packet refund';

  @override
  String get walletBalanceLogTypeTransferSend => 'Transfer sent';

  @override
  String get walletBalanceLogTypeTransferReceive => 'Transfer received';

  @override
  String get walletBalanceLogTypeTransferReject => 'Transfer returned';

  @override
  String get walletBalanceLogTypeTransferRefund => 'Transfer refund';

  @override
  String get walletBalanceLogTypeUnknown => 'Balance record';

  @override
  String get mineAbout => 'About';

  @override
  String get mineSetting => 'Setting';

  @override
  String get mineVersion => 'Version';

  @override
  String get mineProduct => 'Product introduction';

  @override
  String get mineCheckUpdate => 'Check for updates';

  @override
  String get mineCheckUpdateLatest => 'You\'re already on the latest version';

  @override
  String get mineCheckUpdateFailed =>
      'Update check failed, please try again later';

  @override
  String mineCheckUpdateFound(String version) {
    return 'Found new version $version';
  }

  @override
  String get desktopUpdaterTitle => 'Update available';

  @override
  String desktopUpdaterSubtitle(String appName, String version) {
    return '$appName $version is available';
  }

  @override
  String desktopUpdaterDescription(String size) {
    return 'New version is ready to download, estimated $size MB.';
  }

  @override
  String get desktopUpdaterRestart => 'Restart to update';

  @override
  String get desktopUpdaterRestartTitle => 'Are you sure?';

  @override
  String get desktopUpdaterRestartDesc =>
      'A restart is required to complete the update installation. Any unsaved changes will be lost. Restart now?';

  @override
  String get desktopUpdaterRestartLater => 'Not now';

  @override
  String get desktopUpdaterRestartOk => 'Restart';

  @override
  String get desktopUpdaterSkip => 'Skip this version';

  @override
  String get desktopUpdaterDownload => 'Download';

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
  String get userInfoAvatarUpdateSuccess => 'Avatar updated successfully';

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
  String get languageChinese => '简体中文';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageVietnamese => 'Tiếng Việt';

  @override
  String get save => 'Save';

  @override
  String get kickedOff => 'Kicked Off';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get homeConversationStatusOnline => 'Messages (online)';

  @override
  String get homeConversationStatusSynchronizing =>
      'Messages (synchronizing...)';

  @override
  String get homeConversationStatusOffline => 'Messages (offline)';

  @override
  String get homeConversationStatusConnecting => 'Messages (connecting)';

  @override
  String get homeKickedOfflineOtherDevice =>
      'Your account is logged in on another device. Please log in again.';

  @override
  String get homeKickedOfflineExpired =>
      'Login status expired. Please log in again.';

  @override
  String get homeKickedOfflineByServer =>
      'Your account has been forced offline by the system.';

  @override
  String get homeSecurityLoginAttemptPrompt =>
      'Your account is trying to log in on a new device. If login succeeds';

  @override
  String get homeSecurityDialogTitle => 'Abnormal login alert';

  @override
  String get homeSecurityDialogContent =>
      'Someone is logging into your account with a password. If this is not you, your password has leaked. If the other party logs in successfully, this device will be forced to log out. Please change your password immediately to prevent account theft.';

  @override
  String get homeSecurityDialogIgnore => 'Ignore';

  @override
  String get homeSecurityDialogChangePassword => 'Change password';

  @override
  String get homeSecurityLoginDeviceLabel => 'Login device';

  @override
  String get discover => 'Discover';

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
  String get discoverInvalidActivationMessage => 'invitation code expired';

  @override
  String get discoverActivationErrorToast => 'Invalid invitation code';

  @override
  String get discoverBindDialogTitle => 'Bind invitation code';

  @override
  String get discoverBindHint => 'Enter invitation code';

  @override
  String get discoverDialogCancel => 'Cancel';

  @override
  String get discoverDialogConfirm => 'Confirm';

  @override
  String get discoverChangeCode => 'Change invitation code';

  @override
  String get discoverUnbindCode => 'Unbind the invitation code';

  @override
  String get discoverUnableToOpenTitle => 'Unable to open page';

  @override
  String get discoverRetryButton => 'Retry';

  @override
  String get homeSafePasswordTitle => 'Set security password';

  @override
  String get homeSafePasswordDescription =>
      'For your account security, please set a security password';

  @override
  String get homeSafePasswordSet => 'Set';

  @override
  String get forgotActionBackToLogin => 'Back to login';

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
  String get forgotHintAccount => 'Account';

  @override
  String get forgotHintSafePassword => 'Security password (8-20 characters)';

  @override
  String get forgotHintNewPassword =>
      'New password must be 8-20 characters with upper/lowercase letters and numbers';

  @override
  String get forgotHintConfirmPassword => 'Confirm new password';

  @override
  String get forgotButtonReset => 'Reset password';

  @override
  String get forgotSafePasswordRequired =>
      '*The security password can be used for new device login verification and resetting the login password.\n*Please set an 8-digit security password';

  @override
  String get forgotSafePasswordDigitsOnly =>
      '*The security password can be used for new device login verification and resetting the login password.\n*The security password must be 8 digits';

  @override
  String get forgotSafePasswordDigitsRule =>
      '*The security password can be used for new device login verification and resetting the login password.\n*Do not use identical or sequential digits';

  @override
  String get forgotConfirmRequired => '*Please enter the new password again';

  @override
  String get forgotConfirmMismatch =>
      '*The two entered new passwords do not match';

  @override
  String get forgotResetFailedPrefix => 'Reset failed: ';

  @override
  String get loginErrorPrefix => 'Login failed: ';

  @override
  String get loginResetSuccess =>
      'Password reset successful. Please log in with the new password';

  @override
  String get loginResetUnsupported =>
      'Password reset is not supported. Please contact the administrator';

  @override
  String get loginActionNoAccount => 'No account? Register';

  @override
  String get loginHintAccount => 'Account';

  @override
  String get loginHintPassword => 'Password';

  @override
  String get loginAccountRule =>
      '*Account must be 6-20 characters, letters and numbers';

  @override
  String get loginPasswordRule =>
      '*Password must be 8-20 characters and include letters and numbers';

  @override
  String get newPasswordRule =>
      'Invalid new password format (must include numbers, uppercase and lowercase letters)';

  @override
  String get passwordSameAsAccountRule =>
      'Login password cannot be the same as the account';

  @override
  String get newPasswordSameAsAccountRule =>
      'New password cannot be the same as the account';

  @override
  String get accountContainsSafePasswordRule =>
      '*Account cannot contain the security password';

  @override
  String get newSafePasswordRule =>
      'Invalid security password format (must include numbers, uppercase and lowercase letters)';

  @override
  String get safePasswordLengthRule =>
      'Security password must be 8-20 characters';

  @override
  String get safePasswordSameAsAccountRule =>
      'Security password cannot be the same as the account';

  @override
  String get safePasswordSameAsLoginPasswordRule =>
      'Security password cannot be the same as the login password';

  @override
  String get loginRememberPassword => 'Remember password';

  @override
  String get loginForgotPassword => 'Forgot password?';

  @override
  String get loginButtonText => 'Log in';

  @override
  String loginVersionLabel(String version) {
    return 'Version: $version';
  }

  @override
  String get registerActionHasAccount => 'Already have an account? Log in';

  @override
  String get registerHintAccount => 'Account (6-20 characters)';

  @override
  String get registerHintPassword =>
      'Password (8-20 chars, upper/lowercase & numbers)';

  @override
  String get registerHintConfirmPassword => 'Confirm password';

  @override
  String get registerSafeNote =>
      'The security password can be used for new device login verification and resetting the login password.';

  @override
  String get registerHintSafePassword =>
      'Security password (8-20 chars, upper/lowercase & numbers)';

  @override
  String get registerHintSafeConfirm => 'Confirm security password';

  @override
  String get registerNicknameHint => 'Nickname';

  @override
  String get registerConfirmRequired => '*Please enter the password again';

  @override
  String get registerConfirmMismatch =>
      '*The two entered passwords do not match';

  @override
  String get registerSafeConfirmRequired =>
      '*Please enter the security password again';

  @override
  String get registerSafeConfirmMismatch =>
      '*The two entered security passwords do not match';

  @override
  String get registerAgreementPrefix => 'Registering means you agree to';

  @override
  String get registerAgreementLink => 'User Agreement';

  @override
  String get registerAgreementToast =>
      'Please read and agree to the User Agreement first';

  @override
  String get registerButtonText => 'Register';

  @override
  String get registerSuccess => 'Registration successful';

  @override
  String get registerErrorPrefix => 'Registration failed: ';

  @override
  String get verifyDeviceSendSuccessToast => 'Verification code sent';

  @override
  String get verifyDeviceCodeRequiredToast =>
      'Please enter the 6-digit verification code';

  @override
  String get verifyDeviceTitle => 'Original device verification';

  @override
  String verifyDeviceAccountTip(String account) {
    return 'Account $account requires original device verification.';
  }

  @override
  String get verifyDeviceInstruction =>
      'Please enter the 6-digit code sent to the original device.';

  @override
  String verifyDeviceResendWithCountdown(int countdown) {
    return 'Resend ($countdown)';
  }

  @override
  String get verifyDeviceResend => 'Resend';

  @override
  String get verifyWayTitle => 'Choose verification method';

  @override
  String get verifyWayLoginPrompt =>
      'Login on a new device requires verification';

  @override
  String get verifyWaySecurityNote =>
      'To protect your account, choose one of the following verification methods';

  @override
  String get verifyWayDeviceSubtitle =>
      'Send a verification code to the original device and enter it to complete verification.';

  @override
  String get verifyWaySafePasswordSubtitle =>
      'Enter the 8-digit security password to complete verification.';

  @override
  String get authSubmitButton => 'Submit';

  @override
  String get safePasswordVerifyTitle => 'Security password verification';

  @override
  String get safePasswordVerifyInstruction =>
      'Please enter the bound 8-20 character security password to complete verification.';

  @override
  String get safePasswordFieldHint => 'Security password (8-20 characters)';

  @override
  String get safePasswordErrorRequired =>
      '*Please enter the 8-20 character security password';

  @override
  String get safePasswordErrorDigitsOnly =>
      '*The security password must be 8-20 characters';

  @override
  String get safePasswordErrorRule =>
      '*The security password cannot be identical or sequential digits';

  @override
  String get verifyErrorUserNotExist => 'User does not exist';

  @override
  String get verifyErrorPasswordIncorrect => 'Incorrect password';

  @override
  String get verifyErrorUntrustedDevice => 'Untrusted device';

  @override
  String get verifyErrorIllegalMethod => 'Illegal verification method';

  @override
  String get verifyErrorCodeSent => 'Verification code sent successfully';

  @override
  String get verifyErrorCodeIncorrect => 'Verification code incorrect';

  @override
  String get verifyErrorCodeFrequent =>
      'Verification code sent too frequently, please try again later';

  @override
  String get verifyErrorSafePasswordIncorrect => 'Security password incorrect';

  @override
  String get verifyErrorService => 'Service error, please try again later';

  @override
  String get splashInitErrorDescription =>
      'Initialization failed, please check the configuration';

  @override
  String get splashRetryButton => 'Retry';

  @override
  String get splashInitFailedMessage => 'IM initialization failed';

  @override
  String splashInitException(String error) {
    return 'IM initialization exception: $error';
  }

  @override
  String get loginVerificationIncomplete => 'Verification incomplete';

  @override
  String get loginInProgress => 'Logging in...';

  @override
  String get loginForceDialogContent =>
      'This account is logged in on another device. If this is not you, your login password may have leaked. Please change it promptly.';

  @override
  String get loginErrorClientTypeDisabled => 'Client type disabled';

  @override
  String get loginErrorDeviceDisabled => 'Device disabled';

  @override
  String get loginErrorIpDisabled => 'IP disabled';

  @override
  String get loginErrorInternalIpRequired => 'Non-internal IP';

  @override
  String get loginErrorAccountClientForbidden =>
      'This account type is not allowed to log in with this client type';

  @override
  String get loginErrorVersionDeprecated =>
      'This version is no longer supported. Please update.';

  @override
  String get loginErrorNonInternalDevice => 'Non-internal device';

  @override
  String get loginCopyDeviceId => 'Copy Device ID';

  @override
  String get loginCopyDeviceIdLoading => 'Copying device ID...';

  @override
  String get loginDeviceIdCopied => 'Device ID copied';

  @override
  String loginErrorFallback(int code) {
    return 'Login failed ($code)';
  }

  @override
  String get resetPasswordLengthRule => 'New password must be 8-20 characters';

  @override
  String get resetPasswordFormatRule =>
      'Invalid new password format (must include numbers, uppercase and lowercase letters)';

  @override
  String get forgotAccountNotExist => 'Account does not exist';

  @override
  String get commonServiceExceptionShort => 'Service error';

  @override
  String get registerAccountLengthRule => 'Account must be 6-20 characters';

  @override
  String get registerAccountFormatRule =>
      'Invalid account format (must include letters and numbers)';

  @override
  String get registerAccountExists => 'Account already exists';

  @override
  String get registerPasswordLengthRule =>
      'Login password must be 8-20 characters';

  @override
  String get registerPasswordFormatRule =>
      'Invalid login password format (must include numbers, uppercase and lowercase letters)';

  @override
  String get registerSafePasswordLengthRule =>
      'Security password must be 8-20 characters';

  @override
  String get registerSafePasswordFormatRule =>
      'Invalid security password format (must include numbers, uppercase and lowercase letters)';

  @override
  String get registerSafePasswordDigitsRule =>
      'Security password must be 8-20 characters';

  @override
  String get registerSafePasswordDuplicateRule =>
      'Security password cannot be identical characters';

  @override
  String get registerSafePasswordSequenceRule =>
      'Security password cannot be sequential characters';

  @override
  String get registerNicknameLengthRule => 'Nickname must be 1-64 characters';

  @override
  String get registerInviteCodeFormatRule => 'Invalid invitation code';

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
  String get changePasswordSafeHint =>
      'Enter security password (8-20 characters)';

  @override
  String get changePasswordNewHint =>
      'New password (8-20 chars, upper/lowercase & numbers)';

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
  String get changeSafePasswordOldHint =>
      'Current security password (8-20 characters)';

  @override
  String get changeSafePasswordOldRequired =>
      '*Please enter the current security password';

  @override
  String get changeSafePasswordNewHint =>
      'New security password (8-20 chars, upper/lowercase & numbers)';

  @override
  String get changeSafePasswordConfirmHint =>
      'Confirm new security password (8-20 chars, upper/lowercase & numbers)';

  @override
  String get changeSafePasswordSuccess =>
      'Security password updated successfully';

  @override
  String get changeSafePasswordOldIncorrect => 'Incorrect old password';

  @override
  String get changeSafePasswordLengthRule =>
      'New password must be 8-20 characters';

  @override
  String get changeSafePasswordDuplicateRule =>
      'New password cannot be identical characters';

  @override
  String get changeSafePasswordSequenceRule =>
      'New password cannot be sequential characters';

  @override
  String get changeSafePasswordFormatRule =>
      'Invalid new password format (must include numbers, uppercase and lowercase letters)';

  @override
  String get changeSafePasswordSameAsLoginPasswordRule =>
      'New password cannot be the same as the login password';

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
  String teamSettingTeamId(String teamId) {
    return 'Group ID: $teamId';
  }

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
  String get teamSettingSearchCloudHistory => 'Search cloud chat history';

  @override
  String get teamSettingMyNickname => 'My group nickname';

  @override
  String get teamSettingAddMember => 'Add members';

  @override
  String get teamSettingRemoveMember => 'Remove members';

  @override
  String get teamSettingNoOwnerOrManager => 'No owner or managers yet';

  @override
  String get teamSettingsNormalMembersTitle => 'Team member';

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
  String get otherSettingsAutoTranslate => 'Auto translate messages';

  @override
  String get otherSettingsUploadLogs => 'Upload logs';

  @override
  String get switchAccountRemoveTitle => 'Remove account';

  @override
  String get switchAccountRemoveConfirm => 'Remove this account?';

  @override
  String get conversationPin => 'Pin chat';

  @override
  String get conversationUnpin => 'Unpin chat';

  @override
  String get conversationEditRemark => 'Edit remark';

  @override
  String get conversationRemarkInputHint => 'Enter remark';

  @override
  String get conversationMute => 'Mute notifications';

  @override
  String get conversationUnmute => 'Unmute notifications';

  @override
  String get conversationMuteEnabled => 'Do not disturb enabled';

  @override
  String get conversationMuteDisabled => 'Do not disturb disabled';

  @override
  String get conversationMuteFailed => 'Setup failed, please try again later';

  @override
  String get networkUnavailableToast => 'Network unavailable';

  @override
  String get remarkCleared => 'Remark cleared';

  @override
  String get remarkUpdated => 'Remark updated';

  @override
  String remarkUpdateFailedWithCode(Object code) {
    return 'Update failed ($code)';
  }

  @override
  String get conversationDeleteConfirm => 'Delete messages?';

  @override
  String get conversationPlaceholderSelect =>
      'Select a conversation to start chatting';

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
  String get verifyAgreeMessageText => 'Nice to meet you，let\'s chat';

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
  String homeTrayTooltip(
      String service, String account, String remark, String nickname) {
    return 'Server:  $service\nAccount:  $account\nRemark:  $remark\nNickname:  $nickname';
  }

  @override
  String get trayMenuShow => 'Show App';

  @override
  String get trayMenuExit => 'Exit';

  @override
  String get errorUnknown => 'Unknown error';

  @override
  String get homeWindowsTitleFallback => '职业新推荐';

  @override
  String get homeQuickAccountPanelLabel => 'Switch account';

  @override
  String get quickAccountEmptyTitle => 'No accounts added yet';

  @override
  String get quickAccountEmptySubtitle =>
      'Accounts will be saved after login, or click the + in the top right to add quickly.';

  @override
  String get quickAccountRefresh => 'Refresh';

  @override
  String get quickAccountAddGroup => 'Add group';

  @override
  String get quickAccountAddAccount => 'Add account';

  @override
  String get quickAccountUnnamedGroup => 'Unnamed group';

  @override
  String get quickAccountUnnamed => 'Unnamed';

  @override
  String get quickAccountEditGroup => 'Edit group';

  @override
  String get quickAccountCurrentTag => 'Current';

  @override
  String get quickAccountRefreshFailed =>
      'Refresh failed, please try again later';

  @override
  String get quickAccountSwitchFailed => 'Switch failed, please retry';

  @override
  String get quickAccountRemarkTitle => 'Set remark';

  @override
  String get quickAccountRemarkHint => 'Enter account remark';

  @override
  String quickAccountRemoveAccountConfirm(String name) {
    return 'Remove $name from the list?';
  }

  @override
  String get quickAccountNewGroupTitle => 'New group';

  @override
  String get quickAccountRenameGroupTitle => 'Rename group';

  @override
  String get quickAccountGroupNameHint => 'Enter group name';

  @override
  String get quickAccountDeleteGroupTitle => 'Delete group';

  @override
  String get quickAccountDeleteGroupConfirm =>
      'Are you sure you want to delete this group?';

  @override
  String get quickAccountMenuRenameGroup => 'Rename group';

  @override
  String get quickAccountMenuDeleteGroup => 'Delete group';

  @override
  String get quickAccountMenuRemoveFromGroup => 'Remove from group';

  @override
  String quickAccountMenuMoveTo(String name) {
    return 'Move to $name';
  }

  @override
  String get languageFollowSystem => 'Follow System';

  @override
  String get serviceButtonLabel => 'Please select a server.';

  @override
  String get serviceListTitle => 'Server Settings';

  @override
  String get serviceListEmpty => 'No services yet';

  @override
  String get serviceUnnamed => 'Unnamed server';

  @override
  String serviceIdLabel(String id) {
    return 'ID: $id';
  }

  @override
  String get serviceCurrentTag => 'Default';

  @override
  String serviceRemarkValue(String value) {
    return 'Remark: $value';
  }

  @override
  String get serviceEditTitle => 'Edit server';

  @override
  String get serviceRemarkLabel => 'Remark';

  @override
  String get serviceRemarkHint => 'Enter remark';

  @override
  String get serviceServiceIdLabel => 'Server ID';

  @override
  String get serviceServiceIdHint => 'Enter server ID';

  @override
  String get serviceSetDefault => 'Set as default';

  @override
  String get serviceSave => 'Save';

  @override
  String get serviceDelete => 'Delete';

  @override
  String get serviceDeleteConfirm => 'Delete this server?';

  @override
  String get serviceToastRemarkRequired => 'Please enter remark';

  @override
  String get serviceToastIdRequired => 'Please enter server ID';

  @override
  String get serviceRestartTitle => 'Restart required';

  @override
  String get serviceRestartContent =>
      'Service changed. Restart the app to apply the new service now?';

  @override
  String get serviceRestartLater => 'Not now';

  @override
  String get serviceRestartNow => 'Restart now';

  @override
  String get desktopSettingsCleanAccountsData =>
      'Delete all accounts (but retain the data)';

  @override
  String get desktopSettingsCleanMediaMessage =>
      'Clear all multimedia messages.';

  @override
  String get desktopSettingsCleanAllData => 'Clear all information.';

  @override
  String get desktopSettingsCleanAccountsDataConfirm =>
      'Clear cached accounts?';

  @override
  String get desktopSettingsCleanAccountsDataSuccess => 'Account cache cleared';

  @override
  String get desktopSettingsCleanAccountsDataFailed =>
      'Failed to clear account cache';

  @override
  String get desktopSettingsCleanMediaMessageConfirm =>
      'Are you sure you want to delete the media messages?';

  @override
  String get desktopSettingsCleanMediaMessageSuccess =>
      'Media messages cleared';

  @override
  String get desktopSettingsCleanMediaMessageFailed =>
      'Failed to clear media messages';

  @override
  String get desktopSettingsCleanAllDataConfirm =>
      'Are you sure you want to clear all data?';

  @override
  String get desktopSettingsCleanAllDataSuccess => 'All data cleared';

  @override
  String get desktopSettingsCleanAllDataFailed => 'Failed to clear all data';

  @override
  String get cancel => 'cancel';

  @override
  String get ok => 'confirm';

  @override
  String get notificationMessageTypeSticker => '[Sticker emoji]';

  @override
  String get notificationMessageTypeUserCard => '[business card]';

  @override
  String get desktopSettingOpenLogDirectory => 'Open the log directory.';

  @override
  String get pleaseAddSeverDialogContent => 'Please add a server.';

  @override
  String get serverLocale => 'Notification Language';

  @override
  String get logUploadSuccess =>
      'Upload successful, log link generated. Return to the chat window, paste and send to the client.';

  @override
  String get servicePushLanguage => 'Language';

  @override
  String get teamMuteAdmin => '- The following messages are still notified';

  @override
  String get teamMuteAdminSubTitle =>
      '@Me, @Everyone, Group Owner & Admin messages';

  @override
  String get teamMessageHistory => 'Chat history';

  @override
  String get discoverRetryWithProxy => 'Retry using the VIP line.';

  @override
  String get registerInviteCode => 'Invitation code';

  @override
  String get registerInviteCodeRule =>
      '*Invitation codes are 6-20 characters long and consist of a combination of letters and numbers.';
}
