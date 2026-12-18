// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:bugly_pro_flutter/bugly.dart';
import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:laicai_chat/desktop/desktop_navigation.dart';
import 'package:laicai_chat/desktop/native_toast.dart';
import 'package:laicai_chat/desktop/notification_window.dart';
import 'package:laicai_chat/desktop/desktop_window_state_store.dart';
import 'package:laicai_chat/src/config.dart';
import 'package:laicai_chat/src/home/home_page.dart';
import 'package:laicai_chat/src/home/splash_page.dart';
import 'package:laicai_chat/src/mine/user_info_page.dart';
import 'package:laicai_chat/src/mine/collect_message_page.dart';
import 'package:laicai_chat/src/mine/device_managment/device_management.dart';
import 'package:laicai_chat/src/mine/security/security_settings_page.dart';
import 'package:laicai_chat/src/contact/contact_detail_custom_page.dart';
import 'package:laicai_chat/src/team/team_setting_custom_page.dart';
import 'package:laicai_chat/src/mine/data_and_storage_settings.dart';
import 'package:netease_common_ui/common_ui.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/router/imkit_router.dart';
import 'package:nim_chatkit/router/imkit_router_constants.dart';
// import 'package:nim_chatkit_location/chat_kit_location.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/desktop_layout_preferences.dart';
import 'package:nim_chatkit_ui/helper/image_send_failure_logger.dart';
import 'package:nim_chatkit_ui/router/chat_route_names.dart';
import 'package:nim_contactkit_ui/contact_kit_client.dart';
import 'package:nim_conversationkit_ui/conversation_kit_client.dart';
import 'package:nim_searchkit_ui/search_kit_client.dart';
import 'package:nim_teamkit_ui/team_kit_client.dart';
import 'package:nim_chatkit/manager/ai_user_manager.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:netease_common_ui/base/default_language.dart';
import 'package:nim_chatkit/repo/config_repo.dart';
import 'package:nim_chatkit_ui/services/media_settings_service.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
// import 'package:fvp/fvp.dart' as fvp;

const String languageSystem = 'system';
const String _startupTag = 'WindowsStartup';
const Size _desktopDefaultWindowSize = Size(1300, 820);
const double _minVisibleOverlap = 80;

void _logStartupInfo(String message) {
  LogUtils.instance.i(_startupTag, message);
}

void _logStartupError(
  String message, [
  Object? error,
  StackTrace? stackTrace,
]) {
  LogUtils.instance.e(_startupTag, message, error, stackTrace);
}

/// True when [rect] overlaps any connected display by at least [_minVisibleOverlap].
/// Prevents restoring a window onto a disconnected monitor (invisible but "running").
Future<bool> _isRectVisibleOnAnyDisplay(Rect rect) async {
  if (_isLikelyInvalidDesktopRect(rect)) {
    return false;
  }
  try {
    final displays = await screenRetriever.getAllDisplays();
    if (displays.isEmpty) {
      return false;
    }
    for (final display in displays) {
      final origin = display.visiblePosition ?? Offset.zero;
      final size = display.visibleSize ?? display.size;
      if (size.width <= 0 || size.height <= 0) {
        continue;
      }
      final displayRect = Rect.fromLTWH(
        origin.dx,
        origin.dy,
        size.width,
        size.height,
      );
      final overlap = rect.intersect(displayRect);
      if (!overlap.isEmpty &&
          overlap.width >= _minVisibleOverlap &&
          overlap.height >= _minVisibleOverlap) {
        return true;
      }
    }
    return false;
  } catch (e, stack) {
    _logStartupError(
        'Display probe failed, treat rect as off-screen', e, stack);
    return false;
  }
}

Future<bool> _nativeEnsureWindowOnScreen() async {
  if (!Platform.isWindows) {
    return false;
  }
  const MethodChannel channel = MethodChannel('app.window/control');
  try {
    final moved = await channel.invokeMethod<bool>('ensureOnScreen');
    return moved == true;
  } catch (e, stack) {
    _logStartupError('native ensureOnScreen failed', e, stack);
    return false;
  }
}

