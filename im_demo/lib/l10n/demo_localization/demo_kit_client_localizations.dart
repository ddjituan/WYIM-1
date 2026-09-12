// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'demo_kit_client_localizations_en.dart';
import 'demo_kit_client_localizations_vi.dart';
import 'demo_kit_client_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of DemoKitClientLocalizations
/// returned by `DemoKitClientLocalizations.of(context)`.
///
/// Applications need to include `DemoKitClientLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'demo_localization/demo_kit_client_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: DemoKitClientLocalizations.localizationsDelegates,
///   supportedLocales: DemoKitClientLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the DemoKitClientLocalizations.supportedLocales
/// property.
abstract class DemoKitClientLocalizations {
  DemoKitClientLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static DemoKitClientLocalizations? of(BuildContext context) {
    return Localizations.of<DemoKitClientLocalizations>(
        context, DemoKitClientLocalizations);
  }

  static const LocalizationsDelegate<DemoKitClientLocalizations> delegate =
      _DemoKitClientLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
    Locale('zh')
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'VNMarts'**
  String get appName;

  /// No description provided for @yunxinName.
  ///
  /// In en, this message translates to:
  /// **'VNMarts'**
  String get yunxinName;

  /// No description provided for @yunxinDesc.
  ///
  /// In en, this message translates to:
  /// **'Stable instant messaging service'**
  String get yunxinDesc;

  /// No description provided for @welcomeButton.
  ///
  /// In en, this message translates to:
  /// **'register/login'**
  String get welcomeButton;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'message'**
  String get message;

  /// No description provided for @contact.
  ///
  /// In en, this message translates to:
  /// **'contact'**
  String get contact;

  /// No description provided for @mine.
  ///
  /// In en, this message translates to:
  /// **'mine'**
  String get mine;

  /// No description provided for @conversation.
  ///
  /// In en, this message translates to:
  /// **'conversation'**
  String get conversation;

  /// No description provided for @dataIsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get dataIsLoading;

  /// No description provided for @tabMineAccount.
  ///
  /// In en, this message translates to:
  /// **'Account:{account}'**
  String tabMineAccount(String account);

  /// No description provided for @mineCollect.
  ///
  /// In en, this message translates to:
  /// **'Collect'**
  String get mineCollect;

  /// No description provided for @mineWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get mineWallet;

  /// No description provided for @walletMyBalance.
  ///
  /// In en, this message translates to:
  /// **'My balance'**
  String get walletMyBalance;

  /// No description provided for @walletBalanceDetails.
  ///
  /// In en, this message translates to:
  /// **'Balance details'**
  String get walletBalanceDetails;

  /// No description provided for @walletTopUp.
  ///
  /// In en, this message translates to:
  /// **'Top up'**
  String get walletTopUp;

  /// No description provided for @walletWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get walletWithdraw;

  /// No description provided for @walletContactCustomerService.
  ///
  /// In en, this message translates to:
  /// **'Please contact customer service'**
  String get walletContactCustomerService;

  /// No description provided for @walletDetailsPaused.
  ///
  /// In en, this message translates to:
  /// **'Temporarily unavailable'**
  String get walletDetailsPaused;

  /// No description provided for @walletServiceProvider.
  ///
  /// In en, this message translates to:
  /// **'This service is provided by Tenpay'**
  String get walletServiceProvider;

  /// No description provided for @walletBalanceLogRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get walletBalanceLogRetry;

  /// No description provided for @walletBalanceLogMonthLabel.
  ///
  /// In en, this message translates to:
  /// **'{month}/{year}'**
  String walletBalanceLogMonthLabel(int year, int month);

  /// No description provided for @walletBalanceLogTypeRecharge.
  ///
  /// In en, this message translates to:
  /// **'Top up'**
  String get walletBalanceLogTypeRecharge;

  /// No description provided for @walletBalanceLogTypeRedPacketSend.
  ///
  /// In en, this message translates to:
  /// **'Red packet sent'**
  String get walletBalanceLogTypeRedPacketSend;

  /// No description provided for @walletBalanceLogTypeRedPacketGrab.
  ///
  /// In en, this message translates to:
  /// **'Red packet'**
  String get walletBalanceLogTypeRedPacketGrab;

  /// No description provided for @walletBalanceLogTypeRedPacketRefund.
  ///
  /// In en, this message translates to:
  /// **'Red packet refund'**
  String get walletBalanceLogTypeRedPacketRefund;

  /// No description provided for @walletBalanceLogTypeTransferSend.
  ///
  /// In en, this message translates to:
  /// **'Transfer sent'**
  String get walletBalanceLogTypeTransferSend;

  /// No description provided for @walletBalanceLogTypeTransferReceive.
  ///
  /// In en, this message translates to:
  /// **'Transfer received'**
  String get walletBalanceLogTypeTransferReceive;

  /// No description provided for @walletBalanceLogTypeTransferReject.
  ///
  /// In en, this message translates to:
  /// **'Transfer returned'**
  String get walletBalanceLogTypeTransferReject;

  /// No description provided for @walletBalanceLogTypeTransferRefund.
  ///
  /// In en, this message translates to:
  /// **'Transfer refund'**
  String get walletBalanceLogTypeTransferRefund;

  /// No description provided for @walletBalanceLogTypeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Balance record'**
  String get walletBalanceLogTypeUnknown;

  /// No description provided for @mineAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get mineAbout;

  /// No description provided for @mineSetting.
  ///
  /// In en, this message translates to:
  /// **'Setting'**
  String get mineSetting;

  /// No description provided for @mineVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get mineVersion;

  /// No description provided for @mineProduct.
  ///
  /// In en, this message translates to:
  /// **'Product introduction'**
  String get mineProduct;

  /// No description provided for @mineCheckUpdate.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get mineCheckUpdate;

  /// No description provided for @mineCheckUpdateLatest.
  ///
  /// In en, this message translates to:
  /// **'You\'re already on the latest version'**
  String get mineCheckUpdateLatest;

  /// No description provided for @mineCheckUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update check failed, please try again later'**
  String get mineCheckUpdateFailed;

  /// No description provided for @mineCheckUpdateFound.
  ///
  /// In en, this message translates to:
  /// **'Found new version {version}'**
  String mineCheckUpdateFound(String version);

  /// No description provided for @desktopUpdaterTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get desktopUpdaterTitle;

  /// No description provided for @desktopUpdaterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{appName} {version} is available'**
  String desktopUpdaterSubtitle(String appName, String version);

  /// No description provided for @desktopUpdaterDescription.
  ///
  /// In en, this message translates to:
  /// **'New version is ready to download, estimated {size} MB.'**
  String desktopUpdaterDescription(String size);

  /// No description provided for @desktopUpdaterRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart to update'**
  String get desktopUpdaterRestart;

  /// No description provided for @desktopUpdaterRestartTitle.
  ///
  /// In en, this message translates to:
  /// **'Are you sure?'**
  String get desktopUpdaterRestartTitle;

  /// No description provided for @desktopUpdaterRestartDesc.
  ///
  /// In en, this message translates to:
  /// **'A restart is required to complete the update installation. Any unsaved changes will be lost. Restart now?'**
  String get desktopUpdaterRestartDesc;

  /// No description provided for @desktopUpdaterRestartLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get desktopUpdaterRestartLater;

  /// No description provided for @desktopUpdaterRestartOk.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get desktopUpdaterRestartOk;

  /// No description provided for @desktopUpdaterSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip this version'**
  String get desktopUpdaterSkip;

  /// No description provided for @desktopUpdaterDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get desktopUpdaterDownload;

  /// No description provided for @userInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'User info'**
  String get userInfoTitle;

  /// No description provided for @userInfoAvatar.
  ///
  /// In en, this message translates to:
  /// **'Avatar'**
  String get userInfoAvatar;

  /// No description provided for @userInfoAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get userInfoAccount;

  /// No description provided for @userInfoNickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get userInfoNickname;

  /// No description provided for @userInfoSexual.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get userInfoSexual;

  /// No description provided for @userInfoBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get userInfoBirthday;

  /// No description provided for @userInfoPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get userInfoPhone;

  /// No description provided for @userInfoEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get userInfoEmail;

  /// No description provided for @userInfoSign.
  ///
  /// In en, this message translates to:
  /// **'Signature'**
  String get userInfoSign;

  /// No description provided for @userInfoAvatarUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Avatar upload failed'**
  String get userInfoAvatarUploadFailed;

  /// No description provided for @userInfoAvatarUpdateSuccess.
  ///
  /// In en, this message translates to:
  /// **'Avatar updated successfully'**
  String get userInfoAvatarUpdateSuccess;

  /// No description provided for @userInfoSelectPhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose Photo'**
  String get userInfoSelectPhoto;

  /// No description provided for @userInfoSelectVideo.
  ///
  /// In en, this message translates to:
  /// **'Choose Video'**
  String get userInfoSelectVideo;

  /// No description provided for @actionCopySuccess.
  ///
  /// In en, this message translates to:
  /// **'Copy success!'**
  String get actionCopySuccess;

  /// No description provided for @sexualMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get sexualMale;

  /// No description provided for @sexualFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get sexualFemale;

  /// No description provided for @sexualUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get sexualUnknown;

  /// No description provided for @userInfoComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get userInfoComplete;

  /// No description provided for @requestFail.
  ///
  /// In en, this message translates to:
  /// **'Request fail'**
  String get requestFail;

  /// No description provided for @mineLogout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get mineLogout;

  /// No description provided for @logoutDialogContent.
  ///
  /// In en, this message translates to:
  /// **'Are you sure to log out of the current login account?'**
  String get logoutDialogContent;

