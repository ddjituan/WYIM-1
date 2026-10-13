// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:laicai_chat/l10n/S.dart';
// import 'package:laicai_chat/src/home/widgets/in_app_notification.dart';
import 'package:laicai_chat/src/auth/auto_login_storage.dart';
import 'package:laicai_chat/src/auth/login_failure_silencer.dart';
import 'package:laicai_chat/desktop/desktop_navigation.dart';
import 'package:laicai_chat/src/home/notification_sound_player.dart';
import 'package:laicai_chat/src/home/notification_vibrator.dart';
import 'package:laicai_chat/src/discover/discover_page.dart';
import 'package:laicai_chat/src/home/splash_page.dart';
import 'package:laicai_chat/src/mine/mine_page.dart';
import 'package:laicai_chat/src/mine/wallet_page.dart';
import 'package:laicai_chat/src/mine/security/change_password_verify_select.dart';
import 'package:laicai_chat/src/mine/security/security_change_password_page.dart';
import 'package:laicai_chat/src/notifications/local_notification_service.dart';
import 'package:laicai_chat/src/notifications/notification_and_sound_settings.dart';
import 'package:laicai_chat/src/notifications/message_notification_helper.dart';
import 'package:laicai_chat/src/mine/service/service_repository.dart';
import 'package:laicai_chat/src/mine/switch_account/quick_account_storage.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/repo/contact_repo.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_contactkit_ui/page/contact_page.dart';
import 'package:nim_chatkit/repo/conversation_repo.dart';
import 'package:nim_contactkit_ui/l10n/S.dart' as ContactKitS;
import 'package:nim_conversationkit_ui/conversation_kit_client.dart';
import 'package:nim_conversationkit_ui/page/conversation_page.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
import 'package:nim_chatkit_ui/helper/desktop_layout_preferences.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/view/input/actions.dart';
import 'package:nim_core_v2_platform_interface/nim_core_v2_platform_interface.dart';
import 'package:netease_common_ui/base/default_language.dart';
import 'package:laicai_chat/src/contact/contact_local_history_page.dart';
import 'package:laicai_chat/src/team/team_local_history_page.dart';

import 'widgets/conversation_search_stub.dart';
import 'package:laicai_chat/desktop/desktop_conversation_page.dart';
import 'package:laicai_chat/desktop/quick_switch/desktop_quick_account_panel.dart';
import 'package:laicai_chat/desktop/desktop_window_state_store.dart';
import 'package:laicai_chat/desktop/native_toast.dart';
import 'package:laicai_chat/desktop/windows_toolbar.dart';

const channelName = "com.xiaoshuozhuanke.chat/channel";
const pushMethodName = "pushMessage";

class _UserListFetchCacheEntry {
  _UserListFetchCacheEntry(this.future, this.expireAtMillis);

  final Future<NIMResult<List<NIMUserInfo>>> future;
  final int expireAtMillis;
}

class HomePage extends StatefulWidget {
  final int pageIndex;

  const HomePage({Key? key, this.pageIndex = 0}) : super(key: key);

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage>
    with WidgetsBindingObserver
    implements DesktopChatNavigator {
  static const int _discoverTabIndex = 2;
  static const int _mineTabIndex = 3;
  static const Duration _windowsEscPopDebounce = Duration(milliseconds: 350);

  GlobalKey<DesktopConversationPageState> _desktopConversationKey =
      GlobalKey<DesktopConversationPageState>();

  /// 当前选择下标
  int currentIndex = 0;

  int chatUnreadCount = 0;
  int contactUnreadCount = 0;

  int teamActionsUnreadCount = 0;

  bool? _badgeSupported;

  bool get _isDesktop =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  final IMLoginService _loginService = getIt<IMLoginService>();
  NIMUserInfo? _userInfo;
  StreamSubscription? _onDataSyncSubscription;
  StreamSubscription? _onUserProfileChangedSubscription;

  final GlobalKey<DiscoverPageState> _discoverPageKey =
      GlobalKey<DiscoverPageState>();

  StreamSubscription<List<NIMMessage>>? _messageSubscription;
  StreamSubscription<int>? _contactUnreadSubscription;
  StreamSubscription<NIMFriendAddApplication>? _friendAddApplicationSubscription;
  StreamSubscription<NIMTeamJoinActionInfo>? _teamJoinActionSubscription;
  StreamSubscription<int>? _teamUnreadSubscription;
  StreamSubscription<MessageNotificationPayload>?
      _localNotificationSubscription;

  StreamSubscription<NIMKickedOfflineDetail>? _onKickedOfflineSubscription;
  StreamSubscription<NIMLoginStatus>? _onLoginStatusSubscription;
  StreamSubscription<NIMError>? _onLoginFailedSubscription;
  StreamSubscription? _onTeamJoinedSubscription;
  // ignore: unused_field
  bool _isShowingKickedDialog = false;

  static const int _userListFetchTtlMs = 5000;

  static final Map<String, _UserListFetchCacheEntry> _userListFetchCache = {};

  static Future<NIMResult<List<NIMUserInfo>>> _getUserListDedup(
    List<String> accountIds,
  ) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final normalized = accountIds.toSet().toList()..sort();
    final key = normalized.join(',');
    final cached = _userListFetchCache[key];
    if (cached != null && cached.expireAtMillis > now) {
      LogUtils.instance.w(
        'UserListDedup',
        'hit count=${normalized.length} accounts=$key',
      );
      return cached.future;
    }

    final future = NimCore.instance.userService.getUserList(normalized);
    LogUtils.instance.w(
      'UserListDedup',
      'miss count=${normalized.length} accounts=$key',
    );
    _userListFetchCache[key] = _UserListFetchCacheEntry(
      future,
      now + _userListFetchTtlMs,
    );

    future.whenComplete(() {
      final entry = _userListFetchCache[key];
      if (entry != null && entry.future == future) {
        _userListFetchCache.remove(key);
      }
    });

    return future;
  }

  bool _isSecurityDialogVisible = false;

  bool _showQuickAccountPanel = true;
  final DesktopLayoutPreferences _desktopLayoutPreferences =
      DesktopLayoutPreferences.instance;

  bool _isAppForeground = true;
  DateTime? _lastMessageFeedbackAt;
  DateTime? _lastWindowsEscPopAt;
  static const Duration _messageFeedbackInterval = Duration(seconds: 1);

  bool _canTriggerMessageFeedback() {
    final now = DateTime.now();
    if (_lastMessageFeedbackAt == null ||
        now.difference(_lastMessageFeedbackAt!) >= _messageFeedbackInterval) {
      _lastMessageFeedbackAt = now;
      return true;
    }
    return false;
  }

  void _handleConversationUnreadChanged(int unreadCount) {
    if (!mounted) {
      chatUnreadCount = unreadCount;
      _updateAppBadge();
      return;
    }
    setState(() {
      chatUnreadCount = unreadCount;
    });
    _updateAppBadge();
  }