Future<void> _ensureWindowOnScreen({String stage = 'ensure'}) async {
  if (!Platform.isWindows && !Platform.isMacOS) {
    return;
  }
  try {
    if (await windowManager.isMinimized()) {
      await windowManager.restore();
    }
    if (Platform.isWindows) {
      final moved = await _nativeEnsureWindowOnScreen();
      if (moved) {
        _logStartupInfo(
          'Native ensureOnScreen moved window back to primary display at $stage',
        );
        unawaited(DesktopWindowStateStore.clearWindowRect());
      }
      return;
    }
    final bounds = await windowManager.getBounds();
    if (await _isRectVisibleOnAnyDisplay(bounds)) {
      return;
    }
    _logStartupInfo(
      'Window off-screen at $stage: $bounds — recentering to primary display',
    );
    await windowManager.setSize(
      Size(
        bounds.width.clamp(
          DesktopLayoutPreferences.desktopMinWindowWidth,
          10000,
        ),
        bounds.height.clamp(540, 10000),
      ),
    );
    await windowManager.center();
  } catch (e, stack) {
    _logStartupError('ensureWindowOnScreen failed: $stage', e, stack);
  }
}

Future<void> _recoverWindowsStartupWindow(
  String stage, {
  bool nudgeViewport = false,
}) async {
  if (!Platform.isWindows) {
    return;
  }
  const MethodChannel channel = MethodChannel('app.window/control');
  try {
    await windowManager.show();
    await windowManager.focus();
    await channel.invokeMethod('activateAndFocus');
    await _ensureWindowOnScreen(stage: stage);
    if (nudgeViewport) {
      await _normalizeDesktopViewport(stage: stage);
    }
    _logStartupInfo('Startup recover succeeded: $stage');
  } catch (e, stack) {
    _logStartupError('Startup recover failed: $stage', e, stack);
  }
}

void _scheduleWindowsStartupRecovery() {
  if (!Platform.isWindows) {
    return;
  }
  _logStartupInfo('Schedule startup recovery attempts');
  // Force a real WM_SIZE after first frames are produced. Same-size
  // setSize often no-ops and leaves the stretched + blank-band surface.
  unawaited(
    Future<void>.delayed(
      const Duration(milliseconds: 120),
      () => _normalizeDesktopViewport(stage: 'startup#nudge1'),
    ),
  );
  unawaited(
    Future<void>.delayed(
      const Duration(milliseconds: 600),
      () => _normalizeDesktopViewport(stage: 'startup#nudge2'),
    ),
  );
  unawaited(
    Future<void>.delayed(
      const Duration(milliseconds: 1300),
      () => _recoverWindowsStartupWindow('startup#focus', nudgeViewport: true),
    ),
  );
}

void _reportUnhandledStartupError(Object error, StackTrace stack) {
  _logStartupError('Unhandled startup error', error, stack);
  debugPrint('[GlobalError][runZonedGuarded] $error\n$stack');
}

void _runWithGlobalGuard(Future<void> Function() bootstrap) {
  runZonedGuarded(() async {
    await bootstrap();
  }, _reportUnhandledStartupError);
}

bool _isLikelyInvalidDesktopRect(Rect rect) {
  if (!rect.left.isFinite ||
      !rect.top.isFinite ||
      !rect.width.isFinite ||
      !rect.height.isFinite) {
    return true;
  }
  if (rect.width <= 0 || rect.height <= 0) {
    return true;
  }
  if (rect.width < 300 || rect.height < 200) {
    return true;
  }
  if (Platform.isWindows && rect.left <= -10000 && rect.top <= -10000) {
    return true;
  }
  if (rect.left.abs() > 100000 || rect.top.abs() > 100000) {
    return true;
  }
  return false;
}

Future<void>? _viewportNudgeInFlight;