  /// No description provided for @logoutDialogAgree.
  ///
  /// In en, this message translates to:
  /// **'YES'**
  String get logoutDialogAgree;

  /// No description provided for @logoutDialogDisagree.
  ///
  /// In en, this message translates to:
  /// **'NO'**
  String get logoutDialogDisagree;

  /// No description provided for @settingNotify.
  ///
  /// In en, this message translates to:
  /// **'Notify'**
  String get settingNotify;

  /// No description provided for @settingClearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get settingClearCache;

  /// No description provided for @settingPlayMode.
  ///
  /// In en, this message translates to:
  /// **'Handset mode'**
  String get settingPlayMode;

  /// No description provided for @settingFilterNotify.
  ///
  /// In en, this message translates to:
  /// **'Filter notify'**
  String get settingFilterNotify;

  /// No description provided for @settingFriendDeleteMode.
  ///
  /// In en, this message translates to:
  /// **'Delete notes when deleting friends'**
  String get settingFriendDeleteMode;

  /// No description provided for @settingMessageReadMode.
  ///
  /// In en, this message translates to:
  /// **'Message read and unread function'**
  String get settingMessageReadMode;

  /// No description provided for @settingNotifyInfo.
  ///
  /// In en, this message translates to:
  /// **'New message notification'**
  String get settingNotifyInfo;

  /// No description provided for @settingNotifyMode.
  ///
  /// In en, this message translates to:
  /// **'Message reminder mode'**
  String get settingNotifyMode;

  /// No description provided for @settingNotifyModeRing.
  ///
  /// In en, this message translates to:
  /// **'Ring Mode'**
  String get settingNotifyModeRing;

  /// No description provided for @settingNotifyModeShake.
  ///
  /// In en, this message translates to:
  /// **'Vibration Mode'**
  String get settingNotifyModeShake;

  /// No description provided for @settingNotifyPush.
  ///
  /// In en, this message translates to:
  /// **'Push settings'**
  String get settingNotifyPush;

  /// No description provided for @settingNotifyPushSync.
  ///
  /// In en, this message translates to:
  /// **'Receive pushes synchronously on PC/Web'**
  String get settingNotifyPushSync;

  /// No description provided for @settingNotifyPushDetail.
  ///
  /// In en, this message translates to:
  /// **'Notification bar does not show message details'**
  String get settingNotifyPushDetail;

  /// No description provided for @clearMessage.
  ///
  /// In en, this message translates to:
  /// **'Clear all chat history'**
  String get clearMessage;

  /// No description provided for @clearSdkCache.
  ///
  /// In en, this message translates to:
  /// **'Clear SDK file cache'**
  String get clearSdkCache;

  /// No description provided for @clearMessageTips.
  ///
  /// In en, this message translates to:
  /// **'Chat history has been cleaned up'**
  String get clearMessageTips;

  /// No description provided for @cacheSizeText.
  ///
  /// In en, this message translates to:
  /// **'{size} M'**
  String cacheSizeText(String size);

  /// No description provided for @notUsable.
  ///
  /// In en, this message translates to:
  /// **'Feature not yet available'**
  String get notUsable;

  /// No description provided for @settingFail.
  ///
  /// In en, this message translates to:
  /// **'Setting failed'**
  String get settingFail;

  /// No description provided for @settingSuccess.
  ///
  /// In en, this message translates to:
  /// **'Set successfully'**
  String get settingSuccess;

  /// No description provided for @customMessage.
  ///
  /// In en, this message translates to:
  /// **'[Custom Message]'**
  String get customMessage;

  /// No description provided for @localConversation.
  ///
  /// In en, this message translates to:
  /// **'Local Conversation'**
  String get localConversation;

  /// No description provided for @settingAndResetTips.
  ///
  /// In en, this message translates to:
  /// **'The setting succeeds and takes effect after the restart'**
  String get settingAndResetTips;

  /// No description provided for @swindleTips.
  ///
  /// In en, this message translates to:
  /// **'For test only. Beware of money transfer, lottery winnings & strange call scams.'**
  String get swindleTips;

  /// No description provided for @aiStreamMode.
  ///
  /// In en, this message translates to:
  /// **'AI Stream Mode'**
  String get aiStreamMode;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageChinese.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get languageChinese;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageVietnamese.
  ///
  /// In en, this message translates to:
  /// **'Tiếng Việt'**
  String get languageVietnamese;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @kickedOff.
  ///
  /// In en, this message translates to:
  /// **'Kicked Off'**
  String get kickedOff;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @homeConversationStatusOnline.
  ///
  /// In en, this message translates to:
  /// **'Messages (online)'**
  String get homeConversationStatusOnline;

  /// No description provided for @homeConversationStatusSynchronizing.
  ///
  /// In en, this message translates to:
  /// **'Messages (synchronizing...)'**
  String get homeConversationStatusSynchronizing;

  /// No description provided for @homeConversationStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'Messages (offline)'**
  String get homeConversationStatusOffline;

  /// No description provided for @homeConversationStatusConnecting.
  ///
  /// In en, this message translates to:
  /// **'Messages (connecting)'**
  String get homeConversationStatusConnecting;

  /// No description provided for @homeKickedOfflineOtherDevice.
  ///
  /// In en, this message translates to:
  /// **'Your account is logged in on another device. Please log in again.'**
  String get homeKickedOfflineOtherDevice;

  /// No description provided for @homeKickedOfflineExpired.
  ///
  /// In en, this message translates to:
  /// **'Login status expired. Please log in again.'**
  String get homeKickedOfflineExpired;

  /// No description provided for @homeKickedOfflineByServer.
  ///
  /// In en, this message translates to:
  /// **'Your account has been forced offline by the system.'**
  String get homeKickedOfflineByServer;

  /// No description provided for @homeSecurityLoginAttemptPrompt.
  ///
  /// In en, this message translates to:
  /// **'Your account is trying to log in on a new device. If login succeeds'**
  String get homeSecurityLoginAttemptPrompt;

  /// No description provided for @homeSecurityDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Abnormal login alert'**
  String get homeSecurityDialogTitle;

  /// No description provided for @homeSecurityDialogContent.
  ///
  /// In en, this message translates to:
  /// **'Someone is logging into your account with a password. If this is not you, your password has leaked. If the other party logs in successfully, this device will be forced to log out. Please change your password immediately to prevent account theft.'**
  String get homeSecurityDialogContent;

  /// No description provided for @homeSecurityDialogIgnore.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get homeSecurityDialogIgnore;

  /// No description provided for @homeSecurityDialogChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get homeSecurityDialogChangePassword;

  /// No description provided for @homeSecurityLoginDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'Login device'**
  String get homeSecurityLoginDeviceLabel;

  /// No description provided for @discover.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discover;

  /// No description provided for @dataStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Data & Storage'**
  String get dataStorageTitle;

  /// No description provided for @dataStorageWifiSection.
  ///
  /// In en, this message translates to:
  /// **'When using Wi-Fi'**
  String get dataStorageWifiSection;

  /// No description provided for @dataStoragePowerSavingSection.
  ///
  /// In en, this message translates to:
  /// **'Power saving options'**
  String get dataStoragePowerSavingSection;

  /// No description provided for @dataStorageAutoDownloadMedia.
  ///
  /// In en, this message translates to:
  /// **'Auto download media'**
  String get dataStorageAutoDownloadMedia;

  /// No description provided for @dataStoragePreloadMedia.
  ///
  /// In en, this message translates to:
  /// **'Preload media'**
  String get dataStoragePreloadMedia;

  /// No description provided for @dataStorageAutoPlayGif.
  ///
  /// In en, this message translates to:
  /// **'Auto-play GIFs'**
  String get dataStorageAutoPlayGif;

  /// No description provided for @dataStorageAutoPlayVideo.
  ///
  /// In en, this message translates to:
  /// **'Auto-play videos'**
  String get dataStorageAutoPlayVideo;

  /// No description provided for @dataStorageClearCacheTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get dataStorageClearCacheTitle;

  /// No description provided for @dataStorageClearCacheConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cleared cache files cannot be recovered. Clear cache now?'**
  String get dataStorageClearCacheConfirm;

  /// No description provided for @dataStorageClearPersonalHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear personal chat history'**
  String get dataStorageClearPersonalHistory;

  /// No description provided for @dataStorageClearGroupHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear group chat history'**
  String get dataStorageClearGroupHistory;

  /// No description provided for @dataStorageClearAllHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear all chat history'**
  String get dataStorageClearAllHistory;

  /// No description provided for @dataStorageConfirmClearPersonal.
  ///
  /// In en, this message translates to:
  /// **'Cleared chat history cannot be recovered. Clear all personal chats?'**
  String get dataStorageConfirmClearPersonal;

  /// No description provided for @dataStorageConfirmClearGroup.
  ///
  /// In en, this message translates to:
  /// **'Cleared chat history cannot be recovered. Clear all group chats?'**
  String get dataStorageConfirmClearGroup;

  /// No description provided for @dataStorageConfirmClearAll.
  ///
  /// In en, this message translates to:
  /// **'Cleared chat history cannot be recovered. Clear all chats?'**
  String get dataStorageConfirmClearAll;

  /// No description provided for @dataStoragePersonalSuccess.
  ///
  /// In en, this message translates to:
  /// **'Personal chat history cleared'**
  String get dataStoragePersonalSuccess;

  /// No description provided for @dataStorageGroupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Group chat history cleared'**
  String get dataStorageGroupSuccess;

  /// No description provided for @dataStorageAllSuccess.
  ///
  /// In en, this message translates to:
  /// **'All chat history cleared'**
  String get dataStorageAllSuccess;