  void _updateAppBadge() {
    if (!(Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
      return;
    }
    final totalUnread =
        chatUnreadCount + contactUnreadCount + teamActionsUnreadCount;
    final sanitizedUnread = totalUnread < 0 ? 0 : totalUnread;
    unawaited(_applyAppBadge(sanitizedUnread));
  }

  Future<void> _applyAppBadge(int totalUnread) async {
    try {
      _badgeSupported ??= await AppBadgePlus.isSupported();
      if (_badgeSupported != true) {
        return;
      }
      await AppBadgePlus.updateBadge(totalUnread);
    } catch (error) {
      Alog.w(tag: 'HomePage', content: 'Failed to update app badge: $error');
    }
  }

  initUnread() {
    Alog.i(tag: 'HomePage', content: 'initUnread start');
    ConversationRepo.getMsgUnreadCount().then((value) {
      Alog.i(
        tag: 'HomePage',
        content: 'getMsgUnreadCount result: ${value.code}',
      );
      if (value.isSuccess && value.data != null) {
        if (!mounted) {
          chatUnreadCount = value.data!;
        } else {
          setState(() {
            chatUnreadCount = value.data!;
          });
        }
        _updateAppBadge();
      }
    });
    unawaited(ContactRepo.getAddApplicationUnreadCount());
    unawaited(TeamRepo.getTeamActionsUnreadCount());
    _contactUnreadSubscription =
        ContactRepo.addApplicationUnreadCountNotifier.listen((count) {
      _applyContactUnreadCountFromNotifier(count);
    });
    _friendAddApplicationSubscription =
        ContactRepo.registerFriendAddApplicationObserver().listen((event) {
      if (_isIncomingFriendApplication(event)) {
        _incrementContactUnreadCount();
        unawaited(_syncFriendApplicationUnreadCountFromServer());
      }
      if (_shouldNotifyFriendApplication(event)) {
        unawaited(_triggerGeneralAlertFeedback());
      }
    });
    _teamJoinActionSubscription =
        NimCore.instance.teamService.onReceiveTeamJoinActionInfo.listen((_) {
      unawaited(_triggerGeneralAlertFeedback());
      unawaited(TeamRepo.getTeamActionsUnreadCount());
    });
    _teamUnreadSubscription = TeamRepo.teamActionsUnreadCountNotifier.listen((
      count,
    ) {
      if (!mounted) {
        teamActionsUnreadCount = count;
      } else {
        setState(() {
          teamActionsUnreadCount = count;
        });
      }
      _updateAppBadge();
    });
  }

  bool _isIncomingFriendApplication(NIMFriendAddApplication event) {
    final accountId = IMKitClient.account();
    if (accountId == null || accountId.isEmpty) {
      return false;
    }
    if (event.recipientAccountId != accountId) {
      return false;
    }
    if (event.status ==
            NIMFriendAddApplicationStatus
                .nimFriendAddApplicationStatusDirectAdd &&
        event.applicantAccountId == accountId) {
      return false;
    }
    return true;
  }

  bool _shouldNotifyFriendApplication(NIMFriendAddApplication event) {
    return _isIncomingFriendApplication(event) &&
        !ContactRepo.isVerifyPageOpen;
  }

  void _incrementContactUnreadCount() {
    if (!mounted) {
      contactUnreadCount++;
    } else {
      setState(() {
        contactUnreadCount++;
      });
    }
    _updateAppBadge();
  }

  void _applyContactUnreadCountFromNotifier(int count) {
    if (count != 0 && count < contactUnreadCount) {
      return;
    }
    if (!mounted) {
      contactUnreadCount = count;
    } else {
      setState(() {
        contactUnreadCount = count;
      });
    }
    _updateAppBadge();
  }

  Future<void> _syncFriendApplicationUnreadCountFromServer() async {
    await Future.delayed(const Duration(milliseconds: 500));
    await ContactRepo.getAddApplicationUnreadCount();
  }

  Future<void> _triggerGeneralAlertFeedback() async {
    if (!_canTriggerMessageFeedback()) {
      return;
    }
    final config = await NotificationAndSoundSettingsStore.load();
    final shouldPlaySound = _isAppForeground
        ? _shouldPlayGeneralForegroundAlert(config)
        : _shouldPlayGeneralBackgroundAlert(config);
    final shouldVibrate =
        _isAppForeground && _shouldPlayGeneralForegroundVibrate(config);
    if (shouldPlaySound) {
      await NotificationSoundPlayer.instance.playAlertSound();
    }
    if (shouldVibrate) {
      NotificationVibrator.instance.vibrate();
    }
  }

  bool _shouldPlayGeneralForegroundAlert(NotificationAndSoundConfig config) {
    return config.foregroundNotification && config.foregroundSound;
  }

  bool _shouldPlayGeneralBackgroundAlert(NotificationAndSoundConfig config) {
    return config.backgroundNotification && config.backgroundSound;
  }

  bool _shouldPlayGeneralForegroundVibrate(NotificationAndSoundConfig config) {
    return config.foregroundNotification && config.foregroundVibrate;
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    if (call.method == pushMethodName && call.arguments is Map) {
      _dispatchMessage(call.arguments);
    }
  }

  ///解析从Native端传递过来的消息，并分发
  void _handleMessageFromNative() {
    Alog.i(tag: 'HomePage', content: '_handleMessageFromNative start');
    const channel = MethodChannel(channelName);

    //注册回调，用于页面没有被销毁的时候的回调监听
    channel.setMethodCallHandler((call) => _handleMethodCall(call));

    //方法调用，用于页面被销毁时候的情况
    channel.invokeMapMethod<String, dynamic>(pushMethodName).then((value) {
      Alog.d(tag: 'HomePage', content: "Message from Native is = $value}");
      _dispatchMessage(value);
    });
  }

  //分发消息，跳转到聊天页面
  void _dispatchMessage(Map? params) {
    var sessionType = params?['sessionType'] as String?;
    var sessionId = params?['sessionId'] as String?;
    if (sessionType?.isNotEmpty == true && sessionId?.isNotEmpty == true) {
      final conversationType = _mapSessionTypeToConversationType(
        sessionType ?? '',
      );
      if (_isDesktop) {
        unawaited(
          DesktopNavigatorRegistry.instance.navigateToChat(
            userID:
                conversationType == NIMConversationType.p2p ? sessionId : null,
            groupID: (conversationType == NIMConversationType.team ||
                    conversationType == NIMConversationType.superTeam)
                ? sessionId
                : null,
            conversationId: conversationType == null ? sessionId : null,
            conversationType: conversationType,
          ),
        );
        return;
      }
      if (conversationType == NIMConversationType.team ||
          conversationType == NIMConversationType.superTeam) {
        goToTeamChat(context, sessionId!);
        return;
      }
      goToP2pChat(context, sessionId!);
    }
  }

  NIMConversationType? _mapSessionTypeToConversationType(String sessionType) {
    final normalized = sessionType.trim().toLowerCase();
    switch (normalized) {
      case 'p2p':
        return NIMConversationType.p2p;
      case 'team':
        return NIMConversationType.team;
      case 'superteam':
      case 'super_team':
        return NIMConversationType.superTeam;
      default:
        return null;
    }
  }

  // initPushConfig() {
  //   if (Platform.isWindows || Platform.isMacOS) {
  //     return;
  //   }
  //   NimCore.instance.settingsService
  //       .setDndConfig(NIMDndConfig(showDetail: false));
  // }

  @override
  void initState() {
    super.initState();
    Global.conversationTitleNotifier.value =
        S.of().homeConversationStatusOnline;
    ChatToast.init(context);
    WidgetsBinding.instance.addObserver(this);
    initKickedOfflineListener();
    // initMessageFilter();
    // initPushConfig();
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    _isAppForeground =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;
    currentIndex = widget.pageIndex;
    if (_isDesktop) {
      _showQuickAccountPanel =
          _desktopLayoutPreferences.quickAccountPanelExpanded;
      DesktopNavigatorRegistry.instance.register(this);
    }
    _initializeUserInfoTracking();
    initUnread();
    _updateAppBadge();
    unawaited(_syncAndroidNotificationState());
    //注册撤回消息监听
    // ChatKitClient.instance.registerRevokedMessage();
    //设置pushPayload
    ChatKitClient.instance.chatUIConfig.getPushPayload = _getPushPayload;
    //处理native端传递过来的消息
    _handleMessageFromNative();

    //如果需要自己设置的更多按钮覆盖默认的，请设置keepDefaultMoreAction = false
    // 默认为true，表示保留默认的更多按钮，包括拍摄，位置，文件
    ChatKitClient.instance.chatUIConfig.keepDefaultMoreAction = true;

    ChatKitClient.instance.chatUIConfig.onDesktopHistoryTap =
        (context, conversationId, type) {
      final targetId = ChatKitUtils.getConversationTargetId(conversationId);
      if (targetId.isEmpty) {
        return;
      }
      if (type == NIMConversationType.team) {
        NavigationHelper.pushPage(
          context,
          (_) => TeamMessageHistoryPage(teamId: targetId),
        );
      } else {
        NavigationHelper.pushPage(
          context,
          (_) => P2PMessageHistoryPage(accId: targetId),
        );
      }
    };

    if (Global.enableMoneyFeatures) {
      ChatKitClient.instance.chatUIConfig.onOpenWalletTap = (context) {
        NavigationHelper.pushPage(
          context,
          (_) => const WalletPage(),
        );
      };
    }

    //设置自定义消息在会话列表的展示
    ConversationKitClient.instance.conversationUIConfig = ConversationUIConfig(
      itemConfig: ConversationItemConfig(
        lastMessageContentBuilder: (context, conversationInfo) {
          if (conversationInfo.conversation.lastMessage?.messageType ==
                  NIMMessageType.custom &&
              conversationInfo.conversation.lastMessage?.attachment == null) {
            return S.of(context).customMessage;
          }
          return null;
        },
      ),
    );

    _observeIncomingMessages();
    if (Global.enableMoneyFeatures) {
      final moneyAccount =
          IMKitClient.account() ?? _loginService.userInfo?.accountId;
      if (moneyAccount != null && moneyAccount.isNotEmpty) {
        unawaited(MoneyPendingStore.instance.start(accountId: moneyAccount));
      }
      BalanceLogService.instance.start();
    }

    LocalNotificationService.instance.init();
    _localNotificationSubscription =
        LocalNotificationService.instance.responses.listen((payload) {
      if (!mounted) {
        return;
      }
      _dispatchMessage(payload.toNavigationArguments());
    });
    LocalNotificationService.instance.getInitialNotification().then((payload) {
      if (payload != null && mounted) {
        _dispatchMessage(payload.toNavigationArguments());
      }
    });

    // 监听群加入事件，插入本地提示消息
    _onTeamJoinedSubscription =
        NimCore.instance.teamService.onTeamJoined.listen((event) async {
      await _insertTeamJoinedTip(event);
    });
  }

  initMessageFilter() {
    Alog.i(tag: 'HomePage', content: 'initMessageFilter start');
    NimCore.instance.messageService.setMessageFilter(_messageFilter);
  }

  Future<bool> _messageFilter(NIMMessage message) async {
    if (message.conversationType == NIMConversationType.p2p) {
      return false;
    }

    final userInfo = getIt<IMLoginService>().userInfo;
    final normalUser =
        (userInfo?.gender ?? CustomUserType.normal) == CustomUserType.normal;
    if (message.messageType != NIMMessageType.notification) {
      return false;
    }
    if (!(message.attachment is NIMMessageNotificationAttachment)) {
      return false;
    }

    NIMMessageNotificationAttachment attachment =
        message.attachment as NIMMessageNotificationAttachment;
    final containsUser =
        attachment.targetIds?.contains(userInfo?.accountId) ?? false;

    if (attachment.type == NIMMessageNotificationType.teamUpdateTInfo) {
      return attachment.updatedTeamInfo?.serverExtension?.isNotEmpty ??
          false || attachment.updatedTeamInfo?.chatBannedMode == null;
    } else if (attachment.type == NIMMessageNotificationType.teamKick) {
      return normalUser && !containsUser;
    } else if (attachment.type ==
        NIMMessageNotificationType.teamBannedTeamMember) {
      return normalUser && !containsUser;
    } else if (attachment.type == NIMMessageNotificationType.teamInvite ||
        attachment.type == NIMMessageNotificationType.teamInviteAccept ||
        attachment.type == NIMMessageNotificationType.teamLeave ||
        attachment.type == NIMMessageNotificationType.teamKick ||
        attachment.type == NIMMessageNotificationType.teamApplyPass) {
      return normalUser;
    }
    return false;
  }

  initKickedOfflineListener() {
    _onKickedOfflineSubscription = NimCore.instance.loginService.onKickedOffline
        .listen(_handleKickedOffline);
    _onLoginStatusSubscription =
        NimCore.instance.loginService.onLoginStatus.listen(_handleLoginStatus);
    _onLoginFailedSubscription =
        NimCore.instance.loginService.onLoginFailed.listen(_handleLoginFailed);
  }

  Future<void> _handleLoginFailed(NIMError loginError) async {
    if (LoginFailureSilencer.isActive) {
      return;
    }
    final code = loginError.code ?? 0;
    ErrorCode.exitIfForceExit(code);
    // 注册/找回密码等扩展登录接口成功码，不应触发 IM 登录失败处理。
    if (code == 20000) {
      return;
    }
    if (code < 20000) {
      return;
    }
    await AutoLoginStorage.disableAutoLogin();
    await IMKitClient.logoutIM();

    _onKickedOfflineSubscription?.cancel();
    _onLoginStatusSubscription?.cancel();
    _onLoginFailedSubscription?.cancel();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SplashPage()),
      (route) => false,
    );
    await showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final message = _mapLoginErrorMessage(
          loginError.code ?? 0,
          loginError.desc,
          context: dialogContext,
        );
        return CupertinoAlertDialog(
          content: Text(message),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(S.of(dialogContext).commonConfirm),
            ),
          ],
        );
      },
    );
  }

  void _initializeUserInfoTracking() {
    Alog.i(tag: 'HomePage', content: '_initializeUserInfoTracking start');
    _userInfo = _loginService.userInfo;
    _refreshUserInfo();

    _onDataSyncSubscription = NimCore.instance.loginService.onDataSync.listen((
      event,
    ) async {
      if (event.type == NIMDataSyncType.nimDataSyncMain) {
        if (event.state == NIMDataSyncState.nimDataSyncStateCompleted) {
          _refreshUserInfo();
          Global.conversationTitleNotifier.value = _resolveConversationTitle(
            NIMLoginStatus.loginStatusLogined,
          );
          Global.startDataSync = false;
        } else if (event.state == NIMDataSyncState.nimDataSyncStateInSyncing) {
          Global.startDataSync = true;
          Global.conversationTitleNotifier.value =
              S.of().homeConversationStatusSynchronizing;
        }
      }
    });
    _onUserProfileChangedSubscription =
        NimCore.instance.userService.onUserProfileChanged.listen((event) {
      final accountId =
          _loginService.userInfo?.accountId ?? _userInfo?.accountId;
      if (accountId == null) {
        return;
      }
      for (final user in event) {
        if (user.accountId == accountId) {
          if (!mounted) {
            _userInfo = user;
          } else {
            setState(() {
              _userInfo = user;
            });
          }
          break;
        }
      }
    });
  }

  void _refreshUserInfo() {
    Alog.i(tag: 'HomePage', content: '_refreshUserInfo start');
    _loginService.getUserInfo().then((info) {
      Alog.i(tag: 'HomePage', content: '_refreshUserInfo success');
      if (!mounted) {
        _userInfo = info;
        return;
      }
      setState(() {
        _userInfo = info;
      });
    }).catchError((error) {
      Alog.w(
        tag: 'HomePage',
        content: 'Failed to refresh user info: $error',
      );
    });
  }

  Future<void> _handleLoginStatus(NIMLoginStatus status) async {
    if (!mounted) {
      return;
    }
    final nextTitle = _resolveConversationTitle(status);

    Global.loginStatus = status;
    if (Global.conversationTitleNotifier.value != nextTitle) {
      Global.conversationTitleNotifier.value = nextTitle;
    }
  }

  String account = '';
  String nickname = '';
  String _serviceName = '';
  String _accountRemark = '';

  Future<void> updateToolTip() async {
    if (!_isDesktop) {
      return;
    }
    final s = S.of(context);
    final userInfo = _loginService.userInfo;
    if (userInfo == null) {
      return;
    }

    final nextAccount = userInfo.accountId ?? '';
    final nextNickname = userInfo.name ?? '';
    final service = await ServiceRepository.currentService();
    final nextServiceName = (() {
      final remark = service?.remark.trim() ?? '';
      if (remark.isNotEmpty) {
        return remark;
      }
      final id = service?.id.trim() ?? '';
      return id;
    })();

    final accounts = await QuickAccountStorage.loadAccounts();
    String nextRemark = '';
    for (final item in accounts) {
      if (item.account == nextAccount) {
        nextRemark = item.remark?.trim() ?? '';
        break;
      }
    }

    if (!mounted) {
      return;
    }

    final hasNoChanges = account == nextAccount &&
        nickname == nextNickname &&
        _serviceName == nextServiceName &&
        _accountRemark == nextRemark;
    if (hasNoChanges) {
      return;
    }

    account = nextAccount;
    nickname = nextNickname;
    _serviceName = nextServiceName;
    _accountRemark = nextRemark;

    final resolvedService = _serviceName.isNotEmpty ? _serviceName : s.appName;
    final resolvedRemark = _accountRemark.isNotEmpty ? _accountRemark : '-';
    final resolvedNickname = nickname.isNotEmpty ? nickname : '-';
    final resolvedAccount = account.isNotEmpty ? account : '-';

    final tooltip = s.homeTrayTooltip(
      resolvedService,
      resolvedAccount,
      resolvedRemark,
      resolvedNickname,
    );
    await trayManager.setToolTip(tooltip);
    _updateWindowsTaskbarTitle(
      serviceName: resolvedService,
      remark: _accountRemark,
      nickname: nickname,
      account: account,
    );
  }

  void _updateWindowsTaskbarTitle({
    required String serviceName,
    required String remark,
    required String nickname,
    required String account,
  }) {
    if (!Platform.isWindows) {
      return;
    }
    final serviceTitle = serviceName.trim().isNotEmpty
        ? serviceName.trim()
        : S.of(context).homeWindowsTitleFallback;
    final trimmedAccount = account.trim();
    final trimmedRemark = remark.trim();
    final trimmedNickname = nickname.trim();
    String title;
    if (trimmedRemark.isNotEmpty && trimmedNickname.isNotEmpty) {
      title = '$serviceTitle-${trimmedRemark}(${trimmedNickname})';
    } else if (trimmedRemark.isNotEmpty) {
      title = '$serviceTitle-$trimmedRemark';
    } else if (trimmedNickname.isNotEmpty) {
      title = '$serviceTitle-$trimmedNickname';
    } else if (trimmedAccount.isNotEmpty) {
      title = '$serviceTitle-$trimmedAccount';
    } else {
      title = serviceTitle;
    }
    unawaited(
      windowManager.setTitle(title).catchError((error) {
        Alog.w(
          tag: 'HomePage',
          content: 'Failed to update window title: $error',
        );
      }),
    );
  }

  String _resolveConversationTitle(NIMLoginStatus status) {
    switch (status) {
      case NIMLoginStatus.loginStatusLogout:
      case NIMLoginStatus.loginStatusUnlogin:
        return S.of().homeConversationStatusOffline;
      case NIMLoginStatus.loginStatusLogining:
        return S.of().homeConversationStatusConnecting;
      case NIMLoginStatus.loginStatusLogined:
        return S.of().homeConversationStatusOnline;
      default:
        return S.of().homeConversationStatusOnline;
    }
  }

  Future<void> _handleKickedOffline(NIMKickedOfflineDetail detail) async {
    await AutoLoginStorage.disableAutoLogin();
    _onKickedOfflineSubscription?.cancel();
    _onLoginStatusSubscription?.cancel();
    _onLoginFailedSubscription?.cancel();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SplashPage()),
      (route) => false,
    );
    await showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final message = _buildKickedOfflineMessage(dialogContext, detail);
        return CupertinoAlertDialog(
          content: Text(message),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(S.of(dialogContext).commonConfirm),
            ),
          ],
        );
      },
    );
    // shouldResetDialogFlag = false;
    // } finally {
    // if (shouldResetDialogFlag && mounted) {
    //   _isShowingKickedDialog = false;
    // }
    // }
  }

  String _buildKickedOfflineMessage(
    BuildContext context,
    NIMKickedOfflineDetail detail,
  ) {
    final s = S.of(context);
    if (detail.reasonDesc?.isNotEmpty == true) {
      return detail.reasonDesc!;
    }
    switch (detail.reason) {
      case NIMKickedOfflineReason.kickedOfflineReasonClientExclusive:
        return s.loginForceDialogContent;
      case NIMKickedOfflineReason.kickedOfflineReasonServer:
        return s.homeKickedOfflineByServer;
      case NIMKickedOfflineReason.kickedOfflineReasonClient:
        return s.homeKickedOfflineExpired;
      default:
        return s.homeKickedOfflineExpired;
    }
  }

  // ignore: unused_element
  String _confirmButtonLabel(BuildContext context) {
    return S.of(context).commonConfirm;
  }

  Future<void> _insertTeamJoinedTip(NIMTeam team) async {
    final conversationId =
        (await NimCore.instance.conversationIdUtil.teamConversationId(
      team.teamId,
    ))
            .data;
    if (conversationId == null) {
      return;
    }
    ChatMessageRepo.insertLocalTipsMessageWithExt(
      conversationId,
      ContactKitS.S.of(null).teamJoinedTip,
      <String, String>{},
    );
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _contactUnreadSubscription?.cancel();
    _friendAddApplicationSubscription?.cancel();
    _teamJoinActionSubscription?.cancel();
    _teamUnreadSubscription?.cancel();
    _localNotificationSubscription?.cancel();
    _onKickedOfflineSubscription?.cancel();
    _onLoginStatusSubscription?.cancel();
    _onLoginFailedSubscription?.cancel();
    _onTeamJoinedSubscription?.cancel();
    _onDataSyncSubscription?.cancel();
    _onUserProfileChangedSubscription?.cancel();
    ChatKitClient.instance.unregisterRevokedMessage();
    WidgetsBinding.instance.removeObserver(this);
    _isAppForeground = false;
    unawaited(_syncAndroidNotificationState());
    if (_isDesktop) {
      DesktopNavigatorRegistry.instance.unregister(this);
    }
    super.dispose();
  }

  @override
  Future<void> navigateToChat({
    String? userID,
    String? groupID,
    String? conversationId,
    NIMConversationType? conversationType,
    NIMMessage? anchor,
  }) async {
    if (!mounted) {
      return;
    }
    _changePage(0);
    if (_isDesktop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final state = _desktopConversationKey.currentState;
        if (state == null) {
          return;
        }
        final cid = conversationId;
        state.openConversation(
          userID: userID,
          groupID: groupID,
          conversationId: cid,
          conversationType: cid?.isNotEmpty == true
              ? _inferConversationType(cid!, conversationType)
              : conversationType,
          anchor: anchor,
        );
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        if (groupID != null && groupID.isNotEmpty) {
          goToTeamChat(context, groupID);
        } else if (userID != null && userID.isNotEmpty) {
          goToP2pChat(context, userID);
        } else if (conversationId != null && conversationId.isNotEmpty) {
          final String cid = conversationId;
          final type = conversationType ?? _inferConversationType(cid, null);
          goToChatAndKeepHome(context, cid, type, message: anchor);
        }
      });
    }
  }

  NIMConversationType _inferConversationType(
    String conversationId,
    NIMConversationType? typeHint,
  ) {
    if (typeHint != null && typeHint != NIMConversationType.unknown) {
      return typeHint;
    }
    if (conversationId.startsWith('team|')) {
      return NIMConversationType.team;
    }
    if (conversationId.startsWith('superTeam|')) {
      return NIMConversationType.superTeam;
    }
    return NIMConversationType.p2p;
  }

  // ignore: unused_element
  void _showSafePasswordDialogIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        return;
      }
      final shouldOpenSettings = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => _SafePasswordPromptDialog(
          onConfirm: () => Navigator.of(dialogContext).pop(true),
          onCancel: () => Navigator.of(dialogContext).pop(false),
        ),
      );
      if (shouldOpenSettings == true && mounted) {
        await NavigationHelper.pushPage(
          context,
          (_) => const SecurityChangeSafePasswordPage(),
        );
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Future<void>.delayed(const Duration(seconds: 1)).then((_) {
        if (mounted) {
          _isAppForeground = true;
          unawaited(_syncAndroidNotificationState());
        }
      });
    } else {
      _isAppForeground = false;
      unawaited(_syncAndroidNotificationState());
    }
  }

  //获取pushPayload
  Future<Map<String, dynamic>> _getPushPayload(
    NIMMessage message,
    String conversationId,
  ) async {
    final sw = Stopwatch()..start();
    final invokeStack = StackTrace.current;
    Timer? timeoutTimer;
    var timeoutLogged = false;

    void startTimeout(String stage) {
      timeoutTimer?.cancel();
      timeoutTimer = Timer(const Duration(seconds: 2), () {
        timeoutLogged = true;
        LogUtils.instance.e(
          'HomePage',
          '_getPushPayload 阶段[$stage] 超过2秒，总耗时${sw.elapsedMilliseconds}ms, conversationId=$conversationId',
          null,
          invokeStack,
        );
      });
    }

    void endStage(String stage, int startedMs) {
      final cost = sw.elapsedMilliseconds - startedMs;
      if (cost >= 200) {
        LogUtils.instance.w(
          'HomePage',
          '_getPushPayload 阶段[$stage] 耗时${cost}ms，总耗时${sw.elapsedMilliseconds}ms, conversationId=$conversationId',
        );
      }
      if (cost >= 2000 && !timeoutLogged) {
        LogUtils.instance.e(
          'HomePage',
          '_getPushPayload 阶段[$stage] 结束耗时${cost}ms（超过2秒）',
          null,
          invokeStack,
        );
      }
    }

    if (Platform.isWindows || Platform.isMacOS) {
      return {};
    }
    startTimeout('读取通知配置');
    final configStart = sw.elapsedMilliseconds;
    final config = await NotificationAndSoundSettingsStore.load();
    endStage('读取通知配置', configStart);
    final pushPayload = <String, dynamic>{};

    startTimeout('解析会话类型');
    final typeStart = sw.elapsedMilliseconds;
    final conversationTypeResult = await NimCore.instance.conversationIdUtil
        .conversationType(conversationId);
    endStage('解析会话类型', typeStart);
    final conversationType = conversationTypeResult.data;
    final isGroupConversation = conversationType == NIMConversationType.team ||
        conversationType == NIMConversationType.superTeam;

    String? sessionId;
    String? sessionType;
    if (conversationType == NIMConversationType.p2p) {
      sessionId = _loginService.userInfo?.accountId;
      sessionType = "p2p";
    } else {
      sessionId = ChatKitUtils.getConversationTargetId(conversationId);
      sessionType = "team";
    }

    final sessionEnabled =
        isGroupConversation ? config.backgroundGroup : config.backgroundC2C;
    final alertEnabled = sessionEnabled && config.backgroundNotification;
    final soundEnabled = alertEnabled && config.backgroundSound;

    pushPayload['notificationControl'] = {
      'sessionEnabled': sessionEnabled,
      'alertEnabled': alertEnabled,
      'soundEnabled': soundEnabled,
    };

    final Map<String, dynamic> apsField = {
      if (alertEnabled) 'mutable-content': 1,
      if (!alertEnabled) 'content-available': 1,
      if (soundEnabled) 'sound': _resolveApnsSound(config.sound),
    };
    pushPayload['apsField'] = apsField;

    final oppoParam = {"sessionId": sessionId, "sessionType": sessionType};
    final oppoField = {
      "click_action_type": 4,
      "click_action_activity": 'com.xiaoshuozhuanke.chat.MainActivity',
      "action_parameters": oppoParam,
      if (!alertEnabled) "notify_type": 0,
      if (!soundEnabled) "sound": 'silent',
    };
    pushPayload["oppoField"] = oppoField;

    final vivoField = <String, dynamic>{"pushMode": 0};
    if (!alertEnabled) {
      vivoField["notifyType"] = 0;
    } else if (!soundEnabled) {
      vivoField["notifyType"] = 1;
    }
    pushPayload["vivoField"] = vivoField;

    final huaweiClickAction = {
      'type': 1,
      'action': 'com.xiaoshuozhuanke.chat.push',
    };

    final huaweiConfig = {
      'category': 'IM',
      'data': jsonEncode({'sessionId': sessionId, 'sessionType': sessionType}),
      if (!soundEnabled) 'sound': '',
    };
    pushPayload['hwField'] = {
      'click_action': huaweiClickAction,
      'androidConfig': huaweiConfig,
      if (!alertEnabled) 'visibility': 0,
    };

    pushPayload["sessionId"] = sessionId;
    pushPayload["sessionType"] = sessionType;
    pushPayload["alertEnabled"] = alertEnabled;
    pushPayload["soundEnabled"] = soundEnabled;

    timeoutTimer?.cancel();
    final totalCost = sw.elapsedMilliseconds;
    if (totalCost >= 200) {
      LogUtils.instance.w(
        'HomePage',
        '_getPushPayload 完成，总耗时${totalCost}ms, conversationId=$conversationId, messageType=${message.messageType}',
      );
    }
    return pushPayload;
  }

  String _resolveApnsSound(String soundConfig) {
    final normalized = soundConfig.trim();
    if (normalized.isEmpty) {
      return 'default';
    }
    final lower = normalized.toLowerCase();
    if (lower == 'default' || lower == 'default1') {
      return 'default';
    }
    if (normalized.endsWith('.wav') || normalized.endsWith('.aiff')) {
      return normalized;
    }
    return '$normalized.wav';
  }

  Widget _getIcon(Widget tabIcon, {bool showRedPoint = false}) {
    if (!showRedPoint) {
      return tabIcon;
    } else {
      return Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          tabIcon,
          if ((contactUnreadCount + teamActionsUnreadCount) > 0 ||
              chatUnreadCount > 0)
            Positioned(
              top: -2.0,
              right: -3.0,
              child: Offstage(
                offstage: false,
                child: Container(
                  height: 6,
                  width: 6,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      );
    }
  }

  Locale? _trayLocale;

  Future<void> _refreshTrayMenu(BuildContext context) async {
    if (!_isDesktop) {
      return;
    }
    final locale = Localizations.localeOf(context);
    if (_trayLocale == locale) {
      return;
    }
    _trayLocale = locale;
    final s = S.of(context);
    await trayManager.setToolTip(s.appName);
    final menu = Menu(
      items: [
        MenuItem(key: 'show', label: s.trayMenuShow),
        MenuItem.separator(),
        MenuItem(key: 'exit', label: s.trayMenuExit),
      ],
    );
    await trayManager.setContextMenu(menu);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refreshTrayMenu(context);
  }

  @override
  Widget build(BuildContext context) {
    final isCompactDesktopLayout = _isDesktop &&
        DesktopLayoutPreferences.shouldUseCompactHomeLayout(
          windowWidth: MediaQuery.sizeOf(context).width,
          quickAccountPanelExpanded: _showQuickAccountPanel,
        );
    final tabs = bottomNavigatorList(
      context,
      compactDesktopLayout: isCompactDesktopLayout,
    );
    if (_isDesktop) {
      updateToolTip();
      return _buildDesktopLayout(context, tabs);
    }
    return Scaffold(
      backgroundColor: Color(0xffeff1f4),
      body: IndexedStack(
        index: currentIndex,
        children: tabs.map((res) => res.widget).toList(),
      ),
      bottomNavigationBar: Theme(
        data: ThemeData(
          brightness: Brightness.light,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: BottomNavigationBar(
          backgroundColor: "#F6F8FA".toColor(),
          selectedFontSize: 10,
          unselectedFontSize: 10,
          elevation: 0,
          items: List.generate(
            tabs.length,
            (index) => BottomNavigationBarItem(
              icon: _getIcon(
                index == currentIndex
                    ? tabs[index].selectedIcon
                    : tabs[index].unselectedIcon,
                showRedPoint: (index == 1 &&
                        (contactUnreadCount + teamActionsUnreadCount) > 0) ||
                    (index == 0 && chatUnreadCount > 0),
              ),
              label: tabs[index].title,
            ),
          ),
          currentIndex: currentIndex,
          type: BottomNavigationBarType.fixed,
          onTap: (index) {
            _changePage(index);
          },
        ),
      ),
    );
  }

  bool _shouldShowIndicatorForIndex(int index) {
    if (index == 0) {
      return chatUnreadCount > 0;
    }
    if (index == 1) {
      return (contactUnreadCount + teamActionsUnreadCount) > 0;
    }
    return false;
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    List<NavigationBarData> tabs,
  ) {
    final scaffold = Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xffeff1f4),
      body: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                return SizeTransition(
                  axis: Axis.horizontal,
                  sizeFactor: animation,
                  child: child,
                );
              },
              child: _showQuickAccountPanel
                  ? const DesktopQuickAccountPanel(key: ValueKey('panel-open'))
                  : const SizedBox(key: ValueKey('panel-closed')),
            ),
            _buildDesktopNavigation(context, tabs),
            Expanded(
              child: Column(
                children: [
                  _buildDesktopToolbar(context),
                  Expanded(
                    child: Container(
                      color: Colors.white,
                      child: IndexedStack(
                        index: currentIndex,
                        children: tabs
                            .map((res) => res.widget)
                            .toList(growable: false),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (!Platform.isWindows) {
      return scaffold;
    }

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent ||
            event.logicalKey != LogicalKeyboardKey.escape) {
          return KeyEventResult.ignored;
        }
        unawaited(_handleWindowsEscPressed());
        return KeyEventResult.handled;
      },
      child: scaffold,
    );
  }

  Future<void> _handleWindowsEscPressed() async {
    if (!mounted || !Platform.isWindows) {
      return;
    }

    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      final now = DateTime.now();
      final lastPopAt = _lastWindowsEscPopAt;
      if (lastPopAt != null &&
          now.difference(lastPopAt) < _windowsEscPopDebounce) {
        return;
      }
      _lastWindowsEscPopAt = now;
      await navigator.maybePop();
      return;
    }

    if (currentIndex == 0) {
      _desktopConversationKey.currentState?.clearSelectedConversation();
    }
  }

  Widget _buildDesktopNavigation(
    BuildContext context,
    List<NavigationBarData> tabs,
  ) {
    final theme = Theme.of(context);
    return Container(
      width: 72,
      child: Column(
        children: [
          const SizedBox(height: 12),
          _buildQuickPanelToggle(theme),
          const SizedBox(height: 36),
          for (var index = 0; index < tabs.length; index++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: _buildDesktopNavItem(
                context,
                tabs[index],
                index,
                titleColor: theme.colorScheme.onPrimary,
              ),
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 28),
            child: _buildDesktopAvatarButton(context),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopNavItem(
    BuildContext context,
    NavigationBarData tab,
    int index, {
    Color? titleColor,
  }) {
    final theme = Theme.of(context);
    final selected = currentIndex == index;
    final Widget icon = _getIcon(
      selected ? tab.selectedIcon : tab.unselectedIcon,
      showRedPoint: _shouldShowIndicatorForIndex(index),
    );
    final backgroundColor = selected
        ? theme.colorScheme.primary.withValues(alpha: 0.12)
        : Colors.transparent;
    final baseInactiveColor = theme.textTheme.bodySmall?.color;
    final textColor = selected
        ? theme.colorScheme.primary
        : baseInactiveColor?.withValues(alpha: 0.7) ?? Colors.black54;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _changePage(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 56,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 24, child: Center(child: icon)),
              const SizedBox(height: 6),
              Text(
                tab.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: textColor,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopAvatarButton(BuildContext context) {
    final info = _userInfo ?? _loginService.userInfo;
    final accountId = _loginService.userInfo?.accountId ?? info?.accountId;
    final displayName = () {
      final primary = info?.name?.trim();
      if (primary != null && primary.isNotEmpty) {
        return primary;
      }
      final loginName = _loginService.userInfo?.name?.trim();
      if (loginName != null && loginName.isNotEmpty) {
        return loginName;
      }
      if (accountId != null && accountId.isNotEmpty) {
        return accountId;
      }
      return S.of(context).mine;
    }();
    final avatarUrl = info?.avatar ?? _loginService.userInfo?.avatar;
    final bgCode = CustomAvatarColor.avatarColor(content: accountId);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _changePage(_mineTabIndex),
        child: SizedBox(
          width: 56,
          height: 56,
          child: Center(
            child: Tooltip(
              message: displayName,
              child: CustomAvatar(
                width: 38,
                height: 38,
                avatar: avatarUrl,
                name: displayName,
                bgCode: bgCode,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickPanelToggle(ThemeData theme) {
    final bool expanded = _showQuickAccountPanel;
    final s = S.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          final next = !expanded;
          setState(() => _showQuickAccountPanel = next);
          _desktopLayoutPreferences.quickAccountPanelExpanded = next;
          unawaited(
            DesktopWindowStateStore.saveQuickAccountPanelExpanded(next),
          );
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 60,
          height: 46,
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.group,
                size: 20,
                color: expanded
                    ? theme.colorScheme.primary
                    : theme.iconTheme.color?.withValues(alpha: 0.8),
              ),
              const SizedBox(height: 4),
              Flexible(
                child: Text(
                  s.homeQuickAccountPanelLabel,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: expanded
                        ? theme.colorScheme.primary
                        : theme.textTheme.bodySmall?.color?.withValues(
                            alpha: 0.65,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopToolbar(BuildContext context) {
    if (!Platform.isWindows) {
      return const SizedBox();
    }
    final theme = Theme.of(context);
    return WindowsToolbar(
      title: S.of(context).appName,
      backgroundColor: Colors.white,
      iconColor: theme.iconTheme.color,
      // Keep process in tray; false previously had no effect (toolbar ignored it).
      hideOnClose: true,
      onDebugPressed: kDebugMode ? _showDebugNativeToast : null,
    );
  }

  Future<void> _showDebugNativeToast() async {
    if (!Platform.isWindows) {
      return;
    }
    try {
      await NativeToast.show(
        title: 'Debug Toast',
        text: 'This is a native Windows toast preview.',
        userID: IMKitClient.account() ?? 'debug-user',
        durationMs: 5000,
        isDark: Theme.of(context).brightness == Brightness.dark,
      );
    } catch (error, stackTrace) {
      Alog.w(
        tag: 'HomePage',
        content: 'Failed to show debug native toast: $error, $stackTrace',
      );
    }
  }

  //如果点击的导航页不是当前项，切换
  void _changePage(int index) {
    if (index != currentIndex) {
      setState(() {
        currentIndex = index;
      });
    }
    if (index == _discoverTabIndex) {
      _discoverPageKey.currentState?.resetFloatingPosition();
      Future.microtask(() async {
        final success =
            await _discoverPageKey.currentState?.ensureUrlBinding() ?? false;
        if (!success && mounted) {
          setState(() {
            currentIndex = 0;
          });
        }
      });
    }
  }

  void _handleDiscoverBindingCanceled() {
    if (!mounted) {
      return;
    }
    _changePage(0);
  }

  Future<void> _checkSecurityLoginAlert(NIMMessage message) async {
    if (message.messageType != NIMMessageType.text) {
      return;
    }
    if (_isSelfMessage(message)) {
      return;
    }
    final senderId = message.senderId;
    if (senderId == null || senderId.isEmpty) {
      return;
    }
    final timestampMillis = message.createTime ?? 0;
    if (timestampMillis <= 0) {
      return;
    }
    final content = message.text ?? '';
    if (content.isEmpty ||
        !content.contains(S.of(context).homeSecurityLoginAttemptPrompt)) {
      return;
    }
    final device = _extractLoginDevice(context, content);
    if (device == null) {
      return;
    }
    try {
      final result = await _getUserListDedup([senderId]);
      if (!result.isSuccess || result.data?.isEmpty != false) {
        return;
      }
      final userInfo = result.data!.first;
      final genderCode = _resolveGenderCode(userInfo.gender);
      if (genderCode != 0) {
        return;
      }
    } catch (_) {
      return;
    }

    final nowSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final messageSeconds = timestampMillis ~/ 1000;
    if (nowSeconds - messageSeconds > 5) {
      return;
    }

    final lowerDevice = device.toLowerCase();
    final bool isDesktopLogin =
        lowerDevice == 'windows' || lowerDevice == 'mac';
    final bool isMobileLogin = lowerDevice == 'android' ||
        lowerDevice == 'iphone' ||
        lowerDevice == 'ipad';

    if ((isDesktopLogin && _isDesktop) || (isMobileLogin && !_isDesktop)) {
      _showSecurityRiskDialog();
    }
  }

  int? _resolveGenderCode(dynamic gender) {
    if (gender == null) {
      return null;
    }
    if (gender is int) {
      return gender;
    }
    try {
      final value = (gender as dynamic).index;
      if (value is int) {
        return value;
      }
    } catch (_) {}
    return null;
  }

  String? _extractLoginDevice(BuildContext context, String content) {
    final deviceLabel = S.of(context).homeSecurityLoginDeviceLabel;
    final reg = RegExp(
      '${RegExp.escape(deviceLabel)}\\s*[:：]\\s*(iPhone|Android|Web|PC|iPad|Mac)\\b',
      caseSensitive: false,
    );
    final match = reg.firstMatch(content);
    return match?.group(1);
  }

  void _showSecurityRiskDialog() {
    if (!mounted || _isSecurityDialogVisible) {
      return;
    }
    _isSecurityDialogVisible = true;
    showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(S.of(context).homeSecurityDialogTitle),
        content: Text(S.of(context).homeSecurityDialogContent),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
            },
            child: Text(S.of(dialogContext).homeSecurityDialogIgnore),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              if (!mounted) {
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ChangePasswordVerifySelect(),
                ),
              );
            },
            child: Text(S.of(dialogContext).homeSecurityDialogChangePassword),
          ),
        ],
      ),
    ).whenComplete(() {
      _isSecurityDialogVisible = false;
    });
  }

  void _observeIncomingMessages() {
    Alog.i(tag: 'HomePage', content: '_observeIncomingMessages start');
    _messageSubscription = NimCore.instance.messageService.onReceiveMessages
        .listen((messages) async {
      if (messages.isEmpty) {
        return;
      }

      for (final message in messages) {
        unawaited(_checkSecurityLoginAlert(message));
      }

      final initialCandidates =
          messages.where(_shouldNotifyForMessage).toList();
      if (initialCandidates.isEmpty) {
        return;
      }
      final afterP2PFilter = await _filterP2PMutedMessages(initialCandidates);
      if (afterP2PFilter.isEmpty) {
        return;
      }
      final notificationCandidates = (await _filterUnreadMessages(
        afterP2PFilter,
      ))
          .where((message) => !_isSelfMessage(message))
          .where((message) {
        final convId = message.conversationId;
        final convIdx = Global.conversationList?.indexWhere(
          (c) => c.conversation.conversationId == convId,
        );
        final conv = (convIdx != null && convIdx >= 0)
            ? Global.conversationList![convIdx]
            : null;
        return conv?.isMute() != true;
      }).toList();
      if (notificationCandidates.isEmpty) {
        return;
      }
      final settings = await NotificationAndSoundSettingsStore.load();
      if (_isAppForeground) {
        for (final message in notificationCandidates) {
          unawaited(_handleForegroundInAppNotification(message, settings));
        }
        final shouldPlaySound = _shouldPlayForegroundSound(
          notificationCandidates,
          settings,
        );
        final shouldVibrate = _shouldVibrate(
          notificationCandidates,
          settings,
        );
        if ((shouldPlaySound || shouldVibrate) &&
            _canTriggerMessageFeedback()) {
          if (shouldPlaySound) {
            NotificationSoundPlayer.instance.playMessageSound(
              settings.sound,
            );
          }
          if (shouldVibrate) {
            NotificationVibrator.instance.vibrate();
          }
        }
        if (Platform.isIOS) {
          for (final message in notificationCandidates) {
            if (message.messageType == NIMMessageType.notification) {
              continue;
            }
            LocalNotificationService.instance.showIncomingMessage(message);
          }
        }
      } else {
        if (Platform.isIOS) {
          return;
        }
        final shouldPlaySound = _shouldPlayBackgroundSound(
          notificationCandidates,
          settings,
        );
        if (shouldPlaySound && _canTriggerMessageFeedback()) {
          NotificationSoundPlayer.instance.playMessageSound(settings.sound);
        }
      }
      if (Platform.isWindows) {
        for (final message in notificationCandidates) {
          LocalNotificationService.instance.showIncomingMessage(message);
        }
      }
    });
  }

  Future<void> _syncAndroidNotificationState() async {
    if (!Platform.isAndroid) {
      return;
    }
    try {
      const channel = MethodChannel(channelName);
      await channel.invokeMethod('toggleAndroidNotification', {'enable': true});
    } catch (error, stackTrace) {
      if (error is MissingPluginException) {
        return;
      }
      Alog.w(
        tag: 'HomePage',
        content:
            'Failed to update Android notification state: $error, $stackTrace',
      );
    }
  }

  Future<void> _handleForegroundInAppNotification(
    NIMMessage message,
    NotificationAndSoundConfig config,
  ) async {
    if (!_shouldShowForegroundNotification(message, config)) {
      return;
    }
    final data = await MessageNotificationHelper.buildLocalNotificationData(
      message,
    );
    if (data == null) {
      return;
    }
    // _showInAppNotification(data);
  }

  bool _shouldNotifyForMessage(NIMMessage message) {
    if (SystemAccounts.shouldHideMessage(message)) {
      return false;
    }
    if (_isSelfMessage(message)) {
      return false;
    }
    if (!Platform.isWindows) {
      final messageTime = message.createTime;
      if (messageTime == null) {
        return false;
      }
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - messageTime > 2000) {
        return false;
      }
    }
    final currentSession = NIMChatCache.instance.currentChatSession;
    if (currentSession == null) {
      return true;
    }
    final currentConversationId = currentSession.conversationId;
    if (currentConversationId.isEmpty) {
      return true;
    }
    if (message.conversationId != currentConversationId) {
      return true;
    }
    final messageType = message.conversationType;
    if (messageType == null) {
      return false;
    }
    return currentSession.conversationType != messageType;
  }

  bool _shouldPlayForegroundSound(
    List<NIMMessage> messages,
    NotificationAndSoundConfig config,
  ) {
    if (!config.foregroundNotification) {
      return false;
    }
    if (!config.foregroundSound) {
      return false;
    }
    return _hasEligibleMessage(
      messages,
      (isGroup) => isGroup ? config.foregroundGroup : config.foregroundC2C,
    );
  }

  bool _shouldPlayBackgroundSound(
    List<NIMMessage> messages,
    NotificationAndSoundConfig config,
  ) {
    if (!config.backgroundNotification) {
      return false;
    }
    if (!config.backgroundSound) {
      return false;
    }
    return _hasEligibleMessage(
      messages,
      (isGroup) => isGroup ? config.backgroundGroup : config.backgroundC2C,
    );
  }

  bool _shouldVibrate(
    List<NIMMessage> messages,
    NotificationAndSoundConfig config,
  ) {
    if (!config.foregroundNotification) {
      return false;
    }
    if (!config.foregroundVibrate) {
      return false;
    }
    return _hasEligibleMessage(
      messages,
      (isGroup) => isGroup ? config.foregroundGroup : config.foregroundC2C,
    );
  }

  bool _hasEligibleMessage(
    List<NIMMessage> messages,
    bool Function(bool isGroupConversation) allowSession,
  ) {
    for (final message in messages) {
      if (SystemAccounts.shouldSuppressUserNotification(message)) {
        continue;
      }
      if (_isSelfMessage(message)) {
        continue;
      }
      if (message.messageType == NIMMessageType.notification) {
        continue;
      }
      final conversationType = message.conversationType;
      final isGroupConversation =
          conversationType == NIMConversationType.team ||
              conversationType == NIMConversationType.superTeam;
      if (allowSession(isGroupConversation)) {
        return true;
      }
    }
    return false;
  }

  bool _shouldShowForegroundNotification(
    NIMMessage message,
    NotificationAndSoundConfig config,
  ) {
    if (SystemAccounts.shouldSuppressUserNotification(message)) {
      return false;
    }
    if (!config.foregroundNotification) {
      return false;
    }
    if (message.messageType == NIMMessageType.notification) {
      return false;
    }
    final conversationType = message.conversationType;
    if (conversationType == null) {
      return false;
    }
    final isGroupConversation = conversationType == NIMConversationType.team ||
        conversationType == NIMConversationType.superTeam;
    if (isGroupConversation) {
      if (!config.foregroundGroup) {
        return false;
      }
    } else {
      if (!config.foregroundC2C) {
        return false;
      }
    }
    if (_isSelfMessage(message)) {
      return false;
    }
    return true;
  }

  Future<List<NIMMessage>> _filterP2PMutedMessages(
    List<NIMMessage> messages,
  ) async {
    final notifyCache = <String, bool>{};
    final result = <NIMMessage>[];
    for (final message in messages) {
      if (message.conversationType != NIMConversationType.p2p) {
        result.add(message);
        continue;
      }
      final conversationId = message.conversationId;
      if (conversationId == null || conversationId.isEmpty) {
        result.add(message);
        continue;
      }
      final targetId = ChatKitUtils.getConversationTargetId(conversationId);
      if (targetId.isEmpty) {
        result.add(message);
        continue;
      }
      final cached = notifyCache[targetId];
      if (cached != null) {
        if (cached) {
          result.add(message);
        }
        continue;
      }
      final notifyEnabled = await ChatMessageRepo.isNeedNotify(targetId);
      notifyCache[targetId] = notifyEnabled;
      if (notifyEnabled) {
        result.add(message);
      }
    }
    return result;
  }

  bool _isSelfMessage(NIMMessage message) {
    final account = IMKitClient.account();
    if (account == null || account.isEmpty) {
      return false;
    }
    return account == message.senderId;
  }

  Future<List<NIMMessage>> _filterUnreadMessages(
    List<NIMMessage> messages,
  ) async {
    if (messages.isEmpty) {
      return <NIMMessage>[];
    }
    final conversationTypes = <String, NIMConversationType?>{};
    for (final message in messages) {
      final conversationId = message.conversationId;
      if (conversationId?.isNotEmpty == true) {
        conversationTypes.putIfAbsent(
          conversationId!,
          () => message.conversationType ?? NIMConversationType.unknown,
        );
      }
    }
    final readTimeMap = <String, int?>{};
    final fetchTasks = <Future<void>>[];
    conversationTypes.forEach((conversationId, type) {
      if (_canQueryConversationReadTime(type)) {
        fetchTasks.add(
          _getConversationReadTime(
            conversationId,
          ).then((value) => readTimeMap[conversationId] = value),
        );
      }
    });
    if (fetchTasks.isNotEmpty) {
      await Future.wait(fetchTasks);
    }
    final unreadMessages = <NIMMessage>[];
    for (final message in messages) {
      final conversationId = message.conversationId;
      final messageTime = message.createTime;
      final type = message.conversationType;
      if (conversationId == null || conversationId.isEmpty) {
        unreadMessages.add(message);
        continue;
      }
      if (!_canQueryConversationReadTime(type)) {
        unreadMessages.add(message);
        continue;
      }
      if (messageTime == null) {
        unreadMessages.add(message);
        continue;
      }
      final readTime = readTimeMap[conversationId];
      if (readTime == null || messageTime > readTime) {
        unreadMessages.add(message);
      }
    }
    return unreadMessages;
  }

  Future<int?> _getConversationReadTime(String conversationId) async {
    try {
      final cached = IMKitClient.isEnableCloudConversation();
      final enableCloudConversation =
          cached ?? await IMKitClient.enableCloudConversation;
      final result = enableCloudConversation
          ? await NimCore.instance.conversationService.getConversationReadTime(
              conversationId,
            )
          : await NimCore.instance.localConversationService
              .getConversationReadTime(conversationId);
      if (result.isSuccess) {
        return result.data;
      }
    } catch (_) {}
    return null;
  }

  bool _canQueryConversationReadTime(NIMConversationType? type) {
    return type == NIMConversationType.p2p ||
        type == NIMConversationType.team ||
        type == NIMConversationType.superTeam;
  }

  /*
  void _showInAppNotification(MessageNotificationData data) {
    BotToast.showCustomNotification(
      duration: const Duration(seconds: 3),
      backButtonBehavior: BackButtonBehavior.ignore,
      toastBuilder: (cancel) => InAppMessageNotification(
        title: data.title,
        body: data.body,
        subtitle: data.subtitle,
        onTap: () {
          cancel();
          _navigateFromNotification(data);
        },
        onClose: cancel,
      ),
    );
  }

  void _navigateFromNotification(MessageNotificationData data) {
    if (!mounted) {
      return;
    }
    final sessionType = data.sessionType;
    if (sessionType == NIMSessionType.p2p) {
      goToP2pChat(context, data.sessionId);
      return;
    }
    if (sessionType == NIMSessionType.team ||
        sessionType == NIMSessionType.superTeam) {
      goToTeamChat(context, data.sessionId);
      return;
    }
    goToP2pChat(context, data.sessionId);
  }
  */

  Widget getSwindleWidget() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 12),
      alignment: Alignment.center,
      color: Color(0xfffff5e1),
      child: Text(
        S.of(context).swindleTips,
        style: TextStyle(fontSize: 14, color: Color(0xffeb9718)),
      ),
    );
  }

  List<NavigationBarData> bottomNavigatorList(
    BuildContext context, {
    bool compactDesktopLayout = false,
  }) {
    final desktopConversation = DesktopConversationPage(
      key: _desktopConversationKey,
      onUnreadCountChanged: _handleConversationUnreadChanged,
      topWidget: const ConversationSearchStub(),
      titleListenable: Global.conversationTitleNotifier,
      compactLayout: compactDesktopLayout,
    );
    final messageWidget = _isDesktop
        ? desktopConversation
        : ConversationPage(
            onUnreadCountChanged: _handleConversationUnreadChanged,
            topWidget: const ConversationSearchStub(),
            titleListenable: Global.conversationTitleNotifier,
          );
    final List<NavigationBarData> bottomNavigatorList = [
      NavigationBarData(
        widget: messageWidget,
        title: S.of(context).message,
        selectedIcon: CommonSvgPicture.asset(
          'assets/icon_session_selected.svg',
          width: 28,
          height: 28,
        ),
        unselectedIcon: CommonSvgPicture.asset(
          'assets/icon_session_selected.svg',
          width: 28,
          height: 28,
          colorFilter: ColorFilter.mode(
            CommonColors.color_c5c9d2,
            BlendMode.srcIn,
          ),
        ),
      ),
      NavigationBarData(
        widget: const ContactPage(),
        title: S.of(context).contact,
        selectedIcon: CommonSvgPicture.asset(
          'assets/icon_contact_selected.svg',
          width: 28,
          height: 28,
        ),
        unselectedIcon: CommonSvgPicture.asset(
          'assets/icon_contact_unselected.svg',
          width: 28,
          height: 28,
          colorFilter: ColorFilter.mode(
            CommonColors.color_c5c9d2,
            BlendMode.srcIn,
          ),
        ),
      ),
      NavigationBarData(
        widget: DiscoverPage(
          key: _discoverPageKey,
          onBindingCanceled: _handleDiscoverBindingCanceled,
        ),
        title: S.of(context).discover,
        selectedIcon: Icon(
          Icons.explore,
          size: 28,
          color: Theme.of(context).colorScheme.primary,
        ),
        unselectedIcon: const Icon(
          Icons.explore,
          size: 28,
          color: CommonColors.color_c5c9d2,
        ),
      ),
      NavigationBarData(
        widget: const MinePage(),
        title: S.of(context).mine,
        selectedIcon: CommonSvgPicture.asset(
          'assets/icon_my_selected.svg',
          width: 28,
          height: 28,
        ),
        unselectedIcon: CommonSvgPicture.asset(
          'assets/icon_my_selected.svg',
          width: 28,
          height: 28,
          colorFilter: ColorFilter.mode(
            CommonColors.color_c5c9d2,
            BlendMode.srcIn,
          ),
        ),
      ),
    ];

    return bottomNavigatorList;
  }
}

class _SafePasswordPromptDialog extends StatelessWidget {
  const _SafePasswordPromptDialog({
    required this.onConfirm,
    required this.onCancel,
  });

  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 36),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFF56A0FF), Color(0xFF2E63FF)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: const Icon(
                      Icons.lock,
                      color: Colors.white,
                      size: 52,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    S.of(context).homeSafePasswordTitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    S.of(context).homeSafePasswordDescription,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Color(0xFF4B5563),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: onConfirm,
                      child: Text(S.of(context).homeSafePasswordSet),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 200,
            left: 0,
            right: 0,
            child: GestureDetector(
              onTap: onCancel,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x1A000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.close, color: Color(0xFF9CA3AF)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 底部导航栏数据对象
class NavigationBarData {
  /// 未选择时候的图标
  final Widget unselectedIcon;

  /// 选择后的图标
  final Widget selectedIcon;

  /// 标题内容
  final String title;

  /// 页面组件
  final Widget widget;

  NavigationBarData({
    required this.unselectedIcon,
    required this.selectedIcon,
    required this.title,
    required this.widget,
  });
}

String _mapLoginErrorMessage(
  int code,
  String? details, {
  BuildContext? context,
}) {
  ErrorCode.exitIfForceExit(code);
  final s = S.of(context);
  switch (code) {
    case 20001:
      return s.verifyErrorUserNotExist;
    case 20002:
      return s.verifyErrorPasswordIncorrect;
    case 20004:
      return s.verifyErrorIllegalMethod;
    case 20005:
      return s.verifyErrorCodeSent;
    case 20006:
      return s.verifyErrorCodeIncorrect;
    case 20007:
      return s.verifyErrorCodeFrequent;
    case 20008:
      return s.verifyErrorSafePasswordIncorrect;
    case 20009:
      return s.loginErrorClientTypeDisabled;
    case 20090:
      return s.loginErrorDeviceDisabled;
    case 20091:
      return s.loginErrorIpDisabled;
    case 20092:
      return s.loginErrorClientTypeDisabled;
    case 20093:
      return s.loginErrorInternalIpRequired;
    case 20094:
      return s.loginErrorAccountClientForbidden;
    case 20095:
      return s.loginErrorVersionDeprecated;
    case 20096:
      return s.loginErrorNonInternalDevice;
    case 20099:
      return s.commonServiceExceptionShort;
    default:
      return ErrorCode.message(
        code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
  }
}
