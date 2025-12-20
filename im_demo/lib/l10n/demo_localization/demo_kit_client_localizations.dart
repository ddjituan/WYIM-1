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
  /// **'Netease IM'**
  String get appName;

  /// No description provided for @yunxinName.
  ///
  /// In en, this message translates to:
  /// **'Netease CommsEase'**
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
  /// **'中文'**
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
  /// **'确定'**
  String get commonConfirm;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @homeConversationStatusOnline.
  ///
  /// In en, this message translates to:
  /// **'消息(在线)'**
  String get homeConversationStatusOnline;

  /// No description provided for @homeConversationStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'消息(已离线)'**
  String get homeConversationStatusOffline;

  /// No description provided for @homeConversationStatusConnecting.
  ///
  /// In en, this message translates to:
  /// **'消息(正在连接)'**
  String get homeConversationStatusConnecting;

  /// No description provided for @homeKickedOfflineOtherDevice.
  ///
  /// In en, this message translates to:
  /// **'您的账号已在其他设备登录，请重新登录。'**
  String get homeKickedOfflineOtherDevice;

  /// No description provided for @homeKickedOfflineExpired.
  ///
  /// In en, this message translates to:
  /// **'登录状态已过期，请重新登录。'**
  String get homeKickedOfflineExpired;

  /// No description provided for @homeKickedOfflineByServer.
  ///
  /// In en, this message translates to:
  /// **'你的账号已被系统强制下线!'**
  String get homeKickedOfflineByServer;

  /// No description provided for @homeSecurityLoginAttemptPrompt.
  ///
  /// In en, this message translates to:
  /// **'您的账号正尝试登录一个新设备，如果登录成功'**
  String get homeSecurityLoginAttemptPrompt;

  /// No description provided for @homeSecurityDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'账号异常登录提醒'**
  String get homeSecurityDialogTitle;

  /// No description provided for @homeSecurityDialogContent.
  ///
  /// In en, this message translates to:
  /// **'有人正通过密码登录你的账号，如果这不是你本人操作，你的密码已经泄漏。如果对方登录成功，本设备将会被强制退出登录。请立刻修改密码，慎防盗号。'**
  String get homeSecurityDialogContent;

  /// No description provided for @homeSecurityDialogIgnore.
  ///
  /// In en, this message translates to:
  /// **'忽略'**
  String get homeSecurityDialogIgnore;

  /// No description provided for @homeSecurityDialogChangePassword.
  ///
  /// In en, this message translates to:
  /// **'修改密码'**
  String get homeSecurityDialogChangePassword;

  /// No description provided for @homeSecurityLoginDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'登录设备'**
  String get homeSecurityLoginDeviceLabel;

  /// No description provided for @discover.
  ///
  /// In en, this message translates to:
  /// **'发现'**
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
  /// **'Activation code expired'**
  String get discoverInvalidActivationMessage;

  /// No description provided for @discoverActivationErrorToast.
  ///
  /// In en, this message translates to:
  /// **'Invalid activation code'**
  String get discoverActivationErrorToast;

  /// No description provided for @discoverBindDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Bind activation code'**
  String get discoverBindDialogTitle;

  /// No description provided for @discoverBindHint.
  ///
  /// In en, this message translates to:
  /// **'Enter activation code'**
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
  /// **'Change activation code'**
  String get discoverChangeCode;

  /// No description provided for @discoverUnbindCode.
  ///
  /// In en, this message translates to:
  /// **'Unbind activation code'**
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
  /// **'设置安全密码'**
  String get homeSafePasswordTitle;

  /// No description provided for @homeSafePasswordDescription.
  ///
  /// In en, this message translates to:
  /// **'为了您的账户安全，请设置安全密码'**
  String get homeSafePasswordDescription;

  /// No description provided for @homeSafePasswordSet.
  ///
  /// In en, this message translates to:
  /// **'设置'**
  String get homeSafePasswordSet;

  /// No description provided for @forgotActionBackToLogin.
  ///
  /// In en, this message translates to:
  /// **'返回登录'**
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
  /// **'账号'**
  String get forgotHintAccount;

  /// No description provided for @forgotHintSafePassword.
  ///
  /// In en, this message translates to:
  /// **'安全密码'**
  String get forgotHintSafePassword;

  /// No description provided for @forgotHintNewPassword.
  ///
  /// In en, this message translates to:
  /// **'新密码为8-20位,大小写字母与数字组合'**
  String get forgotHintNewPassword;

  /// No description provided for @forgotHintConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'确认新密码'**
  String get forgotHintConfirmPassword;

  /// No description provided for @forgotButtonReset.
  ///
  /// In en, this message translates to:
  /// **'重置密码'**
  String get forgotButtonReset;

  /// No description provided for @forgotSafePasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'*安全密码可用于新设备登录验证,重置登录密码。\n*请设置8位安全密码'**
  String get forgotSafePasswordRequired;

  /// No description provided for @forgotSafePasswordDigitsOnly.
  ///
  /// In en, this message translates to:
  /// **'*安全密码可用于新设备登录验证,重置登录密码。\n*安全密码为8位数字'**
  String get forgotSafePasswordDigitsOnly;

  /// No description provided for @forgotSafePasswordDigitsRule.
  ///
  /// In en, this message translates to:
  /// **'*安全密码可用于新设备登录验证,重置登录密码。\n*不可使用相同或者连续数字'**
  String get forgotSafePasswordDigitsRule;

  /// No description provided for @forgotConfirmRequired.
  ///
  /// In en, this message translates to:
  /// **'*请再次输入新密码'**
  String get forgotConfirmRequired;

  /// No description provided for @forgotConfirmMismatch.
  ///
  /// In en, this message translates to:
  /// **'*两次输入的新密码不一致'**
  String get forgotConfirmMismatch;

  /// No description provided for @forgotResetFailedPrefix.
  ///
  /// In en, this message translates to:
  /// **'重置失败：'**
  String get forgotResetFailedPrefix;

  /// No description provided for @loginErrorPrefix.
  ///
  /// In en, this message translates to:
  /// **'登录失败：'**
  String get loginErrorPrefix;

  /// No description provided for @loginResetSuccess.
  ///
  /// In en, this message translates to:
  /// **'密码重置成功，请使用新密码登录'**
  String get loginResetSuccess;

  /// No description provided for @loginResetUnsupported.
  ///
  /// In en, this message translates to:
  /// **'暂不支持重置密码，请联系管理员'**
  String get loginResetUnsupported;

  /// No description provided for @loginActionNoAccount.
  ///
  /// In en, this message translates to:
  /// **'还没账号？ 去注册'**
  String get loginActionNoAccount;

  /// No description provided for @loginHintAccount.
  ///
  /// In en, this message translates to:
  /// **'账号'**
  String get loginHintAccount;

  /// No description provided for @loginHintPassword.
  ///
  /// In en, this message translates to:
  /// **'密码'**
  String get loginHintPassword;

  /// No description provided for @loginRememberPassword.
  ///
  /// In en, this message translates to:
  /// **'记住密码'**
  String get loginRememberPassword;

  /// No description provided for @loginForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'忘记密码？'**
  String get loginForgotPassword;

  /// No description provided for @loginButtonText.
  ///
  /// In en, this message translates to:
  /// **'登录'**
  String get loginButtonText;

  /// No description provided for @loginVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'版本号：{version}'**
  String loginVersionLabel(String version);

  /// No description provided for @registerActionHasAccount.
  ///
  /// In en, this message translates to:
  /// **'已有账号？ 去登录'**
  String get registerActionHasAccount;

  /// No description provided for @registerHintAccount.
  ///
  /// In en, this message translates to:
  /// **'账号(6-20位)'**
  String get registerHintAccount;

  /// No description provided for @registerHintPassword.
  ///
  /// In en, this message translates to:
  /// **'密码(8-20位)'**
  String get registerHintPassword;

  /// No description provided for @registerHintConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'确认密码'**
  String get registerHintConfirmPassword;

  /// No description provided for @registerSafeNote.
  ///
  /// In en, this message translates to:
  /// **'安全密码可用于新设备登录验证,重置登录密码。'**
  String get registerSafeNote;

  /// No description provided for @registerHintSafePassword.
  ///
  /// In en, this message translates to:
  /// **'安全密码(8位数字)'**
  String get registerHintSafePassword;

  /// No description provided for @registerHintSafeConfirm.
  ///
  /// In en, this message translates to:
  /// **'确认安全密码'**
  String get registerHintSafeConfirm;

  /// No description provided for @registerNicknameHint.
  ///
  /// In en, this message translates to:
  /// **'昵称(你的微信昵称)'**
  String get registerNicknameHint;

  /// No description provided for @registerConfirmRequired.
  ///
  /// In en, this message translates to:
  /// **'*请再次输入密码'**
  String get registerConfirmRequired;

  /// No description provided for @registerConfirmMismatch.
  ///
  /// In en, this message translates to:
  /// **'*两次输入的密码不一致'**
  String get registerConfirmMismatch;

  /// No description provided for @registerSafeConfirmRequired.
  ///
  /// In en, this message translates to:
  /// **'*请再次输入安全密码'**
  String get registerSafeConfirmRequired;

  /// No description provided for @registerSafeConfirmMismatch.
  ///
  /// In en, this message translates to:
  /// **'*两次输入的安全密码不一致'**
  String get registerSafeConfirmMismatch;

  /// No description provided for @registerAgreementPrefix.
  ///
  /// In en, this message translates to:
  /// **'注册代表同意'**
  String get registerAgreementPrefix;

  /// No description provided for @registerAgreementLink.
  ///
  /// In en, this message translates to:
  /// **'《用户协议》'**
  String get registerAgreementLink;

  /// No description provided for @registerAgreementToast.
  ///
  /// In en, this message translates to:
  /// **'请先阅读并同意用户协议'**
  String get registerAgreementToast;

  /// No description provided for @registerButtonText.
  ///
  /// In en, this message translates to:
  /// **'注册'**
  String get registerButtonText;

  /// No description provided for @registerSuccess.
  ///
  /// In en, this message translates to:
  /// **'注册成功，请使用账号登录'**
  String get registerSuccess;

  /// No description provided for @registerErrorPrefix.
  ///
  /// In en, this message translates to:
  /// **'注册失败：'**
  String get registerErrorPrefix;

  /// No description provided for @verifyDeviceSendSuccessToast.
  ///
  /// In en, this message translates to:
  /// **'验证码已发送'**
  String get verifyDeviceSendSuccessToast;

  /// No description provided for @verifyDeviceCodeRequiredToast.
  ///
  /// In en, this message translates to:
  /// **'请输入6位验证码'**
  String get verifyDeviceCodeRequiredToast;

  /// No description provided for @verifyDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'原设备验证'**
  String get verifyDeviceTitle;

  /// No description provided for @verifyDeviceAccountTip.
  ///
  /// In en, this message translates to:
  /// **'账号 {account} 需要进行原设备验证。'**
  String verifyDeviceAccountTip(String account);

  /// No description provided for @verifyDeviceInstruction.
  ///
  /// In en, this message translates to:
  /// **'请输入发送到原设备的6位数字验证码。'**
  String get verifyDeviceInstruction;

  /// No description provided for @verifyDeviceResendWithCountdown.
  ///
  /// In en, this message translates to:
  /// **'重新发送({countdown})'**
  String verifyDeviceResendWithCountdown(int countdown);

  /// No description provided for @verifyDeviceResend.
  ///
  /// In en, this message translates to:
  /// **'重新发送'**
  String get verifyDeviceResend;

  /// No description provided for @verifyWayTitle.
  ///
  /// In en, this message translates to:
  /// **'选择验证方式'**
  String get verifyWayTitle;

  /// No description provided for @verifyWayLoginPrompt.
  ///
  /// In en, this message translates to:
  /// **'在新设备登录需要验证'**
  String get verifyWayLoginPrompt;

  /// No description provided for @verifyWaySecurityNote.
  ///
  /// In en, this message translates to:
  /// **'为了保障你的账号安全，需选择以下任一种方式进行验证'**
  String get verifyWaySecurityNote;

  /// No description provided for @verifyWayDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'向原设备发送验证码，输入后完成验证。'**
  String get verifyWayDeviceSubtitle;

  /// No description provided for @verifyWaySafePasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'输入设置好的8位安全密码完成验证。'**
  String get verifyWaySafePasswordSubtitle;

  /// No description provided for @authSubmitButton.
  ///
  /// In en, this message translates to:
  /// **'提交'**
  String get authSubmitButton;

  /// No description provided for @safePasswordVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'安全密码验证'**
  String get safePasswordVerifyTitle;

  /// No description provided for @safePasswordVerifyInstruction.
  ///
  /// In en, this message translates to:
  /// **'请输入绑定的8位数字安全密码完成验证。'**
  String get safePasswordVerifyInstruction;

  /// No description provided for @safePasswordFieldHint.
  ///
  /// In en, this message translates to:
  /// **'安全密码'**
  String get safePasswordFieldHint;

  /// No description provided for @safePasswordErrorRequired.
  ///
  /// In en, this message translates to:
  /// **'*请输入8位数字安全密码'**
  String get safePasswordErrorRequired;

  /// No description provided for @safePasswordErrorDigitsOnly.
  ///
  /// In en, this message translates to:
  /// **'*安全密码为8位数字'**
  String get safePasswordErrorDigitsOnly;

  /// No description provided for @safePasswordErrorRule.
  ///
  /// In en, this message translates to:
  /// **'*安全密码不可为相同或连续数字'**
  String get safePasswordErrorRule;

  /// No description provided for @verifyErrorUserNotExist.
  ///
  /// In en, this message translates to:
  /// **'用户不存在'**
  String get verifyErrorUserNotExist;

  /// No description provided for @verifyErrorPasswordIncorrect.
  ///
  /// In en, this message translates to:
  /// **'密码错误'**
  String get verifyErrorPasswordIncorrect;

  /// No description provided for @verifyErrorUntrustedDevice.
  ///
  /// In en, this message translates to:
  /// **'非信任设备'**
  String get verifyErrorUntrustedDevice;

  /// No description provided for @verifyErrorIllegalMethod.
  ///
  /// In en, this message translates to:
  /// **'验证方式非法'**
  String get verifyErrorIllegalMethod;

  /// No description provided for @verifyErrorCodeSent.
  ///
  /// In en, this message translates to:
  /// **'验证码发送成功'**
  String get verifyErrorCodeSent;

  /// No description provided for @verifyErrorCodeIncorrect.
  ///
  /// In en, this message translates to:
  /// **'验证码不正确'**
  String get verifyErrorCodeIncorrect;

  /// No description provided for @verifyErrorCodeFrequent.
  ///
  /// In en, this message translates to:
  /// **'验证码发送频繁，请稍后重试'**
  String get verifyErrorCodeFrequent;

  /// No description provided for @verifyErrorSafePasswordIncorrect.
  ///
  /// In en, this message translates to:
  /// **'安全密码不正确'**
  String get verifyErrorSafePasswordIncorrect;

  /// No description provided for @verifyErrorService.
  ///
  /// In en, this message translates to:
  /// **'服务异常，请稍后重试'**
  String get verifyErrorService;

  /// No description provided for @splashInitErrorDescription.
  ///
  /// In en, this message translates to:
  /// **'初始化失败，请检查配置'**
  String get splashInitErrorDescription;

  /// No description provided for @splashRetryButton.
  ///
  /// In en, this message translates to:
  /// **'重新尝试'**
  String get splashRetryButton;

  /// No description provided for @splashInitFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'IM 初始化失败'**
  String get splashInitFailedMessage;

  /// No description provided for @splashInitException.
  ///
  /// In en, this message translates to:
  /// **'IM 初始化异常：{error}'**
  String splashInitException(String error);

  /// No description provided for @loginVerificationIncomplete.
  ///
  /// In en, this message translates to:
  /// **'验证未完成'**
  String get loginVerificationIncomplete;

  /// No description provided for @loginInProgress.
  ///
  /// In en, this message translates to:
  /// **'正在登录...'**
  String get loginInProgress;

  /// No description provided for @loginForceDialogContent.
  ///
  /// In en, this message translates to:
  /// **'当前账号已在其他设备上登录。若不是本人操作，你的登录密码可能已经泄漏，请及时修改密码'**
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
  /// **'该账号类型禁止登录该客户端类型'**
  String get loginErrorAccountClientForbidden;

  /// No description provided for @loginErrorFallback.
  ///
  /// In en, this message translates to:
  /// **'登录失败({code})'**
  String loginErrorFallback(int code);

  /// No description provided for @resetPasswordLengthRule.
  ///
  /// In en, this message translates to:
  /// **'Password must be 8-20 characters and include letters and numbers.'**
  String get resetPasswordLengthRule;

  /// No description provided for @resetPasswordFormatRule.
  ///
  /// In en, this message translates to:
  /// **'Invalid password format. Use 8-20 characters with letters and numbers.'**
  String get resetPasswordFormatRule;

  /// No description provided for @commonServiceExceptionShort.
  ///
  /// In en, this message translates to:
  /// **'服务异常'**
  String get commonServiceExceptionShort;

  /// No description provided for @registerAccountLengthRule.
  ///
  /// In en, this message translates to:
  /// **'账号必须6-20位'**
  String get registerAccountLengthRule;

  /// No description provided for @registerAccountFormatRule.
  ///
  /// In en, this message translates to:
  /// **'账号格式不正确'**
  String get registerAccountFormatRule;

  /// No description provided for @registerAccountExists.
  ///
  /// In en, this message translates to:
  /// **'账号已存在'**
  String get registerAccountExists;

  /// No description provided for @registerPasswordLengthRule.
  ///
  /// In en, this message translates to:
  /// **'Password must be 8-20 characters and include letters and numbers.'**
  String get registerPasswordLengthRule;

  /// No description provided for @registerPasswordFormatRule.
  ///
  /// In en, this message translates to:
  /// **'Invalid password format. Use 8-20 characters with letters and numbers.'**
  String get registerPasswordFormatRule;

  /// No description provided for @registerSafePasswordDigitsRule.
  ///
  /// In en, this message translates to:
  /// **'安全密码必须是8位数字'**
  String get registerSafePasswordDigitsRule;

  /// No description provided for @registerSafePasswordDuplicateRule.
  ///
  /// In en, this message translates to:
  /// **'安全密码不能是相同数字'**
  String get registerSafePasswordDuplicateRule;

  /// No description provided for @registerSafePasswordSequenceRule.
  ///
  /// In en, this message translates to:
  /// **'安全密码不能是连续数字'**
  String get registerSafePasswordSequenceRule;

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
  /// **'Enter the 8-digit security password'**
  String get changePasswordSafeHint;

  /// No description provided for @changePasswordNewHint.
  ///
  /// In en, this message translates to:
  /// **'Enter new login password'**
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
  /// **'Enter current security password'**
  String get changeSafePasswordOldHint;

  /// No description provided for @changeSafePasswordOldRequired.
  ///
  /// In en, this message translates to:
  /// **'*Please enter the current security password'**
  String get changeSafePasswordOldRequired;

  /// No description provided for @changeSafePasswordNewHint.
  ///
  /// In en, this message translates to:
  /// **'Set a new security password'**
  String get changeSafePasswordNewHint;

  /// No description provided for @changeSafePasswordConfirmHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm the new security password'**
  String get changeSafePasswordConfirmHint;

  /// No description provided for @changeSafePasswordSuccess.
  ///
  /// In en, this message translates to:
  /// **'Security password updated successfully'**
  String get changeSafePasswordSuccess;

  /// No description provided for @changeSafePasswordOldIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Incorrect current security password'**
  String get changeSafePasswordOldIncorrect;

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
  /// **'查找云端聊天内容'**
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
  /// **'I accepted your friend request. Let\'s chat!'**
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
  /// **'Account: {account}\nNickname: {nickname}'**
  String homeTrayTooltip(String account, String nickname);

  /// No description provided for @homeWindowsTitleFallback.
  ///
  /// In en, this message translates to:
  /// **'Laicai IM'**
  String get homeWindowsTitleFallback;

  /// No description provided for @homeQuickAccountPanelLabel.
  ///
  /// In en, this message translates to:
  /// **'Quick account switch'**
  String get homeQuickAccountPanelLabel;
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