  /// No description provided for @dataStorageCacheClearedToast.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared'**
  String get dataStorageCacheClearedToast;

  /// No description provided for @dataStorageCacheFailedToast.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear cache'**
  String get dataStorageCacheFailedToast;

  /// No description provided for @dataStorageNoConversationToast.
  ///
  /// In en, this message translates to:
  /// **'No conversations to clean'**
  String get dataStorageNoConversationToast;

  /// No description provided for @dataStoragePartialFailureToast.
  ///
  /// In en, this message translates to:
  /// **'Some chats failed to clear. Try again later.'**
  String get dataStoragePartialFailureToast;

  /// No description provided for @discoverInvalidActivationMessage.
  ///
  /// In en, this message translates to:
  /// **'invitation code expired'**
  String get discoverInvalidActivationMessage;

  /// No description provided for @discoverActivationErrorToast.
  ///
  /// In en, this message translates to:
  /// **'Invalid invitation code'**
  String get discoverActivationErrorToast;

  /// No description provided for @discoverBindDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Bind invitation code'**
  String get discoverBindDialogTitle;

  /// No description provided for @discoverBindHint.
  ///
  /// In en, this message translates to:
  /// **'Enter invitation code'**
  String get discoverBindHint;

  /// No description provided for @discoverDialogCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get discoverDialogCancel;

  /// No description provided for @discoverDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get discoverDialogConfirm;

  /// No description provided for @discoverChangeCode.
  ///
  /// In en, this message translates to:
  /// **'Change invitation code'**
  String get discoverChangeCode;

  /// No description provided for @discoverUnbindCode.
  ///
  /// In en, this message translates to:
  /// **'Unbind the invitation code'**
  String get discoverUnbindCode;

  /// No description provided for @discoverUnableToOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to open page'**
  String get discoverUnableToOpenTitle;

  /// No description provided for @discoverRetryButton.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get discoverRetryButton;

  /// No description provided for @homeSafePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Set security password'**
  String get homeSafePasswordTitle;

  /// No description provided for @homeSafePasswordDescription.
  ///
  /// In en, this message translates to:
  /// **'For your account security, please set a security password'**
  String get homeSafePasswordDescription;

  /// No description provided for @homeSafePasswordSet.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get homeSafePasswordSet;

  /// No description provided for @forgotActionBackToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to login'**
  String get forgotActionBackToLogin;

  /// No description provided for @notificationSoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications & Sounds'**
  String get notificationSoundTitle;

  /// No description provided for @notificationSectionAppClosed.
  ///
  /// In en, this message translates to:
  /// **'When app is closed'**
  String get notificationSectionAppClosed;

  /// No description provided for @notificationSectionAppOpen.
  ///
  /// In en, this message translates to:
  /// **'When app is open'**
  String get notificationSectionAppOpen;

  /// No description provided for @notificationBackgroundC2C.
  ///
  /// In en, this message translates to:
  /// **'Private chat notifications'**
  String get notificationBackgroundC2C;

  /// No description provided for @notificationBackgroundGroup.
  ///
  /// In en, this message translates to:
  /// **'Group chat notifications'**
  String get notificationBackgroundGroup;

  /// No description provided for @notificationBackgroundGeneral.
  ///
  /// In en, this message translates to:
  /// **'Message notifications'**
  String get notificationBackgroundGeneral;

  /// No description provided for @notificationBackgroundSound.
  ///
  /// In en, this message translates to:
  /// **'Sound alerts'**
  String get notificationBackgroundSound;

  /// No description provided for @notificationForegroundC2C.
  ///
  /// In en, this message translates to:
  /// **'Private chats'**
  String get notificationForegroundC2C;

  /// No description provided for @notificationForegroundGroup.
  ///
  /// In en, this message translates to:
  /// **'Group chats'**
  String get notificationForegroundGroup;

  /// No description provided for @notificationForegroundGeneral.
  ///
  /// In en, this message translates to:
  /// **'Message notifications'**
  String get notificationForegroundGeneral;

  /// No description provided for @notificationForegroundSound.
  ///
  /// In en, this message translates to:
  /// **'Sound alerts'**
  String get notificationForegroundSound;

  /// No description provided for @notificationForegroundVibrate.
  ///
  /// In en, this message translates to:
  /// **'Vibration alerts'**
  String get notificationForegroundVibrate;

  /// No description provided for @forgotHintAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get forgotHintAccount;

  /// No description provided for @forgotHintSafePassword.
  ///
  /// In en, this message translates to:
  /// **'Security password (8 digits)'**
  String get forgotHintSafePassword;

  /// No description provided for @forgotHintNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password must be 8-20 characters with upper/lowercase letters and numbers'**
  String get forgotHintNewPassword;

  /// No description provided for @forgotHintConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get forgotHintConfirmPassword;

  /// No description provided for @forgotButtonReset.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get forgotButtonReset;

  /// No description provided for @forgotSafePasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'*The security password can be used for new device login verification and resetting the login password.\n*Please set an 8-digit security password'**
  String get forgotSafePasswordRequired;

  /// No description provided for @forgotSafePasswordDigitsOnly.
  ///
  /// In en, this message translates to:
  /// **'*The security password can be used for new device login verification and resetting the login password.\n*The security password must be 8 digits'**
  String get forgotSafePasswordDigitsOnly;

  /// No description provided for @forgotSafePasswordDigitsRule.
  ///
  /// In en, this message translates to:
  /// **'*The security password can be used for new device login verification and resetting the login password.\n*Do not use identical or sequential digits'**
  String get forgotSafePasswordDigitsRule;

  /// No description provided for @forgotConfirmRequired.
  ///
  /// In en, this message translates to:
  /// **'*Please enter the new password again'**
  String get forgotConfirmRequired;

  /// No description provided for @forgotConfirmMismatch.
  ///
  /// In en, this message translates to:
  /// **'*The two entered new passwords do not match'**
  String get forgotConfirmMismatch;

  /// No description provided for @forgotResetFailedPrefix.
  ///
  /// In en, this message translates to:
  /// **'Reset failed: '**
  String get forgotResetFailedPrefix;

  /// No description provided for @loginErrorPrefix.
  ///
  /// In en, this message translates to:
  /// **'Login failed: '**
  String get loginErrorPrefix;

  /// No description provided for @loginResetSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password reset successful. Please log in with the new password'**
  String get loginResetSuccess;

  /// No description provided for @loginResetUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Password reset is not supported. Please contact the administrator'**
  String get loginResetUnsupported;

  /// No description provided for @loginActionNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account? Register'**
  String get loginActionNoAccount;

  /// No description provided for @loginHintAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get loginHintAccount;

  /// No description provided for @loginHintPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get loginHintPassword;

  /// No description provided for @loginAccountRule.
  ///
  /// In en, this message translates to:
  /// **'*Account must be 6-20 characters, letters and numbers'**
  String get loginAccountRule;

  /// No description provided for @loginPasswordRule.
  ///
  /// In en, this message translates to:
  /// **'*Password must be 8-20 characters and include letters and numbers'**
  String get loginPasswordRule;

  /// No description provided for @newPasswordRule.
  ///
  /// In en, this message translates to:
  /// **'Invalid new password format (must include numbers, uppercase and lowercase letters)'**
  String get newPasswordRule;

  /// No description provided for @passwordSameAsAccountRule.
  ///
  /// In en, this message translates to:
  /// **'Login password cannot match part of the account'**
  String get passwordSameAsAccountRule;

  /// No description provided for @newPasswordSameAsAccountRule.
  ///
  /// In en, this message translates to:
  /// **'New password cannot match part of the account'**
  String get newPasswordSameAsAccountRule;

  /// No description provided for @accountContainsSafePasswordRule.
  ///
  /// In en, this message translates to:
  /// **'*Account cannot contain the security password'**
  String get accountContainsSafePasswordRule;

  /// No description provided for @accountContainsLoginPasswordRule.
  ///
  /// In en, this message translates to:
  /// **'*Account cannot contain the login password'**
  String get accountContainsLoginPasswordRule;

  /// No description provided for @newSafePasswordRule.
  ///
  /// In en, this message translates to:
  /// **'Invalid security password format (must include numbers, uppercase and lowercase letters)'**
  String get newSafePasswordRule;

  /// No description provided for @safePasswordLengthRule.
  ///
  /// In en, this message translates to:
  /// **'Security password must be 8 digits'**
  String get safePasswordLengthRule;

  /// No description provided for @safePasswordSameAsAccountRule.
  ///
  /// In en, this message translates to:
  /// **'Security password cannot match part of the account'**
  String get safePasswordSameAsAccountRule;

  /// No description provided for @safePasswordSameAsLoginPasswordRule.
  ///
  /// In en, this message translates to:
  /// **'Security password cannot be the same as the login password'**
  String get safePasswordSameAsLoginPasswordRule;

  /// No description provided for @loginRememberPassword.
  ///
  /// In en, this message translates to:
  /// **'Remember password'**
  String get loginRememberPassword;

  /// No description provided for @loginForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get loginForgotPassword;

  /// No description provided for @loginButtonText.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get loginButtonText;

  /// No description provided for @loginVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version: {version}'**
  String loginVersionLabel(String version);

  /// No description provided for @registerActionHasAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get registerActionHasAccount;

  /// No description provided for @registerHintAccount.
  ///
  /// In en, this message translates to:
  /// **'Account (6-20 characters)'**
  String get registerHintAccount;

  /// No description provided for @registerHintPassword.
  ///
  /// In en, this message translates to:
  /// **'Password (8-20 chars, upper/lowercase & numbers)'**
  String get registerHintPassword;