Future<void> _normalizeDesktopViewport({String stage = 'normalize'}) async {
  if (!Platform.isWindows) {
    return;
  }
  // Serialize nudges so overlapping startup/tray recoveries cannot wedge
  // Flutter's Windows resize sync (A→B→A under load).
  while (_viewportNudgeInFlight != null) {
    await _viewportNudgeInFlight;
  }
  final done = Completer<void>();
  _viewportNudgeInFlight = done.future;
  try {
    final size = await windowManager.getSize();
    if (size.width <= 0 || size.height <= 0) {
      _logStartupInfo('Skip viewport nudge ($stage): invalid size=$size');
      return;
    }
    // Flutter Windows can bind the swapchain to the wrong surface size on
    // cold start (stretch + blank band). Only a real size change heals it.
    await windowManager.setSize(Size(size.width + 1, size.height + 1));
    await Future<void>.delayed(const Duration(milliseconds: 32));
    await windowManager.setSize(size);
    _logStartupInfo('Viewport nudged ($stage): restored to $size');
  } catch (e, stack) {
    _logStartupError('Viewport normalize failed: $stage', e, stack);
  } finally {
    done.complete();
    if (identical(_viewportNudgeInFlight, done.future)) {
      _viewportNudgeInFlight = null;
    }
  }
}

void _installErrorFilters() {
  bool shouldIgnore(Object error) {
    final message = error.toString();
    if (message.contains('indicator-live-photos')) {
      return true;
    }
    if (message.contains('unable to open database file')) {
      return true;
    }
    return false;
  }

  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (shouldIgnore(details.exception)) {
      return;
    }
    if (previousOnError != null) {
      previousOnError(details);
    } else {
      FlutterError.presentError(details);
    }
  };

  final previousDispatcherOnError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    if (shouldIgnore(error)) {
      return true;
    }
    if (previousDispatcherOnError != null) {
      return previousDispatcherOnError(error, stack);
    }
    return false;
  };
}

void main(List<String> args) {
  _runWithGlobalGuard(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await Global.initAppInfo();
    // .addPostFrameCallback((timeStamp) {
    //   //初始化位置消息插件
    //   ChatKitLocation.instance.init(
    //       aMapAndroidKey: IMDemoConfig.AMapAndroid,
    //       aMapIOSKey: IMDemoConfig.AMapIOS,
    //       aMapWebKey: IMDemoConfig.AMapWeb);
    // });
    await LogUtils.instance.init();
    _logStartupInfo('main entered, args=$args');
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
    );
    if (args.isNotEmpty && args.first == 'multi_window') {
      _installErrorFilters();
      runApp(DesktopNotificationWindow.fromLaunchArgs(args));
      return;
    }

    if (Platform.isWindows) {
      await ImageSendFailureLogger.resetLogFileOnStartup();
    }

    if (Platform.isMacOS || Platform.isWindows) {
      _installErrorFilters();
      // fvp.registerWith(
      //   options: {
      //     'platforms': ['windows', 'macos'],
      //   },
      // );
      try {
        await windowManager.ensureInitialized();
        _logStartupInfo('windowManager initialized');
        const windowOptions = WindowOptions(
          titleBarStyle: TitleBarStyle.hidden,
        );
        windowManager.waitUntilReadyToShow(windowOptions, () async {
          _logStartupInfo('waitUntilReadyToShow callback entered');
          final desktopState = (Platform.isMacOS || Platform.isWindows)
              ? await DesktopWindowStateStore.load()
              : null;
          _logStartupInfo(
            'Loaded state: rect=${desktopState?.windowRect}, panel=${desktopState?.quickAccountPanelExpanded}',
          );
          DesktopLayoutPreferences.instance.quickAccountPanelExpanded =
              desktopState?.quickAccountPanelExpanded ?? true;
          const initialSize = _desktopDefaultWindowSize;
          await windowManager.setMinimumSize(const Size(
            DesktopLayoutPreferences.desktopMinWindowWidth,
            620,
          ));
          final savedRect = desktopState?.windowRect;
          var restoredOnScreen = false;
          if (savedRect != null) {
            final restoredRect = Rect.fromLTWH(
              savedRect.left,
              savedRect.top,
              savedRect.width < DesktopLayoutPreferences.desktopMinWindowWidth
                  ? DesktopLayoutPreferences.desktopMinWindowWidth
                  : savedRect.width,
              savedRect.height < 540 ? 540 : savedRect.height,
            );
            if (await _isRectVisibleOnAnyDisplay(restoredRect)) {
              _logStartupInfo('Restoring rect: $restoredRect');
              await windowManager.setBounds(restoredRect);
              restoredOnScreen = true;
            } else {
              _logStartupInfo(
                'Saved rect off-screen, ignore: $restoredRect',
              );
            }
          }
          if (!restoredOnScreen) {
            _logStartupInfo('Use default size: $initialSize');
            await windowManager.setSize(initialSize);
            await windowManager.center();
          }
          if (Platform.isWindows) {
            await windowManager.setTitle('G   Y   I   N   C');
          }
          _logStartupInfo('Calling windowManager.show');
          await windowManager.show();
          // Show first, then re-check with Win32 physical coordinates.
          // Mixed-DPI multi-monitor restore can pass the Dart overlap check
          // and still place the HWND off-screen.
          await _ensureWindowOnScreen(stage: 'startup#show');
          await _recoverWindowsStartupWindow('startup#0');
          _scheduleWindowsStartupRecovery();
          final size = await windowManager.getSize();
          final position = await windowManager.getPosition();
          _logStartupInfo('After show: size=$size, position=$position');
        });
      } catch (e, stack) {
        _logStartupError('Desktop startup init failed', e, stack);
      }
      runApp(const MainApp());
    } else {
      _installErrorFilters();
      runApp(const MainApp());
    }
  });
}

