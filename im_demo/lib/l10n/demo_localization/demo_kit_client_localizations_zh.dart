// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'demo_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class DemoKitClientLocalizationsZh extends DemoKitClientLocalizations {
  DemoKitClientLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'G   Y   I   N   C';

  @override
  String get yunxinName => 'G   Y   I   N   C';

  @override
  String get yunxinDesc => '真正稳定的IM 云服务';

  @override
  String get welcomeButton => '注册/登录';

  @override
  String get message => '消息';

  @override
  String get contact => '联系人';

  @override
  String get mine => '我的';

  @override
  String get conversation => '会话列表';

  @override
  String get dataIsLoading => '数据加载中...';

  @override
  String tabMineAccount(String account) {
    return '账号:$account';
  }

  @override
  String get mineCollect => '收藏';

  @override
  String get mineWallet => '钱包';

  @override
  String get walletMyBalance => '我的零钱';

  @override
  String get walletBalanceDetails => '零钱明细';

  @override
  String get walletTopUp => '充值';

  @override
  String get walletWithdraw => '提现';

  @override
  String get walletContactCustomerService => '请联系客服处理';

  @override
  String get walletDetailsPaused => '暂停开放';

  @override
  String get walletServiceProvider => '本服务由财付通提供';

  @override
  String get walletBalanceLogRetry => '重试';

  @override
  String walletBalanceLogMonthLabel(int year, int month) {
    return '$year年$month月';
  }

  @override
  String get walletBalanceLogTypeRecharge => '充值';

  @override
  String get walletBalanceLogTypeRedPacketSend => '发红包';

  @override
  String get walletBalanceLogTypeRedPacketGrab => '抢红包';

  @override
  String get walletBalanceLogTypeRedPacketRefund => '红包退款';

  @override
  String get walletBalanceLogTypeTransferSend => '转账';

  @override
  String get walletBalanceLogTypeTransferReceive => '转账收款';

  @override
  String get walletBalanceLogTypeTransferReject => '转账退还';

  @override
  String get walletBalanceLogTypeTransferRefund => '转账退款';

  @override
  String get walletBalanceLogTypeUnknown => '零钱明细';

  @override
  String get mineAbout => '关于G   Y   I   N   C';

  @override
  String get mineSetting => '设置';

  @override
  String get mineVersion => '版本号';

  @override
  String get mineProduct => '产品介绍';

  @override
  String get mineCheckUpdate => '检查更新';

  @override
  String get mineCheckUpdateLatest => '已是最新版本';

  @override
  String get mineCheckUpdateFailed => '检测失败，请稍后重试';

  @override
  String mineCheckUpdateFound(String version) {
    return '发现新版本 $version';
  }

  @override
  String get desktopUpdaterTitle => '发现新版本';

  @override
  String desktopUpdaterSubtitle(String appName, String version) {
    return '$appName $version 可用';
  }

  @override
  String desktopUpdaterDescription(String size) {
    return '新版本已准备好，预计下载 $size MB。';
  }

  @override
  String get desktopUpdaterRestart => '重启更新';

  @override
  String get desktopUpdaterRestartTitle => '确认重启？';

  @override
  String get desktopUpdaterRestartDesc => '需要重启以完成安装，未保存的内容将丢失，立即重启？';

  @override
  String get desktopUpdaterRestartLater => '稍后';

  @override
  String get desktopUpdaterRestartOk => '重启';

  @override
  String get desktopUpdaterSkip => '跳过此版本';

  @override
  String get desktopUpdaterDownload => '下载';

  @override
  String get userInfoTitle => '个人信息';

  @override
  String get userInfoAvatar => '头像';

  @override
  String get userInfoAccount => '账号';

  @override
  String get userInfoNickname => '昵称';

  @override
  String get userInfoSexual => '性别';

  @override
  String get userInfoBirthday => '生日';

  @override
  String get userInfoPhone => '手机';

  @override
  String get userInfoEmail => '邮箱';

  @override
  String get userInfoSign => '个性签名';

  @override
  String get userInfoAvatarUploadFailed => '头像上传失败';

  @override
  String get userInfoAvatarUpdateSuccess => '头像修改成功';

  @override
  String get userInfoSelectPhoto => '选择图片';

  @override
  String get userInfoSelectVideo => '选择视频';

  @override
  String get actionCopySuccess => '复制成功！';

  @override
  String get sexualMale => '男';

  @override
  String get sexualFemale => '女';

  @override
  String get sexualUnknown => '未知';

  @override
  String get userInfoComplete => '完成';

  @override
  String get requestFail => '操作失败';

  @override
  String get mineLogout => '退出登录';

  @override
  String get logoutDialogContent => '确认注销当前登录账号？';

  @override
  String get logoutDialogAgree => '是';

  @override
  String get logoutDialogDisagree => '否';

  @override
  String get settingNotify => '消息提醒';

  @override
  String get settingClearCache => '清理缓存';

  @override
  String get settingPlayMode => '听筒模式';

  @override
  String get settingFilterNotify => '过滤通知';

  @override
  String get settingFriendDeleteMode => '删除好友是否同步删除备注';

  @override
  String get settingMessageReadMode => '消息已读未读功能';

  @override
  String get settingNotifyInfo => '新消息通知';

  @override
  String get settingNotifyMode => '消息提醒方式';

  @override
  String get settingNotifyModeRing => '响铃模式';

  @override
  String get settingNotifyModeShake => '震动模式';

  @override
  String get settingNotifyPush => '推送设置';

  @override
  String get settingNotifyPushSync => 'PC/Web同步接收推送';

  @override
  String get settingNotifyPushDetail => '通知栏不显示消息详情';

  @override
  String get clearMessage => '清理所有聊天记录';

  @override
  String get clearSdkCache => '清理SDK文件缓存';

  @override
  String get clearMessageTips => '聊天记录已清理';

  @override
  String cacheSizeText(String size) {
    return '$size M';
  }

  @override
  String get notUsable => '功能暂未开放';

  @override
  String get settingFail => '设置失败';

  @override
  String get settingSuccess => '设置成功';

  @override
  String get customMessage => '[自定义消息]';

  @override
  String get localConversation => '本地会话';

  @override
  String get settingAndResetTips => '设置成功，重启后生效';

  @override
  String get swindleTips =>
      '仅用于体验云信IM 产品功能，请勿轻信汇款、中奖等涉及钱款的信息，勿轻易拨打陌生电话，谨防上当受骗。';

  @override
  String get aiStreamMode => 'AI数字人流式输出';

  @override
  String get language => '语言';

  @override
  String get languageChinese => '简体中文';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageVietnamese => 'Tiếng Việt';

  @override
  String get save => '保存';

  @override
  String get kickedOff => '您已被踢下线';

  @override
  String get commonConfirm => '确定';

  @override
  String get commonCancel => '取消';

  @override
  String get homeConversationStatusOnline => '消息(在线)';

  @override
  String get homeConversationStatusSynchronizing => '消息(同步中...)';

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
  String get dataStorageTitle => '数据与存储';

  @override
  String get dataStorageWifiSection => '使用WiFi时';

  @override
  String get dataStoragePowerSavingSection => '省电选项';

  @override
  String get dataStorageAutoDownloadMedia => '自动下载媒体';

  @override
  String get dataStoragePreloadMedia => '预加载媒体';

  @override
  String get dataStorageAutoPlayGif => '自动播放动态图';

  @override
  String get dataStorageAutoPlayVideo => '自动播放视频';

  @override
  String get dataStorageClearCacheTitle => '清空缓存';

  @override
  String get dataStorageClearCacheConfirm => '被清空的缓存文件将无法恢复，确认清空缓存吗？';

  @override
  String get dataStorageClearPersonalHistory => '清空个人聊天记录';

  @override
  String get dataStorageClearGroupHistory => '清空群组聊天记录';

  @override
  String get dataStorageClearAllHistory => '清空全部聊天记录';

  @override
  String get dataStorageConfirmClearPersonal => '被清空的聊天记录将无法恢复，确认清空所有个人聊天记录吗？';

  @override
  String get dataStorageConfirmClearGroup => '被清空的聊天记录将无法恢复，确认清空所有群组聊天记录吗？';

  @override
  String get dataStorageConfirmClearAll => '被清空的聊天记录将无法恢复，确认清空所有聊天记录吗？';

  @override
  String get dataStoragePersonalSuccess => '个人聊天记录已清空';

  @override
  String get dataStorageGroupSuccess => '群组聊天记录已清空';

  @override
  String get dataStorageAllSuccess => '全部聊天记录已清空';

  @override
  String get dataStorageCacheClearedToast => '缓存已清空';

  @override
  String get dataStorageCacheFailedToast => '清理缓存失败';

  @override
  String get dataStorageNoConversationToast => '暂无可清理的会话';

  @override
  String get dataStoragePartialFailureToast => '部分聊天记录清理失败，请稍后重试';

  @override
  String get discoverInvalidActivationMessage => '邀请码已失效';

  @override
  String get discoverActivationErrorToast => '邀请码错误';

  @override
  String get discoverBindDialogTitle => '绑定邀请码';

  @override
  String get discoverBindHint => '请输入邀请码';

  @override
  String get discoverDialogCancel => '取消';

  @override
  String get discoverDialogConfirm => '确定';

  @override
  String get discoverChangeCode => '更换邀请码';

  @override
  String get discoverUnbindCode => '解绑邀请码';

  @override
  String get discoverUnableToOpenTitle => '无法打开页面';

  @override
  String get discoverRetryButton => '重试';

  @override
  String get homeSafePasswordTitle => '设置安全密码';

  @override
  String get homeSafePasswordDescription => '为了您的账户安全，请设置安全密码';

  @override
  String get homeSafePasswordSet => '设置';

  @override
  String get forgotActionBackToLogin => '返回登录';

  @override
  String get notificationSoundTitle => '通知与声音';

  @override
  String get notificationSectionAppClosed => '应用未打开时';

  @override
  String get notificationSectionAppOpen => '应用打开时';

  @override
  String get notificationBackgroundC2C => '私聊消息通知';

  @override
  String get notificationBackgroundGroup => '群聊消息通知';

  @override
  String get notificationBackgroundGeneral => '消息通知';

  @override
  String get notificationBackgroundSound => '声音提醒';

  @override
  String get notificationForegroundC2C => '私聊消息';

  @override
  String get notificationForegroundGroup => '群聊消息';

  @override
  String get notificationForegroundGeneral => '消息通知';

  @override
  String get notificationForegroundSound => '声音提醒';

  @override
  String get notificationForegroundVibrate => '振动提醒';

  @override
  String get forgotHintAccount => '账号';

  @override
  String get forgotHintSafePassword => '安全密码(8位数字)';

  @override
  String get forgotHintNewPassword => '新密码为8-20位,字母与数字组合';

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
  String get loginAccountRule => '*账号为6-20位,字母与数字组合';

  @override
  String get loginPasswordRule => '*密码为8-20位,须包含字母与数字';

  @override
  String get newPasswordRule => '新密码格式不正确(必须包含字母与数字)';

  @override
  String get passwordSameAsAccountRule => '登录密码不能与部分账号相同';

  @override
  String get newPasswordSameAsAccountRule => '新密码不能与部分账号相同';

  @override
  String get accountContainsSafePasswordRule => '*账号不能包含安全密码';

  @override
  String get accountContainsLoginPasswordRule => '*账号不能包含登录密码';

  @override
  String get safePasswordLengthRule => '安全密码必须是8位数字';

  @override
  String get safePasswordSameAsAccountRule => '安全密码不能与部分账号相同';

  @override
  String get safePasswordSameAsLoginPasswordRule => '安全密码不能与登录密码相同';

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
  String get registerHintPassword => '密码(8-20位,字母与数字)';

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
  String get registerSuccess => '注册成功';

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
  String get safePasswordVerifyInstruction => '请输入绑定的8位安全密码完成验证。';

  @override
  String get safePasswordFieldHint => '安全密码(8位数字)';

  @override
  String get safePasswordErrorRequired => '*请输入8位安全密码';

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
  String get loginErrorClientTypeDisabled => '禁用客户端类型';

  @override
  String get loginErrorDeviceDisabled => '禁用设备';

  @override
  String get loginErrorIpDisabled => '禁用IP';

  @override
  String get loginErrorInternalIpRequired => '非内部IP';

  @override
  String get loginErrorAccountClientForbidden => '该账号类型禁止登录该客户端类型';

  @override
  String get loginErrorVersionDeprecated => '当前版本已停止使用,请更新!';

  @override
  String get loginErrorNonInternalDevice => '非内部设备';

  @override
  String get loginCopyDeviceId => '复制设备ID';

  @override
  String get loginCopyDeviceIdLoading => '正在复制设备ID...';

  @override
  String get loginDeviceIdCopied => '设备ID已复制';

  @override
  String loginErrorFallback(int code) {
    return '登录失败($code)';
  }

  @override
  String get resetPasswordLengthRule => '新密码必须8-20位';

  @override
  String get resetPasswordFormatRule => '新密码格式不正确(必须包含字母与数字)';

  @override
  String get forgotAccountNotExist => '账号不存在';

  @override
  String get forgotFeatureMaintenance => '该功能维护中!';

  @override
  String get commonServiceExceptionShort => '服务异常';

  @override
  String get registerAccountLengthRule => '账号必须6-20位';

  @override
  String get registerAccountFormatRule => '账号格式不正确(必须包含数字字母)';

  @override
  String get registerAccountExists => '账号已存在';

  @override
  String get registerPasswordLengthRule => '登录密码必须8-20位';

  @override
  String get registerPasswordFormatRule => '登录密码格式不正确(必须包含字母与数字)';

  @override
  String get registerSafePasswordLengthRule => '安全密码必须是8位数字';

  @override
  String get registerSafePasswordFormatRule => '安全密码必须是8位数字';

  @override
  String get registerSafePasswordDigitsRule => '安全密码必须是8位数字';

  @override
  String get registerSafePasswordDuplicateRule => '安全密码不能是相同数字';

  @override
  String get registerSafePasswordSequenceRule => '安全密码不能是连续数字';

  @override
  String get registerNicknameLengthRule => '昵称必须1-64个字符内';

  @override
  String get registerInviteCodeFormatRule => '邀请码无效';

  @override
  String get deviceManagementTitle => '设备管理';

  @override
  String get deviceKickDialogTitle => '确认操作';

  @override
  String get deviceKickDialogContent => '确定要将该设备踢下线吗？';

  @override
  String get deviceKickSuccess => '已踢下线';

  @override
  String get deviceReloadButton => '重新加载';

  @override
  String get deviceEmptyMessage => '暂无在线设备';

  @override
  String get deviceCurrentTag => '当前设备';

  @override
  String get deviceKickAction => '踢下线';

  @override
  String get deviceInfoDeviceId => '设备ID：';

  @override
  String get deviceInfoOsVersion => '系统版本：';

  @override
  String get deviceInfoIpAddress => 'IP地址：';

  @override
  String get deviceInfoLoginTime => '登录时间：';

  @override
  String get deviceTypeAndroid => 'Android 设备';

  @override
  String get deviceTypeIOS => 'iOS 设备';

  @override
  String get deviceTypePC => 'Windows 客户端';

  @override
  String get deviceTypeMac => 'Mac 客户端';

  @override
  String get deviceTypeWeb => 'Web 客户端';

  @override
  String get deviceTypeRest => 'REST 接入';

  @override
  String get deviceTypeHarmony => 'Harmony 设备';

  @override
  String get deviceTypeWinPhone => 'WinPhone 设备';

  @override
  String get deviceTypeUnknown => '未知设备';

  @override
  String get changePasswordTitle => '修改登录密码';

  @override
  String get changePasswordInstruction => '为了保证账号安全，请验证后设置新密码';

  @override
  String get changePasswordOldHint => '请输入当前密码';

  @override
  String get changePasswordSafeHint => '请输入8位安全密码';

  @override
  String get changePasswordNewHint => '新密码(8-20位,字母与数字)';

  @override
  String get changePasswordConfirmHint => '确认新登录密码';

  @override
  String get changePasswordSubmit => '确认修改';

  @override
  String get changePasswordSuccess => '密码修改成功，请重新登录！';

  @override
  String get changePasswordOldIncorrect => '旧密码不正确';

  @override
  String get changeSafePasswordTitle => '修改安全密码';

  @override
  String get changeSafePasswordOldHint => '旧安全密码';

  @override
  String get changeSafePasswordOldRequired => '*请输入旧安全密码';

  @override
  String get changeSafePasswordNewHint => '新安全密码(8位数字)';

  @override
  String get changeSafePasswordConfirmHint => '确认新安全密码(8位数字)';

  @override
  String get changeSafePasswordSuccess => '安全密码修改成功';

  @override
  String get changeSafePasswordOldIncorrect => '旧密码不正确';

  @override
  String get changeSafePasswordLengthRule => '新密码必须是8位数字';

  @override
  String get changeSafePasswordDuplicateRule => '新密码不能是相同数字';

  @override
  String get changeSafePasswordSequenceRule => '新密码不能是连续数字';

  @override
  String get changeSafePasswordFormatRule => '新密码格式不正确(必须包含字母与数字)';

  @override
  String get changeSafePasswordSameAsLoginPasswordRule => '新密码不能与登录密码相同';

  @override
  String get changeSafePasswordNewSameAsOld => '*新安全密码不能与旧安全密码相同';

  @override
  String get securitySettingsTitle => '安全设置';

  @override
  String get securitySettingsLoginPassword => '登录密码';

  @override
  String get securitySettingsChangeLoginPassword => '修改登录密码';

  @override
  String get securitySettingsSafePassword => '安全密码';

  @override
  String get securitySettingsChangeSafePassword => '修改安全密码';

  @override
  String get securitySettingsDeviceManagement => '在线设备管理';

  @override
  String get teamAnnouncementTitle => '群公告';

  @override
  String get teamAnnouncementUpdateFailed => '群公告更新失败';

  @override
  String get teamAnnouncementUpdated => '群公告已更新';

  @override
  String get teamAnnouncementEdit => '编辑';

  @override
  String get teamAnnouncementEmpty => '暂无群公告';

  @override
  String teamSettingTeamId(String teamId) {
    return '群号: $teamId';
  }

  @override
  String get teamSettingMemberLimitReached => '群组人数已达上限';

  @override
  String get teamSettingTransferOwnerOnlyOwner => '仅群主可以转让群主';

  @override
  String get teamSettingSelectMember => '请选择成员';

  @override
  String get teamSettingTransferSelf => '不能转让给自己';

  @override
  String get teamSettingTransferTitle => '转让群主';

  @override
  String teamSettingTransferConfirm(String name) {
    return '确定将群主转让给 $name 吗？';
  }

  @override
  String get teamSettingTransferSuccess => '已转让群主';

  @override
  String get teamSettingTransferFailed => '群主转让失败';

  @override
  String get teamSettingMuteNotifications => '消息免打扰';

  @override
  String get teamSettingPinChat => '置顶聊天';

  @override
  String get teamSettingSearchHistory => '查找聊天内容';

  @override
  String get teamSettingSearchCloudHistory => '查找云端聊天内容';

  @override
  String get teamSettingMyNickname => '我的群昵称';

  @override
  String get teamSettingAddMember => '添加群成员';

  @override
  String get teamSettingRemoveMember => '移除群成员';

  @override
  String get teamSettingNoOwnerOrManager => '暂无群主或管理员';

  @override
  String get teamSettingsNormalMembersTitle => '群成员';

  @override
  String teamSettingMembersTitle(int count, int limit) {
    return '群成员 ($count/$limit)';
  }

  @override
  String get teamSettingClearChat => '清除聊天记录';

  @override
  String get teamSettingClearChatConfirm => '确定要清除当前群的聊天记录吗？';

  @override
  String get teamSettingClearChatFailed => '清除聊天记录失败';

  @override
  String get teamSettingChatCleared => '聊天记录已清除';

  @override
  String get teamSettingEditButton => '编辑';

  @override
  String get teamSettingRoleOwner => '群主';

  @override
  String get teamSettingRoleManager => '管理员';

  @override
  String get enterpriseAuthTitle => '企业认证';

  @override
  String get enterpriseAuthShortNameHint => '请输入企业简称';

  @override
  String get enterpriseAuthRealNameHint => '请输入实名';

  @override
  String get enterpriseAuthShortNameLabel => '企业简称';

  @override
  String get enterpriseAuthRealNameLabel => '实名';

  @override
  String get enterpriseAuthCodeLabel => '编号';

  @override
  String get enterpriseAuthSave => '保存';

  @override
  String get otherSettingsTitle => '其他设置';

  @override
  String get otherSettingsChatSection => '聊天';

  @override
  String get otherSettingsShowMessageTime => '显示每条消息时间';

  @override
  String get otherSettingsAutoTranslate => '自动翻译消息';

  @override
  String get otherSettingsUploadLogs => '上传日志';

  @override
  String get switchAccountRemoveTitle => '移除账号';

  @override
  String get switchAccountRemoveConfirm => '确认要清除此账号吗？';

  @override
  String get conversationPin => '置顶聊天';

  @override
  String get conversationUnpin => '取消置顶';

  @override
  String get conversationReorderPins => '整理置顶';

  @override
  String get conversationEditRemark => '修改备注';

  @override
  String get conversationRemarkInputHint => '请输入备注';

  @override
  String get conversationMute => '消息免打扰';

  @override
  String get conversationUnmute => '取消免打扰';

  @override
  String get conversationMuteEnabled => '已开启消息免打扰';

  @override
  String get conversationMuteDisabled => '已关闭消息免打扰';

  @override
  String get conversationMuteFailed => '设置失败，请稍后重试';

  @override
  String get networkUnavailableToast => '当前网络不可用';

  @override
  String get remarkCleared => '备注已清除';

  @override
  String get remarkUpdated => '备注修改成功';

  @override
  String remarkUpdateFailedWithCode(Object code) {
    return '修改失败 ($code)';
  }

  @override
  String get conversationDeleteConfirm => '确认删除消息？';

  @override
  String get conversationPlaceholderSelect => '请选择一个会话开始聊天';

  @override
  String get switchAccountAdd => '添加账号';

  @override
  String get switchAccountEmpty => '暂无可切换账号';

  @override
  String get switchAccountTapAvatar => '轻触头像以切换账号';

  @override
  String get switchAccountCurrent => '当前使用';

  @override
  String get switchAccountSwitching => '切换中...';

  @override
  String get switchAccountClear => '清除';

  @override
  String get notificationMessageTypeText => '文本';

  @override
  String get notificationMessageTypeImage => '图片';

  @override
  String get notificationMessageTypeVideo => '视频';

  @override
  String get notificationMessageTypeAudio => '语音';

  @override
  String get notificationMessageTypeLocation => '位置';

  @override
  String get notificationMessageTypeFile => '文件';

  @override
  String get notificationMessageTypeCustom => '自定义消息';

  @override
  String get notificationMessageTypeNotification => '通知消息';

  @override
  String get notificationMessageTypeTip => '提示消息';

  @override
  String get notificationMessageTypeUnknown => '消息';

  @override
  String get changePasswordVerifyWithCurrent => '使用当前密码验证';

  @override
  String get changePasswordVerifyWithSafe => '使用安全密码验证';

  @override
  String get securityCodeHintSixDigits => '请输入6位验证码';

  @override
  String get securityGetCode => '获取验证码';

  @override
  String get securityClipboardNotSixDigits => '剪贴板内容不是6位数字';

  @override
  String get securityCodeHint => '请输入验证码';

  @override
  String get commonPaste => '粘贴';

  @override
  String contactNicknameLabel(String nickname) {
    return '昵称: $nickname';
  }

  @override
  String get contactRequestAddFriend => '请求添加好友';

  @override
  String get contactDirectAddFriend => '直接添加好友';

  @override
  String get contactSourceWecom => '企业微信';

  @override
  String get contactCertificateInfo => '证照信息';

  @override
  String get contactEnterpriseInfo => '企业信息';

  @override
  String get contactFrom => '来自';

  @override
  String get contactEnterprise => '企业';

  @override
  String get contactCertification => '认证';

  @override
  String get contactRealName => '实名';

  @override
  String get contactComment => '备注名';

  @override
  String get contactSave => '保存';

  @override
  String get contactNoConversation => '暂无会话';

  @override
  String contactDeleteSpecificFriend(String name) {
    return '删除好友 $name?';
  }

  @override
  String get contactDelete => '删除';

  @override
  String get contactFriendRequestSent => '好友请求已发送';

  @override
  String get contactAddFriendSuccess => '添加好友成功';

  @override
  String get verifyAgreeMessageText => '我们已经是好友了,现在开始聊天吧~';

  @override
  String get contactNoPermissionAddFriend => '无权限添加好友';

  @override
  String get contactServiceException => '服务异常';

  @override
  String get contactNoChatHistory => '暂无聊天记录';

  @override
  String get contactClearHistorySuccess => '已清空聊天记录';

  @override
  String get contactClearHistoryFailed => '清空聊天记录失败';

  @override
  String get contactClearHistoryTitle => '清空聊天记录';

  @override
  String get contactClearHistoryContent => '确定清空与该联系人的聊天记录？';

  @override
  String get contactConfirm => '确定';

  @override
  String get contactCancel => '取消';

  @override
  String get contactFindChatContent => '查找聊天内容';

  @override
  String get contactDoNotDisturb => '消息免打扰';

  @override
  String get contactStickConversation => '置顶聊天';

  @override
  String get contactBlockUser => '加入黑名单';

  @override
  String get contactClearChatHistory => '清空聊天记录';

  @override
  String get contactDeleteFriendAction => '删除好友';

  @override
  String get contactBlacklistNotice => '已将对方加入黑名单，无法收发消息';

  @override
  String get contactProfileEdit => '编辑';

  @override
  String get contactNickname => '昵称';

  @override
  String get contactAddFriend => '添加好友';

  @override
  String get contactSendMessage => '发消息';

  @override
  String contactIdLabel(String id) {
    return 'ID: $id';
  }

  @override
  String get searchHint => '搜索';

  @override
  String get loginFailed => '登录失败';

  @override
  String homeTrayTooltip(
      String service, String account, String remark, String nickname) {
    return '服务器:  $service\n账号:  $account\n备注:  $remark\n昵称:  $nickname';
  }

  @override
  String get trayMenuShow => '显示应用';

  @override
  String get trayMenuExit => '退出';

  @override
  String get errorUnknown => '未知错误';

  @override
  String get homeWindowsTitleFallback => 'G   Y   I   N   C';

  @override
  String get homeQuickAccountPanelLabel => '账号快捷管理';

  @override
  String get quickAccountEmptyTitle => '暂未添加任何账号';

  @override
  String get quickAccountEmptySubtitle => '登录后会自动记录，或点击右上角加号快速添加。';

  @override
  String get quickAccountRefresh => '刷新';

  @override
  String get quickAccountAddGroup => '添加分组';

  @override
  String get quickAccountAddAccount => '添加账号';

  @override
  String get quickAccountUnnamedGroup => '未命名分组';

  @override
  String get quickAccountUnnamed => '未命名';

  @override
  String get quickAccountEditGroup => '编辑分组';

  @override
  String get quickAccountCurrentTag => '当前';

  @override
  String get quickAccountRefreshFailed => '刷新失败，请稍后重试';

  @override
  String get quickAccountSwitchFailed => '切换失败，请重试';

  @override
  String get quickAccountRemarkTitle => '设置备注';

  @override
  String get quickAccountRemarkHint => '输入账号备注';

  @override
  String quickAccountRemoveAccountConfirm(String name) {
    return '确定要从列表中移除 $name 吗？';
  }

  @override
  String get quickAccountNewGroupTitle => '新建分组';

  @override
  String get quickAccountRenameGroupTitle => '重命名分组';

  @override
  String get quickAccountGroupNameHint => '输入分组名称';

  @override
  String get quickAccountDeleteGroupTitle => '删除分组';

  @override
  String get quickAccountDeleteGroupConfirm => '确认删除分组？';

  @override
  String get quickAccountMenuRenameGroup => '重命名分组';

  @override
  String get quickAccountMenuDeleteGroup => '删除分组';

  @override
  String get quickAccountMenuRemoveFromGroup => '移出分组';

  @override
  String quickAccountMenuMoveTo(String name) {
    return '移动到 $name';
  }

  @override
  String get languageFollowSystem => '跟随系统';

  @override
  String get serviceButtonLabel => '请选择服务器';

  @override
  String get serviceListTitle => '服务器设置';

  @override
  String get serviceListEmpty => '暂无服务器';

  @override
  String get serviceUnnamed => '未命名服务器';

  @override
  String serviceIdLabel(String id) {
    return 'ID：$id';
  }

  @override
  String get serviceCurrentTag => '默认';

  @override
  String serviceRemarkValue(String value) {
    return '备注：$value';
  }

  @override
  String get serviceEditTitle => '服务器编辑';

  @override
  String get serviceRemarkLabel => '备注';

  @override
  String get serviceRemarkHint => '请输入备注';

  @override
  String get serviceServiceIdLabel => '服务器ID';

  @override
  String get serviceServiceIdHint => '请输入服务器ID';

  @override
  String get serviceSetDefault => '设为默认';

  @override
  String get serviceSave => '保存';

  @override
  String get serviceDelete => '删除';

  @override
  String get serviceDeleteConfirm => '确认删除该服务器？';

  @override
  String get serviceToastRemarkRequired => '请填写备注';

  @override
  String get serviceToastIdRequired => '请填写服务器ID';

  @override
  String get serviceRestartTitle => '需要重启';

  @override
  String get serviceRestartContent => '服务已切换，需要重启应用以生效，是否立即重启？';

  @override
  String get serviceRestartLater => '暂不';

  @override
  String get serviceRestartNow => '立即重启';

  @override
  String get desktopSettingsCleanAccountsData => '清除所有账号(保留数据)';

  @override
  String get desktopSettingsCleanMediaMessage => '清除所有多媒体消息';

  @override
  String get desktopSettingsCleanAllData => '清除所有信息';

  @override
  String get desktopSettingsCleanAccountsDataConfirm => '确定要清除账号缓存吗？';

  @override
  String get desktopSettingsCleanAccountsDataSuccess => '清除账号缓存成功';

  @override
  String get desktopSettingsCleanAccountsDataFailed => '清除账号缓存失败';

  @override
  String get desktopSettingsCleanMediaMessageConfirm => '确定要清除媒体消息吗？';

  @override
  String get desktopSettingsCleanMediaMessageSuccess => '清除媒体消息成功';

  @override
  String get desktopSettingsCleanMediaMessageFailed => '清除媒体消息失败';

  @override
  String get desktopSettingsCleanAllDataConfirm => '确定要清除所有数据吗？';

  @override
  String get desktopSettingsCleanAllDataSuccess => '清除所有数据成功';

  @override
  String get desktopSettingsCleanAllDataFailed => '清除所有数据失败';

  @override
  String get cancel => '取消';

  @override
  String get ok => '确定';

  @override
  String get notificationMessageTypeSticker => '[贴纸表情]';

  @override
  String get notificationMessageTypeUserCard => '[名片]';

  @override
  String get desktopSettingOpenLogDirectory => '打开日志目录';

  @override
  String get pleaseAddSeverDialogContent => '请添加服务器';

  @override
  String get serverLocale => '推送语言';

  @override
  String get logUploadSuccess => '上传成功,日志链接已生成,返回聊天窗口粘贴发送给客服!';

  @override
  String get servicePushLanguage => '语言';

  @override
  String get teamMuteAdmin => '-以下消息仍通知';

  @override
  String get teamMuteAdminSubTitle => '@我 @所有人 群主管理员消息';

  @override
  String get teamMessageHistory => '历史聊天记录';

  @override
  String get discoverRetryWithProxy => '使用VIP线路重试';

  @override
  String get registerInviteCode => '邀请码';

  @override
  String get registerInviteCodeRule => '*邀请码为6-20位,字母与数字组合';
}