  /// No description provided for @registerHintConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get registerHintConfirmPassword;

  /// No description provided for @registerSafeNote.
  ///
  /// In en, this message translates to:
  /// **'The security password can be used for new device login verification and resetting the login password.'**
  String get registerSafeNote;

  /// No description provided for @registerHintSafePassword.
  ///
  /// In en, this message translates to:
  /// **'Security password (8 digits)'**
  String get registerHintSafePassword;

  /// No description provided for @registerHintSafeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm security password'**
  String get registerHintSafeConfirm;

  /// No description provided for @registerNicknameHint.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get registerNicknameHint;

  /// No description provided for @registerConfirmRequired.
  ///
  /// In en, this message translates to:
  /// **'*Please enter the password again'**
  String get registerConfirmRequired;

  /// No description provided for @registerConfirmMismatch.
  ///
  /// In en, this message translates to:
  /// **'*The two entered passwords do not match'**
  String get registerConfirmMismatch;

  /// No description provided for @registerSafeConfirmRequired.
  ///
  /// In en, this message translates to:
  /// **'*Please enter the security password again'**
  String get registerSafeConfirmRequired;

  /// No description provided for @registerSafeConfirmMismatch.
  ///
  /// In en, this message translates to:
  /// **'*The two entered security passwords do not match'**
  String get registerSafeConfirmMismatch;

  /// No description provided for @registerAgreementPrefix.
  ///
  /// In en, this message translates to:
  /// **'Registering means you agree to'**
  String get registerAgreementPrefix;

  /// No description provided for @registerAgreementLink.
  ///
  /// In en, this message translates to:
  /// **'User Agreement'**
  String get registerAgreementLink;

  /// No description provided for @registerAgreementToast.
  ///
  /// In en, this message translates to:
  /// **'Please read and agree to the User Agreement first'**
  String get registerAgreementToast;

  /// No description provided for @registerButtonText.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get registerButtonText;

  /// No description provided for @registerSuccess.
  ///
  /// In en, this message translates to:
  /// **'Registration successful'**
  String get registerSuccess;

  /// No description provided for @registerErrorPrefix.
  ///
  /// In en, this message translates to:
  /// **'Registration failed: '**
  String get registerErrorPrefix;

  /// No description provided for @verifyDeviceSendSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'Verification code sent'**
  String get verifyDeviceSendSuccessToast;

  /// No description provided for @verifyDeviceCodeRequiredToast.
  ///
  /// In en, this message translates to:
  /// **'Please enter the 6-digit verification code'**
  String get verifyDeviceCodeRequiredToast;

  /// No description provided for @verifyDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Original device verification'**
  String get verifyDeviceTitle;

  /// No description provided for @verifyDeviceAccountTip.
  ///
  /// In en, this message translates to:
  /// **'Account {account} requires original device verification.'**
  String verifyDeviceAccountTip(String account);

  /// No description provided for @verifyDeviceInstruction.
  ///
  /// In en, this message translates to:
  /// **'Please enter the 6-digit code sent to the original device.'**
  String get verifyDeviceInstruction;

  /// No description provided for @verifyDeviceResendWithCountdown.
  ///
  /// In en, this message translates to:
  /// **'Resend ({countdown})'**
  String verifyDeviceResendWithCountdown(int countdown);

  /// No description provided for @verifyDeviceResend.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get verifyDeviceResend;

  /// No description provided for @verifyWayTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose verification method'**
  String get verifyWayTitle;

  /// No description provided for @verifyWayLoginPrompt.
  ///
  /// In en, this message translates to:
  /// **'Login on a new device requires verification'**
  String get verifyWayLoginPrompt;

  /// No description provided for @verifyWaySecurityNote.
  ///
  /// In en, this message translates to:
  /// **'To protect your account, choose one of the following verification methods'**
  String get verifyWaySecurityNote;

  /// No description provided for @verifyWayDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send a verification code to the original device and enter it to complete verification.'**
  String get verifyWayDeviceSubtitle;

  /// No description provided for @verifyWaySafePasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 8-digit security password to complete verification.'**
  String get verifyWaySafePasswordSubtitle;

  /// No description provided for @authSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get authSubmitButton;

  /// No description provided for @safePasswordVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Security password verification'**
  String get safePasswordVerifyTitle;

  /// No description provided for @safePasswordVerifyInstruction.
  ///
  /// In en, this message translates to:
  /// **'Please enter the bound 8-digit security password to complete verification.'**
  String get safePasswordVerifyInstruction;

  /// No description provided for @safePasswordFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Security password (8 digits)'**
  String get safePasswordFieldHint;

  /// No description provided for @safePasswordErrorRequired.
  ///
  /// In en, this message translates to:
  /// **'*Please enter the 8-digit security password'**
  String get safePasswordErrorRequired;

  /// No description provided for @safePasswordErrorDigitsOnly.
  ///
  /// In en, this message translates to:
  /// **'*The security password must be 8 digits'**
  String get safePasswordErrorDigitsOnly;

  /// No description provided for @safePasswordErrorRule.
  ///
  /// In en, this message translates to:
  /// **'*The security password cannot be identical or sequential digits'**
  String get safePasswordErrorRule;

  /// No description provided for @verifyErrorUserNotExist.
  ///
  /// In en, this message translates to:
  /// **'User does not exist'**
  String get verifyErrorUserNotExist;

  /// No description provided for @verifyErrorPasswordIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password'**
  String get verifyErrorPasswordIncorrect;

  /// No description provided for @verifyErrorUntrustedDevice.
  ///
  /// In en, this message translates to:
  /// **'Untrusted device'**
  String get verifyErrorUntrustedDevice;

  /// No description provided for @verifyErrorIllegalMethod.
  ///
  /// In en, this message translates to:
  /// **'Illegal verification method'**
  String get verifyErrorIllegalMethod;

  /// No description provided for @verifyErrorCodeSent.
  ///
  /// In en, this message translates to:
  /// **'Verification code sent successfully'**
  String get verifyErrorCodeSent;

  /// No description provided for @verifyErrorCodeIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Verification code incorrect'**
  String get verifyErrorCodeIncorrect;

  /// No description provided for @verifyErrorCodeFrequent.
  ///
  /// In en, this message translates to:
  /// **'Verification code sent too frequently, please try again later'**
  String get verifyErrorCodeFrequent;

  /// No description provided for @verifyErrorSafePasswordIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Security password incorrect'**
  String get verifyErrorSafePasswordIncorrect;

  /// No description provided for @verifyErrorService.
  ///
  /// In en, this message translates to:
  /// **'Service error, please try again later'**
  String get verifyErrorService;

  /// No description provided for @splashInitErrorDescription.
  ///
  /// In en, this message translates to:
  /// **'Initialization failed, please check the configuration'**
  String get splashInitErrorDescription;

  /// No description provided for @splashRetryButton.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get splashRetryButton;

  /// No description provided for @splashInitFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'IM initialization failed'**
  String get splashInitFailedMessage;

  /// No description provided for @splashInitException.
  ///
  /// In en, this message translates to:
  /// **'IM initialization exception: {error}'**
  String splashInitException(String error);

  /// No description provided for @loginVerificationIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Verification incomplete'**
  String get loginVerificationIncomplete;

  /// No description provided for @loginInProgress.
  ///
  /// In en, this message translates to:
  /// **'Logging in...'**
  String get loginInProgress;

  /// No description provided for @loginForceDialogContent.
  ///
  /// In en, this message translates to:
  /// **'This account is logged in on another device. If this is not you, your login password may have leaked. Please change it promptly.'**
  String get loginForceDialogContent;

  /// No description provided for @loginErrorClientTypeDisabled.
  ///
  /// In en, this message translates to:
  /// **'Client type disabled'**
  String get loginErrorClientTypeDisabled;

  /// No description provided for @loginErrorDeviceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Device disabled'**
  String get loginErrorDeviceDisabled;

  /// No description provided for @loginErrorIpDisabled.
  ///
  /// In en, this message translates to:
  /// **'IP disabled'**
  String get loginErrorIpDisabled;

  /// No description provided for @loginErrorInternalIpRequired.
  ///
  /// In en, this message translates to:
  /// **'Non-internal IP'**
  String get loginErrorInternalIpRequired;

  /// No description provided for @loginErrorAccountClientForbidden.
  ///
  /// In en, this message translates to:
  /// **'This account type is not allowed to log in with this client type'**
  String get loginErrorAccountClientForbidden;

  /// No description provided for @loginErrorVersionDeprecated.
  ///
  /// In en, this message translates to:
  /// **'This version is no longer supported. Please update.'**
  String get loginErrorVersionDeprecated;

  /// No description provided for @loginErrorNonInternalDevice.
  ///
  /// In en, this message translates to:
  /// **'Non-internal device'**
  String get loginErrorNonInternalDevice;

  /// No description provided for @loginCopyDeviceId.
  ///
  /// In en, this message translates to:
  /// **'Copy Device ID'**
  String get loginCopyDeviceId;

  /// No description provided for @loginCopyDeviceIdLoading.
  ///
  /// In en, this message translates to:
  /// **'Copying device ID...'**
  String get loginCopyDeviceIdLoading;

  /// No description provided for @loginDeviceIdCopied.
  ///
  /// In en, this message translates to:
  /// **'Device ID copied'**
  String get loginDeviceIdCopied;

  /// No description provided for @loginErrorFallback.
  ///
  /// In en, this message translates to:
  /// **'Login failed ({code})'**
  String loginErrorFallback(int code);