class MainApp extends StatefulWidget {
  const MainApp({Key? key}) : super(key: key);

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> with TrayListener {
  // AI搜索数字人账号
  final String AI_SEARCH_USER_ACCOUNT = "search";

  // AI翻译数字人账号
  final String AI_TRANSLATION_USER_ACCOUNT = "translation";

  Locale? _errorCodeLocale;
  Timer? _desktopWindowStateTimer;
  Rect? _lastTrackedWindowRect;

  bool get _isDesktop => !kIsWeb && (Platform.isWindows || Platform.isMacOS);

  Future<void> _showAndFocusMainWindow() async {
    if (kIsWeb) {
      return;
    }
    _logStartupInfo('_showAndFocusMainWindow called');
    try {
      if (await windowManager.isMinimized()) {
        await windowManager.restore();
      }
      await windowManager.show();
      await _ensureWindowOnScreen(stage: 'tray_or_notification');
      await windowManager.focus();
      if (Platform.isWindows) {
        await windowManager.setTitle('G   Y   I   N   C');
      }
    } catch (e, stack) {
      _logStartupError('_showAndFocusMainWindow failed', e, stack);
    }
    if (Platform.isWindows) {
      await _recoverWindowsStartupWindow(
        'tray_or_notification',
        nudgeViewport: true,
      );
    }
  }

  Future<void> _initTray() async {
    await trayManager.setIcon('assets/app_logo.ico');
  }

  Future<void> _refreshErrorCodeFallback(BuildContext context) async {
    final locale = Localizations.maybeLocaleOf(context);
    if (locale == null || _errorCodeLocale == locale) {
      return;
    }
    _errorCodeLocale = locale;
    await ErrorCode.load(fallback: S.of(context).errorUnknown);
  }

  ///init all plugin here
  void _initPlugins() {
    LogUtils.instance.init();
    ChatKitClient.init();
    TeamKitClient.init();
    ConversationKitClient.init();
    ContactKitClient.init();
    SearchKitClient.init();
    IMKitClient.enableAi = false;

    IMKitRouter.instance.registerRouter(
      RouterConstants.PATH_MINE_INFO_PAGE,
      (context) => UserInfoPage(),
    );
    IMKitRouter.instance.registerRouter(
      RouterConstants.PATH_TEAM_SETTING_PAGE,
      (context) => TeamSettingCustomPage(
        teamId: IMKitRouter.getArgumentFormMap<String>(context, 'teamId')!,
      ),
      cover: true,
    );
    IMKitRouter.instance.registerRouter(
      RouterConstants.PATH_USER_INFO_PAGE,
      (context) => ContactDetailCustomPage(
        accId: IMKitRouter.getArgumentFormMap<String>(context, 'accId')!,
        fromP2PChat:
            IMKitRouter.getArgumentFormMap<bool>(context, 'fromP2PChat') ??
                false,
      ),
      cover: true,
    );
    IMKitRouter.instance.registerRouter(
      RouterConstants.PATH_CHAT_COLLECTION_LIST_PAGE,
      (context) => const CollectMessagePage(),
      cover: true,
    );
    IMKitRouter.instance.registerRouter(
      ChatRouteNames.securitySettings,
      (context) => const SecuritySettingsPage(),
    );
    IMKitRouter.instance.registerRouter(
      ChatRouteNames.deviceManagement,
      (context) => const DeviceManagementPage(),
    );
  }

  ///初始化AI数字人相关配置
  void _initAIUser() {
    AIUserManager.instance.init();
    AIUserManager.instance.aiSearchUserProvider = (List<NIMAIUser> users) {
      for (var user in users) {
        if (user.accountId == AI_SEARCH_USER_ACCOUNT) {
          return user;
        }
      }
      return null;
    };
    AIUserManager.instance.aiTranslateUserProvider = (List<NIMAIUser> users) {
      for (var user in users) {
        if (user.accountId == AI_TRANSLATION_USER_ACCOUNT) {
          return user;
        }
      }
      return null;
    };
    AIUserManager.instance.aiTranslateLanguagesProvider =
        (List<NIMAIUser> users) {
      return ["简体中文", "English", "Tiếng Việt"];
    };
  }

  Uint8List? _deviceToken;

  void _updateTokenIOS() {
    if (Platform.isIOS) {
      MethodChannel(channelName).setMethodCallHandler((call) async {
        if (call.method == 'updateAPNsToken') {
          setState(() {
            _deviceToken = call.arguments as Uint8List;
          });
        }
        return null;
      });
    }
  }

  ///设置默认的语言，不设置则根据系统语言
  void _setDefaultLanguage() async {
    final saved = await ConfigRepo.getLanguage();
    if (saved?.isNotEmpty == true && saved != languageSystem) {
      CommonUIDefaultLanguage.commonDefaultLanguage = saved;
      return;
    }

    CommonUIDefaultLanguage.commonDefaultLanguage = _resolveSystemLanguage();
  }

  String _resolveSystemLanguage() {
    final systemCode =
        PlatformDispatcher.instance.locale.languageCode.toLowerCase();
    if (systemCode == 'zh' || systemCode == 'vi') {
      return systemCode;
    }
    return languageEn;
  }

  void _initDataAndStorageSettings() {
    DataAndStorageSettingsStore.load().then((config) {
      MediaSettingsService.instance.update(
        MediaSettings(
          autoDownload: config.autoDownload,
          autoPrecache: config.autoPrecache,
          autoPlayGif: config.autoPlayGif,
          autoPlayVideo: config.autoPlayVideo,
        ),
      );
    });
  }

  void _startDesktopWindowStateTracking() {
    print('[Window Tracking] Starting window state tracking');
    _desktopWindowStateTimer?.cancel();
    _desktopWindowStateTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => unawaited(_persistDesktopWindowState()),
    );
  }