  /// No description provided for @resetPasswordLengthRule.
  ///
  /// In en, this message translates to:
  /// **'New password must be 8-20 characters'**
  String get resetPasswordLengthRule;

  /// No description provided for @resetPasswordFormatRule.
  ///
  /// In en, this message translates to:
  /// **'Invalid new password format (must include numbers, uppercase and lowercase letters)'**
  String get resetPasswordFormatRule;

  /// No description provided for @forgotAccountNotExist.
  ///
  /// In en, this message translates to:
  /// **'Account does not exist'**
  String get forgotAccountNotExist;

  /// No description provided for @forgotFeatureMaintenance.
  ///
  /// In en, this message translates to:
  /// **'This feature is under maintenance!'**
  String get forgotFeatureMaintenance;

  /// No description provided for @commonServiceExceptionShort.
  ///
  /// In en, this message translates to:
  /// **'Service error'**
  String get commonServiceExceptionShort;

  /// No description provided for @registerAccountLengthRule.
  ///
  /// In en, this message translates to:
  /// **'Account must be 6-20 characters'**
  String get registerAccountLengthRule;

  /// No description provided for @registerAccountFormatRule.
  ///
  /// In en, this message translates to:
  /// **'Invalid account format (must include letters and numbers)'**
  String get registerAccountFormatRule;

  /// No description provided for @registerAccountExists.
  ///
  /// In en, this message translates to:
  /// **'Account already exists'**
  String get registerAccountExists;

  /// No description provided for @registerPasswordLengthRule.
  ///
  /// In en, this message translates to:
  /// **'Login password must be 8-20 characters'**
  String get registerPasswordLengthRule;

  /// No description provided for @registerPasswordFormatRule.
  ///
  /// In en, this message translates to:
  /// **'Invalid login password format (must include numbers, uppercase and lowercase letters)'**
  String get registerPasswordFormatRule;

  /// No description provided for @registerSafePasswordLengthRule.
  ///
  /// In en, this message translates to:
  /// **'Security password must be 8 digits'**
  String get registerSafePasswordLengthRule;

  /// No description provided for @registerSafePasswordFormatRule.
  ///
  /// In en, this message translates to:
  /// **'Security password must be 8 digits'**
  String get registerSafePasswordFormatRule;

  /// No description provided for @registerSafePasswordDigitsRule.
  ///
  /// In en, this message translates to:
  /// **'Security password must be 8 digits'**
  String get registerSafePasswordDigitsRule;

  /// No description provided for @registerSafePasswordDuplicateRule.
  ///
  /// In en, this message translates to:
  /// **'Security password cannot be identical characters'**
  String get registerSafePasswordDuplicateRule;

  /// No description provided for @registerSafePasswordSequenceRule.
  ///
  /// In en, this message translates to:
  /// **'Security password cannot be sequential characters'**
  String get registerSafePasswordSequenceRule;

  /// No description provided for @registerNicknameLengthRule.
  ///
  /// In en, this message translates to:
  /// **'Nickname must be 1-64 characters'**
  String get registerNicknameLengthRule;

  /// No description provided for @registerInviteCodeFormatRule.
  ///
  /// In en, this message translates to:
  /// **'Invalid invitation code'**
  String get registerInviteCodeFormatRule;

  /// No description provided for @deviceManagementTitle.
  ///
  /// In en, this message translates to:
  /// **'Device management'**
  String get deviceManagementTitle;

  /// No description provided for @deviceKickDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm action'**
  String get deviceKickDialogTitle;

  /// No description provided for @deviceKickDialogContent.
  ///
  /// In en, this message translates to:
  /// **'Kick this device offline?'**
  String get deviceKickDialogContent;

  /// No description provided for @deviceKickSuccess.
  ///
  /// In en, this message translates to:
  /// **'Device kicked offline'**
  String get deviceKickSuccess;

  /// No description provided for @deviceReloadButton.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get deviceReloadButton;

  /// No description provided for @deviceEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No online devices'**
  String get deviceEmptyMessage;

  /// No description provided for @deviceCurrentTag.
  ///
  /// In en, this message translates to:
  /// **'Current device'**
  String get deviceCurrentTag;

  /// No description provided for @deviceKickAction.
  ///
  /// In en, this message translates to:
  /// **'Kick offline'**
  String get deviceKickAction;

  /// No description provided for @deviceInfoDeviceId.
  ///
  /// In en, this message translates to:
  /// **'Device ID: '**
  String get deviceInfoDeviceId;

  /// No description provided for @deviceInfoOsVersion.
  ///
  /// In en, this message translates to:
  /// **'OS version: '**
  String get deviceInfoOsVersion;

  /// No description provided for @deviceInfoIpAddress.
  ///
  /// In en, this message translates to:
  /// **'IP address: '**
  String get deviceInfoIpAddress;

  /// No description provided for @deviceInfoLoginTime.
  ///
  /// In en, this message translates to:
  /// **'Login time: '**
  String get deviceInfoLoginTime;

  /// No description provided for @deviceTypeAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android device'**
  String get deviceTypeAndroid;

  /// No description provided for @deviceTypeIOS.
  ///
  /// In en, this message translates to:
  /// **'iOS device'**
  String get deviceTypeIOS;

  /// No description provided for @deviceTypePC.
  ///
  /// In en, this message translates to:
  /// **'PC client'**
  String get deviceTypePC;

  /// No description provided for @deviceTypeMac.
  ///
  /// In en, this message translates to:
  /// **'Mac client'**
  String get deviceTypeMac;

  /// No description provided for @deviceTypeWeb.
  ///
  /// In en, this message translates to:
  /// **'Web client'**
  String get deviceTypeWeb;

  /// No description provided for @deviceTypeRest.
  ///
  /// In en, this message translates to:
  /// **'REST access'**
  String get deviceTypeRest;

  /// No description provided for @deviceTypeHarmony.
  ///
  /// In en, this message translates to:
  /// **'Harmony device'**
  String get deviceTypeHarmony;

  /// No description provided for @deviceTypeWinPhone.
  ///
  /// In en, this message translates to:
  /// **'WinPhone device'**
  String get deviceTypeWinPhone;

  /// No description provided for @deviceTypeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown device'**
  String get deviceTypeUnknown;

  /// No description provided for @changePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Change login password'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordInstruction.
  ///
  /// In en, this message translates to:
  /// **'Verify your account to set a new password.'**
  String get changePasswordInstruction;

  /// No description provided for @changePasswordOldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter current password'**
  String get changePasswordOldHint;

  /// No description provided for @changePasswordSafeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter security password (8 digits)'**
  String get changePasswordSafeHint;

  /// No description provided for @changePasswordNewHint.
  ///
  /// In en, this message translates to:
  /// **'New password (8-20 chars, upper/lowercase & numbers)'**
  String get changePasswordNewHint;

  /// No description provided for @changePasswordConfirmHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm new login password'**
  String get changePasswordConfirmHint;

  /// No description provided for @changePasswordSubmit.
  ///
  /// In en, this message translates to:
  /// **'Confirm change'**
  String get changePasswordSubmit;

  /// No description provided for @changePasswordSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password changed successfully. Please sign in again!'**
  String get changePasswordSuccess;

  /// No description provided for @changePasswordOldIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Incorrect current password'**
  String get changePasswordOldIncorrect;

  /// No description provided for @changeSafePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Change security password'**
  String get changeSafePasswordTitle;

  /// No description provided for @changeSafePasswordOldHint.
  ///
  /// In en, this message translates to:
  /// **'Current security password'**
  String get changeSafePasswordOldHint;

  /// No description provided for @changeSafePasswordOldRequired.
  ///
  /// In en, this message translates to:
  /// **'*Please enter the current security password'**
  String get changeSafePasswordOldRequired;

  /// No description provided for @changeSafePasswordNewHint.
  ///
  /// In en, this message translates to:
  /// **'New security password (8 digits)'**
  String get changeSafePasswordNewHint;

  /// No description provided for @changeSafePasswordConfirmHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm new security password (8 digits)'**
  String get changeSafePasswordConfirmHint;

  /// No description provided for @changeSafePasswordSuccess.
  ///
  /// In en, this message translates to:
  /// **'Security password updated successfully'**
  String get changeSafePasswordSuccess;

  /// No description provided for @changeSafePasswordOldIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Incorrect old password'**
  String get changeSafePasswordOldIncorrect;

  /// No description provided for @changeSafePasswordLengthRule.
  ///
  /// In en, this message translates to:
  /// **'New password must be 8 digits'**
  String get changeSafePasswordLengthRule;

  /// No description provided for @changeSafePasswordDuplicateRule.
  ///
  /// In en, this message translates to:
  /// **'New password cannot be identical characters'**
  String get changeSafePasswordDuplicateRule;

  /// No description provided for @changeSafePasswordSequenceRule.
  ///
  /// In en, this message translates to:
  /// **'New password cannot be sequential characters'**
  String get changeSafePasswordSequenceRule;

  /// No description provided for @changeSafePasswordFormatRule.
  ///
  /// In en, this message translates to:
  /// **'Invalid new password format (must include numbers, uppercase and lowercase letters)'**
  String get changeSafePasswordFormatRule;

  /// No description provided for @changeSafePasswordSameAsLoginPasswordRule.
  ///
  /// In en, this message translates to:
  /// **'New password cannot be the same as the login password'**
  String get changeSafePasswordSameAsLoginPasswordRule;

  /// No description provided for @changeSafePasswordNewSameAsOld.
  ///
  /// In en, this message translates to:
  /// **'The new security password cannot match the current one'**
  String get changeSafePasswordNewSameAsOld;