  Future<void> _persistDesktopWindowState() async {
    if (!_isDesktop) {
      return;
    }
    try {
      if (await windowManager.isMinimized()) {
        return;
      }

      if (await windowManager.isMaximized() ||
          await windowManager.isFullScreen()) {
        return;
      }

      final rect = await windowManager.getBounds();
      if (_isLikelyInvalidDesktopRect(rect)) {
        print(
            '[Window State] Ignoring invalid rect from window_manager: $rect');
        return;
      }
      if (!await _isRectVisibleOnAnyDisplay(rect)) {
        print('[Window State] Ignoring off-screen rect: $rect');
        return;
      }

      if (_lastTrackedWindowRect == rect) {
        return;
      }
      print('[Window State] Saving rect: $rect');
      _lastTrackedWindowRect = rect;
      await DesktopWindowStateStore.saveWindowRect(rect);
    } catch (e) {
      print("[Window State] Error persisting window state: $e");
    }
  }

  @override
  void initState() {
    super.initState();
    _setDefaultLanguage();
    _updateTokenIOS();
    _initPlugins();
    _initAIUser();
    _initDataAndStorageSettings();
    unawaited(ErrorCode.load());
    GestureBinding.instance.resamplingEnabled = true;
    if (_isDesktop) {
      NativeToast.setOnClickHandler((userID, groupID) async {
        unawaited(_handleDesktopNotificationClick(userID, groupID));
      });
      DesktopMultiWindow.setMethodHandler((call, fromWindowId) async {
        if (call.method == 'openChat') {
          final args = call.arguments as Map?;
          await DesktopNavigatorRegistry.instance.navigator?.navigateToChat(
            userID: args?['userID'] as String?,
            groupID: args?['groupID'] as String?,
          );
        }
        return null;
      });
      trayManager.addListener(this);
      unawaited(_initTray());
      // 延迟启动窗口状态跟踪，确保窗口已完全初始化
      Future.delayed(
        const Duration(seconds: 3),
        _startDesktopWindowStateTracking,
      );
    }

    NimCore.instance.loginService.onDataSync.listen((event) async {
      if (event.type == NIMDataSyncType.nimDataSyncMain) {
        if (event.state == NIMDataSyncState.nimDataSyncStateCompleted) {
          Global.startDataSync = false;
          Global.conversationTitleNotifier.value = _resolveConversationTitle(
            NIMLoginStatus.loginStatusLogined,
          );
        } else if (event.state == NIMDataSyncState.nimDataSyncStateInSyncing) {
          Global.startDataSync = true;
          Global.conversationTitleNotifier.value =
              S.of(context).homeConversationStatusSynchronizing;
        }
      }
    });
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_refreshErrorCodeFallback(context));
  }

  Future<void> _handleDesktopNotificationClick(
    String? userID,
    String? groupID,
  ) async {
    if (!_isDesktop) {
      return;
    }
    // 列队到下一个事件循环，避免和 NativeToast 的 MethodChannel 调用产生递归 re-entrancy。
    await Future<void>.delayed(Duration.zero);
    await _showAndFocusMainWindow();
    await DesktopNavigatorRegistry.instance.navigator?.navigateToChat(
      userID: userID,
      groupID: groupID,
    );
  }

  @override
  void dispose() {
    if (_isDesktop) {
      trayManager.removeListener(this);
      unawaited(_persistDesktopWindowState());
      _desktopWindowStateTimer?.cancel();
    }
    super.dispose();
  }

  @override
  void onTrayIconMouseDown() {
    unawaited(_showAndFocusMainWindow());
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu(bringAppToFront: true);
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    if (menuItem.key == 'exit') {
      unawaited(windowManager.close());
    } else if (menuItem.key == 'show') {
      unawaited(_showAndFocusMainWindow());
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      useInheritedMediaQuery: true,
      builder: (context, child) {
        final botToastBuilder = BotToastInit();
        final theme = ThemeData(
          primaryColor: CommonColors.color_337eff,
          fontFamily: Platform.isWindows ? 'Microsoft YaHei' : null,
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: CupertinoPageTransitionsBuilder(),
              TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            },
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            elevation: 1,
            iconTheme: IconThemeData(color: CommonColors.color_333333),
            titleTextStyle: TextStyle(
              fontSize: 16,
              color: CommonColors.color_333333,
            ),
            systemOverlayStyle: SystemUiOverlayStyle.dark,
          ),
          useMaterial3: false,
        );
        return MaterialApp(
          onGenerateTitle: (BuildContext context) => Global.appName,
          navigatorKey: ChatNavigation.navigatorKey,
          localizationsDelegates: [
            S.delegate,
            CommonUILocalizations.delegate,
            ConversationKitClient.delegate,
            ChatKitClient.delegate,
            ContactKitClient.delegate,
            TeamKitClient.delegate,
            SearchKitClient.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: MediaQuery.of(
                  context,
                ).textScaler.clamp(minScaleFactor: 0.8, maxScaleFactor: 1.2),
              ),
              child: botToastBuilder(context, child),
            );
          },
          navigatorObservers: [
            BotToastNavigatorObserver(),
            IMKitRouter.instance.routeObserver,
          ],
          supportedLocales: const [Locale('en'), Locale('zh'), Locale('vi')],
          theme: theme,
          routes: IMKitRouter.instance.routes,
          home: child,
        );
      },
      child: SplashPage(deviceToken: _deviceToken),
    );
  }
}