  /// No description provided for @securitySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Security settings'**
  String get securitySettingsTitle;

  /// No description provided for @securitySettingsLoginPassword.
  ///
  /// In en, this message translates to:
  /// **'Login password'**
  String get securitySettingsLoginPassword;

  /// No description provided for @securitySettingsChangeLoginPassword.
  ///
  /// In en, this message translates to:
  /// **'Change login password'**
  String get securitySettingsChangeLoginPassword;

  /// No description provided for @securitySettingsSafePassword.
  ///
  /// In en, this message translates to:
  /// **'Security password'**
  String get securitySettingsSafePassword;

  /// No description provided for @securitySettingsChangeSafePassword.
  ///
  /// In en, this message translates to:
  /// **'Change security password'**
  String get securitySettingsChangeSafePassword;

  /// No description provided for @securitySettingsDeviceManagement.
  ///
  /// In en, this message translates to:
  /// **'Online device management'**
  String get securitySettingsDeviceManagement;

  /// No description provided for @teamAnnouncementTitle.
  ///
  /// In en, this message translates to:
  /// **'Team announcement'**
  String get teamAnnouncementTitle;

  /// No description provided for @teamAnnouncementUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update the announcement'**
  String get teamAnnouncementUpdateFailed;

  /// No description provided for @teamAnnouncementUpdated.
  ///
  /// In en, this message translates to:
  /// **'Announcement updated'**
  String get teamAnnouncementUpdated;

  /// No description provided for @teamAnnouncementEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get teamAnnouncementEdit;

  /// No description provided for @teamAnnouncementEmpty.
  ///
  /// In en, this message translates to:
  /// **'No announcements yet'**
  String get teamAnnouncementEmpty;

  /// No description provided for @teamSettingTeamId.
  ///
  /// In en, this message translates to:
  /// **'Group ID: {teamId}'**
  String teamSettingTeamId(String teamId);

  /// No description provided for @teamSettingMemberLimitReached.
  ///
  /// In en, this message translates to:
  /// **'This group has reached the member limit'**
  String get teamSettingMemberLimitReached;

  /// No description provided for @teamSettingTransferOwnerOnlyOwner.
  ///
  /// In en, this message translates to:
  /// **'Only the owner can transfer ownership'**
  String get teamSettingTransferOwnerOnlyOwner;

  /// No description provided for @teamSettingSelectMember.
  ///
  /// In en, this message translates to:
  /// **'Please select a member'**
  String get teamSettingSelectMember;

  /// No description provided for @teamSettingTransferSelf.
  ///
  /// In en, this message translates to:
  /// **'You can\'t transfer to yourself'**
  String get teamSettingTransferSelf;

  /// No description provided for @teamSettingTransferTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer ownership'**
  String get teamSettingTransferTitle;

  /// No description provided for @teamSettingTransferConfirm.
  ///
  /// In en, this message translates to:
  /// **'Transfer ownership to {name}?'**
  String teamSettingTransferConfirm(String name);

  /// No description provided for @teamSettingTransferSuccess.
  ///
  /// In en, this message translates to:
  /// **'Ownership transferred'**
  String get teamSettingTransferSuccess;

  /// No description provided for @teamSettingTransferFailed.
  ///
  /// In en, this message translates to:
  /// **'Ownership transfer failed'**
  String get teamSettingTransferFailed;

  /// No description provided for @teamSettingMuteNotifications.
  ///
  /// In en, this message translates to:
  /// **'Mute notifications'**
  String get teamSettingMuteNotifications;

  /// No description provided for @teamSettingPinChat.
  ///
  /// In en, this message translates to:
  /// **'Pin conversation'**
  String get teamSettingPinChat;

  /// No description provided for @teamSettingSearchHistory.
  ///
  /// In en, this message translates to:
  /// **'Search chat history'**
  String get teamSettingSearchHistory;

  /// No description provided for @teamSettingSearchCloudHistory.
  ///
  /// In en, this message translates to:
  /// **'Search cloud chat history'**
  String get teamSettingSearchCloudHistory;

  /// No description provided for @teamSettingMyNickname.
  ///
  /// In en, this message translates to:
  /// **'My group nickname'**
  String get teamSettingMyNickname;

  /// No description provided for @teamSettingAddMember.
  ///
  /// In en, this message translates to:
  /// **'Add members'**
  String get teamSettingAddMember;

  /// No description provided for @teamSettingRemoveMember.
  ///
  /// In en, this message translates to:
  /// **'Remove members'**
  String get teamSettingRemoveMember;

  /// No description provided for @teamSettingNoOwnerOrManager.
  ///
  /// In en, this message translates to:
  /// **'No owner or managers yet'**
  String get teamSettingNoOwnerOrManager;

  /// No description provided for @teamSettingsNormalMembersTitle.
  ///
  /// In en, this message translates to:
  /// **'Team member'**
  String get teamSettingsNormalMembersTitle;

  /// No description provided for @teamSettingMembersTitle.
  ///
  /// In en, this message translates to:
  /// **'Members ({count}/{limit})'**
  String teamSettingMembersTitle(int count, int limit);

  /// No description provided for @teamSettingClearChat.
  ///
  /// In en, this message translates to:
  /// **'Clear chat history'**
  String get teamSettingClearChat;

  /// No description provided for @teamSettingClearChatConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear all chat history for this group?'**
  String get teamSettingClearChatConfirm;

  /// No description provided for @teamSettingClearChatFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear chat history'**
  String get teamSettingClearChatFailed;

  /// No description provided for @teamSettingChatCleared.
  ///
  /// In en, this message translates to:
  /// **'Chat history cleared'**
  String get teamSettingChatCleared;

  /// No description provided for @teamSettingEditButton.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get teamSettingEditButton;

  /// No description provided for @teamSettingRoleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get teamSettingRoleOwner;

  /// No description provided for @teamSettingRoleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get teamSettingRoleManager;

  /// No description provided for @enterpriseAuthTitle.
  ///
  /// In en, this message translates to:
  /// **'Enterprise verification'**
  String get enterpriseAuthTitle;

  /// No description provided for @enterpriseAuthShortNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter enterprise short name'**
  String get enterpriseAuthShortNameHint;

  /// No description provided for @enterpriseAuthRealNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter real name'**
  String get enterpriseAuthRealNameHint;

  /// No description provided for @enterpriseAuthShortNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Enterprise short name'**
  String get enterpriseAuthShortNameLabel;

  /// No description provided for @enterpriseAuthRealNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Real name'**
  String get enterpriseAuthRealNameLabel;

  /// No description provided for @enterpriseAuthCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get enterpriseAuthCodeLabel;

  /// No description provided for @enterpriseAuthSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get enterpriseAuthSave;

  /// No description provided for @otherSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Other settings'**
  String get otherSettingsTitle;

  /// No description provided for @otherSettingsChatSection.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get otherSettingsChatSection;

  /// No description provided for @otherSettingsShowMessageTime.
  ///
  /// In en, this message translates to:
  /// **'Show timestamp for each message'**
  String get otherSettingsShowMessageTime;

  /// No description provided for @otherSettingsAutoTranslate.
  ///
  /// In en, this message translates to:
  /// **'Auto translate messages'**
  String get otherSettingsAutoTranslate;

  /// No description provided for @otherSettingsUploadLogs.
  ///
  /// In en, this message translates to:
  /// **'Upload logs'**
  String get otherSettingsUploadLogs;

  /// No description provided for @switchAccountRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove account'**
  String get switchAccountRemoveTitle;

  /// No description provided for @switchAccountRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this account?'**
  String get switchAccountRemoveConfirm;

  /// No description provided for @conversationPin.
  ///
  /// In en, this message translates to:
  /// **'Pin chat'**
  String get conversationPin;

  /// No description provided for @conversationUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin chat'**
  String get conversationUnpin;

  /// No description provided for @conversationEditRemark.
  ///
  /// In en, this message translates to:
  /// **'Edit remark'**
  String get conversationEditRemark;

  /// No description provided for @conversationRemarkInputHint.
  ///
  /// In en, this message translates to:
  /// **'Enter remark'**
  String get conversationRemarkInputHint;

  /// No description provided for @conversationMute.
  ///
  /// In en, this message translates to:
  /// **'Mute notifications'**
  String get conversationMute;

  /// No description provided for @conversationUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute notifications'**
  String get conversationUnmute;

  /// No description provided for @conversationMuteEnabled.
  ///
  /// In en, this message translates to:
  /// **'Do not disturb enabled'**
  String get conversationMuteEnabled;

  /// No description provided for @conversationMuteDisabled.
  ///
  /// In en, this message translates to:
  /// **'Do not disturb disabled'**
  String get conversationMuteDisabled;

  /// No description provided for @conversationMuteFailed.
  ///
  /// In en, this message translates to:
  /// **'Setup failed, please try again later'**
  String get conversationMuteFailed;

  /// No description provided for @networkUnavailableToast.
  ///
  /// In en, this message translates to:
  /// **'Network unavailable'**
  String get networkUnavailableToast;

  /// No description provided for @remarkCleared.
  ///
  /// In en, this message translates to:
  /// **'Remark cleared'**
  String get remarkCleared;

  /// No description provided for @remarkUpdated.
  ///
  /// In en, this message translates to:
  /// **'Remark updated'**
  String get remarkUpdated;

  /// No description provided for @remarkUpdateFailedWithCode.
  ///
  /// In en, this message translates to:
  /// **'Update failed ({code})'**
  String remarkUpdateFailedWithCode(Object code);

  /// No description provided for @conversationDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete messages?'**
  String get conversationDeleteConfirm;

  /// No description provided for @conversationPlaceholderSelect.
  ///
  /// In en, this message translates to:
  /// **'Select a conversation to start chatting'**
  String get conversationPlaceholderSelect;

  /// No description provided for @switchAccountAdd.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get switchAccountAdd;

  /// No description provided for @switchAccountEmpty.
  ///
  /// In en, this message translates to:
  /// **'No accounts to switch'**
  String get switchAccountEmpty;

  /// No description provided for @switchAccountTapAvatar.
  ///
  /// In en, this message translates to:
  /// **'Tap an avatar to switch accounts'**
  String get switchAccountTapAvatar;

  /// No description provided for @switchAccountCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get switchAccountCurrent;

  /// No description provided for @switchAccountSwitching.
  ///
  /// In en, this message translates to:
  /// **'Switching...'**
  String get switchAccountSwitching;

  /// No description provided for @switchAccountClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get switchAccountClear;

  /// No description provided for @notificationMessageTypeText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get notificationMessageTypeText;

  /// No description provided for @notificationMessageTypeImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get notificationMessageTypeImage;

  /// No description provided for @notificationMessageTypeVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get notificationMessageTypeVideo;

  /// No description provided for @notificationMessageTypeAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get notificationMessageTypeAudio;

  /// No description provided for @notificationMessageTypeLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get notificationMessageTypeLocation;

  /// No description provided for @notificationMessageTypeFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get notificationMessageTypeFile;

  /// No description provided for @notificationMessageTypeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom message'**
  String get notificationMessageTypeCustom;

  /// No description provided for @notificationMessageTypeNotification.
  ///
  /// In en, this message translates to:
  /// **'Notification message'**
  String get notificationMessageTypeNotification;

  /// No description provided for @notificationMessageTypeTip.
  ///
  /// In en, this message translates to:
  /// **'Tip message'**
  String get notificationMessageTypeTip;

  /// No description provided for @notificationMessageTypeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get notificationMessageTypeUnknown;

  /// No description provided for @changePasswordVerifyWithCurrent.
  ///
  /// In en, this message translates to:
  /// **'Verify with current password'**
  String get changePasswordVerifyWithCurrent;

  /// No description provided for @changePasswordVerifyWithSafe.
  ///
  /// In en, this message translates to:
  /// **'Verify with security password'**
  String get changePasswordVerifyWithSafe;

  /// No description provided for @securityCodeHintSixDigits.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get securityCodeHintSixDigits;

  /// No description provided for @securityGetCode.
  ///
  /// In en, this message translates to:
  /// **'Get code'**
  String get securityGetCode;

  /// No description provided for @securityClipboardNotSixDigits.
  ///
  /// In en, this message translates to:
  /// **'Clipboard does not contain a 6-digit code'**
  String get securityClipboardNotSixDigits;

  /// No description provided for @securityCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get securityCodeHint;

  /// No description provided for @commonPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get commonPaste;

  /// No description provided for @contactNicknameLabel.
  ///
  /// In en, this message translates to:
  /// **'Nickname: {nickname}'**
  String contactNicknameLabel(String nickname);

  /// No description provided for @contactRequestAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Request to add friend'**
  String get contactRequestAddFriend;

  /// No description provided for @contactDirectAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Add as friend directly'**
  String get contactDirectAddFriend;

  /// No description provided for @contactSourceWecom.
  ///
  /// In en, this message translates to:
  /// **'WeCom'**
  String get contactSourceWecom;

  /// No description provided for @contactCertificateInfo.
  ///
  /// In en, this message translates to:
  /// **'License info'**
  String get contactCertificateInfo;

  /// No description provided for @contactEnterpriseInfo.
  ///
  /// In en, this message translates to:
  /// **'Enterprise info'**
  String get contactEnterpriseInfo;

  /// No description provided for @contactFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get contactFrom;

  /// No description provided for @contactEnterprise.
  ///
  /// In en, this message translates to:
  /// **'Enterprise'**
  String get contactEnterprise;

  /// No description provided for @contactCertification.
  ///
  /// In en, this message translates to:
  /// **'Certification'**
  String get contactCertification;

  /// No description provided for @contactRealName.
  ///
  /// In en, this message translates to:
  /// **'Real name'**
  String get contactRealName;

  /// No description provided for @contactComment.
  ///
  /// In en, this message translates to:
  /// **'Remark'**
  String get contactComment;

  /// No description provided for @contactSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get contactSave;

  /// No description provided for @contactNoConversation.
  ///
  /// In en, this message translates to:
  /// **'No conversation'**
  String get contactNoConversation;

  /// No description provided for @contactDeleteSpecificFriend.
  ///
  /// In en, this message translates to:
  /// **'Delete friend {name}?'**
  String contactDeleteSpecificFriend(String name);

  /// No description provided for @contactDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get contactDelete;

  /// No description provided for @contactFriendRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Friend request sent'**
  String get contactFriendRequestSent;

  /// No description provided for @contactAddFriendSuccess.
  ///
  /// In en, this message translates to:
  /// **'Friend added successfully'**
  String get contactAddFriendSuccess;

  /// No description provided for @verifyAgreeMessageText.
  ///
  /// In en, this message translates to:
  /// **'Nice to meet you，let\'s chat'**
  String get verifyAgreeMessageText;

  /// No description provided for @contactNoPermissionAddFriend.
  ///
  /// In en, this message translates to:
  /// **'No permission to add this friend'**
  String get contactNoPermissionAddFriend;

  /// No description provided for @contactServiceException.
  ///
  /// In en, this message translates to:
  /// **'Service error'**
  String get contactServiceException;

  /// No description provided for @contactNoChatHistory.
  ///
  /// In en, this message translates to:
  /// **'No chat history'**
  String get contactNoChatHistory;

  /// No description provided for @contactClearHistorySuccess.
  ///
  /// In en, this message translates to:
  /// **'Chat history cleared'**
  String get contactClearHistorySuccess;

  /// No description provided for @contactClearHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear chat history'**
  String get contactClearHistoryFailed;

  /// No description provided for @contactClearHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear chat history'**
  String get contactClearHistoryTitle;

  /// No description provided for @contactClearHistoryContent.
  ///
  /// In en, this message translates to:
  /// **'Clear chat history with this contact?'**
  String get contactClearHistoryContent;

  /// No description provided for @contactConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get contactConfirm;

  /// No description provided for @contactCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get contactCancel;

  /// No description provided for @contactFindChatContent.
  ///
  /// In en, this message translates to:
  /// **'Find chat content'**
  String get contactFindChatContent;

  /// No description provided for @contactDoNotDisturb.
  ///
  /// In en, this message translates to:
  /// **'Do not disturb'**
  String get contactDoNotDisturb;

  /// No description provided for @contactStickConversation.
  ///
  /// In en, this message translates to:
  /// **'Pin conversation'**
  String get contactStickConversation;

  /// No description provided for @contactBlockUser.
  ///
  /// In en, this message translates to:
  /// **'Block user'**
  String get contactBlockUser;

  /// No description provided for @contactClearChatHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear chat history'**
  String get contactClearChatHistory;

  /// No description provided for @contactDeleteFriendAction.
  ///
  /// In en, this message translates to:
  /// **'Delete friend'**
  String get contactDeleteFriendAction;

  /// No description provided for @contactBlacklistNotice.
  ///
  /// In en, this message translates to:
  /// **'This contact is in your blocklist; messaging is disabled'**
  String get contactBlacklistNotice;

  /// No description provided for @contactProfileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get contactProfileEdit;

  /// No description provided for @contactNickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get contactNickname;

  /// No description provided for @contactAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Add friend'**
  String get contactAddFriend;

  /// No description provided for @contactSendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get contactSendMessage;

  /// No description provided for @contactIdLabel.
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String contactIdLabel(String id);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchHint;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed'**
  String get loginFailed;

  /// No description provided for @homeTrayTooltip.
  ///
  /// In en, this message translates to:
  /// **'Server:  {service}\nAccount:  {account}\nRemark:  {remark}\nNickname:  {nickname}'**
  String homeTrayTooltip(
      String service, String account, String remark, String nickname);

  /// No description provided for @trayMenuShow.
  ///
  /// In en, this message translates to:
  /// **'Show App'**
  String get trayMenuShow;

  /// No description provided for @trayMenuExit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get trayMenuExit;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get errorUnknown;

  /// No description provided for @homeWindowsTitleFallback.
  ///
  /// In en, this message translates to:
  /// **'VNMarts'**
  String get homeWindowsTitleFallback;

  /// No description provided for @homeQuickAccountPanelLabel.
  ///
  /// In en, this message translates to:
  /// **'Switch account'**
  String get homeQuickAccountPanelLabel;

  /// No description provided for @quickAccountEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No accounts added yet'**
  String get quickAccountEmptyTitle;

  /// No description provided for @quickAccountEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts will be saved after login, or click the + in the top right to add quickly.'**
  String get quickAccountEmptySubtitle;

  /// No description provided for @quickAccountRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get quickAccountRefresh;

  /// No description provided for @quickAccountAddGroup.
  ///
  /// In en, this message translates to:
  /// **'Add group'**
  String get quickAccountAddGroup;

  /// No description provided for @quickAccountAddAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get quickAccountAddAccount;

  /// No description provided for @quickAccountUnnamedGroup.
  ///
  /// In en, this message translates to:
  /// **'Unnamed group'**
  String get quickAccountUnnamedGroup;

  /// No description provided for @quickAccountUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Unnamed'**
  String get quickAccountUnnamed;

  /// No description provided for @quickAccountEditGroup.
  ///
  /// In en, this message translates to:
  /// **'Edit group'**
  String get quickAccountEditGroup;

  /// No description provided for @quickAccountCurrentTag.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get quickAccountCurrentTag;

  /// No description provided for @quickAccountRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Refresh failed, please try again later'**
  String get quickAccountRefreshFailed;

  /// No description provided for @quickAccountSwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'Switch failed, please retry'**
  String get quickAccountSwitchFailed;

  /// No description provided for @quickAccountRemarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Set remark'**
  String get quickAccountRemarkTitle;

  /// No description provided for @quickAccountRemarkHint.
  ///
  /// In en, this message translates to:
  /// **'Enter account remark'**
  String get quickAccountRemarkHint;

  /// No description provided for @quickAccountRemoveAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from the list?'**
  String quickAccountRemoveAccountConfirm(String name);

  /// No description provided for @quickAccountNewGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get quickAccountNewGroupTitle;

  /// No description provided for @quickAccountRenameGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get quickAccountRenameGroupTitle;

  /// No description provided for @quickAccountGroupNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter group name'**
  String get quickAccountGroupNameHint;

  /// No description provided for @quickAccountDeleteGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get quickAccountDeleteGroupTitle;

  /// No description provided for @quickAccountDeleteGroupConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this group?'**
  String get quickAccountDeleteGroupConfirm;

  /// No description provided for @quickAccountMenuRenameGroup.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get quickAccountMenuRenameGroup;

  /// No description provided for @quickAccountMenuDeleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get quickAccountMenuDeleteGroup;

  /// No description provided for @quickAccountMenuRemoveFromGroup.
  ///
  /// In en, this message translates to:
  /// **'Remove from group'**
  String get quickAccountMenuRemoveFromGroup;

  /// No description provided for @quickAccountMenuMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to {name}'**
  String quickAccountMenuMoveTo(String name);

  /// No description provided for @languageFollowSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow System'**
  String get languageFollowSystem;

  /// No description provided for @serviceButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Please select a server.'**
  String get serviceButtonLabel;

  /// No description provided for @serviceListTitle.
  ///
  /// In en, this message translates to:
  /// **'Server Settings'**
  String get serviceListTitle;

  /// No description provided for @serviceListEmpty.
  ///
  /// In en, this message translates to:
  /// **'No services yet'**
  String get serviceListEmpty;

  /// No description provided for @serviceUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Unnamed server'**
  String get serviceUnnamed;

  /// No description provided for @serviceIdLabel.
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String serviceIdLabel(String id);

  /// No description provided for @serviceCurrentTag.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get serviceCurrentTag;

  /// No description provided for @serviceRemarkValue.
  ///
  /// In en, this message translates to:
  /// **'Remark: {value}'**
  String serviceRemarkValue(String value);

  /// No description provided for @serviceEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit server'**
  String get serviceEditTitle;

  /// No description provided for @serviceRemarkLabel.
  ///
  /// In en, this message translates to:
  /// **'Remark'**
  String get serviceRemarkLabel;

  /// No description provided for @serviceRemarkHint.
  ///
  /// In en, this message translates to:
  /// **'Enter remark'**
  String get serviceRemarkHint;

  /// No description provided for @serviceServiceIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Server ID'**
  String get serviceServiceIdLabel;

  /// No description provided for @serviceServiceIdHint.
  ///
  /// In en, this message translates to:
  /// **'Enter server ID'**
  String get serviceServiceIdHint;

  /// No description provided for @serviceSetDefault.
  ///
  /// In en, this message translates to:
  /// **'Set as default'**
  String get serviceSetDefault;

  /// No description provided for @serviceSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get serviceSave;

  /// No description provided for @serviceDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get serviceDelete;

  /// No description provided for @serviceDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this server?'**
  String get serviceDeleteConfirm;

  /// No description provided for @serviceToastRemarkRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter remark'**
  String get serviceToastRemarkRequired;

  /// No description provided for @serviceToastIdRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter server ID'**
  String get serviceToastIdRequired;

  /// No description provided for @serviceRestartTitle.
  ///
  /// In en, this message translates to:
  /// **'Restart required'**
  String get serviceRestartTitle;

  /// No description provided for @serviceRestartContent.
  ///
  /// In en, this message translates to:
  /// **'Service changed. Restart the app to apply the new service now?'**
  String get serviceRestartContent;

  /// No description provided for @serviceRestartLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get serviceRestartLater;

  /// No description provided for @serviceRestartNow.
  ///
  /// In en, this message translates to:
  /// **'Restart now'**
  String get serviceRestartNow;

  /// No description provided for @desktopSettingsCleanAccountsData.
  ///
  /// In en, this message translates to:
  /// **'Delete all accounts (but retain the data)'**
  String get desktopSettingsCleanAccountsData;

  /// No description provided for @desktopSettingsCleanMediaMessage.
  ///
  /// In en, this message translates to:
  /// **'Clear all multimedia messages.'**
  String get desktopSettingsCleanMediaMessage;

  /// No description provided for @desktopSettingsCleanAllData.
  ///
  /// In en, this message translates to:
  /// **'Clear all information.'**
  String get desktopSettingsCleanAllData;

  /// No description provided for @desktopSettingsCleanAccountsDataConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear cached accounts?'**
  String get desktopSettingsCleanAccountsDataConfirm;

  /// No description provided for @desktopSettingsCleanAccountsDataSuccess.
  ///
  /// In en, this message translates to:
  /// **'Account cache cleared'**
  String get desktopSettingsCleanAccountsDataSuccess;

  /// No description provided for @desktopSettingsCleanAccountsDataFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear account cache'**
  String get desktopSettingsCleanAccountsDataFailed;

  /// No description provided for @desktopSettingsCleanMediaMessageConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete the media messages?'**
  String get desktopSettingsCleanMediaMessageConfirm;

  /// No description provided for @desktopSettingsCleanMediaMessageSuccess.
  ///
  /// In en, this message translates to:
  /// **'Media messages cleared'**
  String get desktopSettingsCleanMediaMessageSuccess;

  /// No description provided for @desktopSettingsCleanMediaMessageFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear media messages'**
  String get desktopSettingsCleanMediaMessageFailed;

  /// No description provided for @desktopSettingsCleanAllDataConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear all data?'**
  String get desktopSettingsCleanAllDataConfirm;

  /// No description provided for @desktopSettingsCleanAllDataSuccess.
  ///
  /// In en, this message translates to:
  /// **'All data cleared'**
  String get desktopSettingsCleanAllDataSuccess;

  /// No description provided for @desktopSettingsCleanAllDataFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to clear all data'**
  String get desktopSettingsCleanAllDataFailed;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'cancel'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'confirm'**
  String get ok;

  /// No description provided for @notificationMessageTypeSticker.
  ///
  /// In en, this message translates to:
  /// **'[Sticker emoji]'**
  String get notificationMessageTypeSticker;

  /// No description provided for @notificationMessageTypeUserCard.
  ///
  /// In en, this message translates to:
  /// **'[business card]'**
  String get notificationMessageTypeUserCard;

  /// No description provided for @desktopSettingOpenLogDirectory.
  ///
  /// In en, this message translates to:
  /// **'Open the log directory.'**
  String get desktopSettingOpenLogDirectory;

  /// No description provided for @pleaseAddSeverDialogContent.
  ///
  /// In en, this message translates to:
  /// **'Please add a server.'**
  String get pleaseAddSeverDialogContent;

  /// No description provided for @serverLocale.
  ///
  /// In en, this message translates to:
  /// **'Notification Language'**
  String get serverLocale;

  /// No description provided for @logUploadSuccess.
  ///
  /// In en, this message translates to:
  /// **'Upload successful, log link generated. Return to the chat window, paste and send to the client.'**
  String get logUploadSuccess;

  /// No description provided for @servicePushLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get servicePushLanguage;

  /// No description provided for @teamMuteAdmin.
  ///
  /// In en, this message translates to:
  /// **'- The following messages are still notified'**
  String get teamMuteAdmin;

  /// No description provided for @teamMuteAdminSubTitle.
  ///
  /// In en, this message translates to:
  /// **'@Me, @Everyone, Group Owner & Admin messages'**
  String get teamMuteAdminSubTitle;

  /// No description provided for @teamMessageHistory.
  ///
  /// In en, this message translates to:
  /// **'Chat history'**
  String get teamMessageHistory;

  /// No description provided for @discoverRetryWithProxy.
  ///
  /// In en, this message translates to:
  /// **'Retry using the VIP line.'**
  String get discoverRetryWithProxy;

  /// No description provided for @registerInviteCode.
  ///
  /// In en, this message translates to:
  /// **'Invitation code'**
  String get registerInviteCode;

  /// No description provided for @registerInviteCodeRule.
  ///
  /// In en, this message translates to:
  /// **'*Invitation codes are 6-20 characters long and consist of a combination of letters and numbers.'**
  String get registerInviteCodeRule;
}

class _DemoKitClientLocalizationsDelegate
    extends LocalizationsDelegate<DemoKitClientLocalizations> {
  const _DemoKitClientLocalizationsDelegate();

  @override
  Future<DemoKitClientLocalizations> load(Locale locale) {
    return SynchronousFuture<DemoKitClientLocalizations>(
        lookupDemoKitClientLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_DemoKitClientLocalizationsDelegate old) => false;
}

DemoKitClientLocalizations lookupDemoKitClientLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return DemoKitClientLocalizationsEn();
    case 'vi':
      return DemoKitClientLocalizationsVi();
    case 'zh':
      return DemoKitClientLocalizationsZh();
  }

  throw FlutterError(
      'DemoKitClientLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
