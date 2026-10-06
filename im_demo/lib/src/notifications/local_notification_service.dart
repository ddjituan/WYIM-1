import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:laicai_chat/desktop/native_toast.dart';
import 'package:laicai_chat/src/notifications/message_notification_helper.dart';
import 'package:laicai_chat/src/notifications/notification_and_sound_settings.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit_ui/model/red_packet_claim_tip.dart';
import 'package:nim_chatkit_ui/model/revoke_custom_message.dart';
import 'package:nim_core_v2/nim_core.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<MessageNotificationPayload> _responseController =
      StreamController<MessageNotificationPayload>.broadcast();

  Future<void>? _initialization;
  bool _permissionsGranted = false;
  MessageNotificationPayload? _initialPayload;
  DateTime? _lastWindowsNotificationAt;

  Stream<MessageNotificationPayload> get responses =>
      _responseController.stream;

  Future<void> init() {
    if (!_isSupportedPlatform) {
      return Future<void>.value();
    }
    _initialization ??= _initializeInternal();
    return _initialization!;
  }

  bool get _isSupportedPlatform => Platform.isIOS || Platform.isWindows;

  Future<void> _initializeInternal() async {
    if (Platform.isIOS) {
      await _initializeIOS();
      return;
    }
    if (Platform.isWindows) {
      _permissionsGranted = true;
      _initialPayload = null;
    }
  }

  static const Duration _windowsNotificationThrottle = Duration(seconds: 2);

  Future<void> _initializeIOS() async {
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    final initializationSettings = const InitializationSettings(
      iOS: iosSettings,
    );

    await _plugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      final payloadString = launchDetails?.notificationResponse?.payload;
      _initialPayload = MessageNotificationPayload.fromPayload(payloadString);
    }

    final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (iosPlugin != null) {
      final granted = await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      _permissionsGranted = granted ?? false;
    } else {
      _permissionsGranted = false;
    }
  }

  Future<MessageNotificationPayload?> getInitialNotification() async {
    if (!_isSupportedPlatform) {
      return null;
    }
    await init();
    final payload = _initialPayload;
    _initialPayload = null;
    return payload;
  }

  Future<void> showIncomingMessage(NIMMessage message) async {
    if (!_isSupportedPlatform) {
      return;
    }
    if (SystemAccounts.shouldSuppressUserNotification(message)) {
      return;
    }
    await init();
    if (!_permissionsGranted) {
      return;
    }

    final isRevokeMessage = message.messageType == NIMMessageType.custom &&
        RevokeCustomMessageData.fromMessage(message) != null;
    if (isRevokeMessage) {
      return;
    }
    final isClaimTip = message.messageType == NIMMessageType.custom &&
        RedPacketClaimTipData.fromMessage(message) != null;
    if (isClaimTip) {
      return;
    }

    final data =
        await MessageNotificationHelper.buildLocalNotificationData(message);
    if (data == null) {
      return;
    }
    if (await _shouldSkip(message, data)) {
      return;
    }

    final config = await NotificationAndSoundSettingsStore.load();
    final lifecycleState = WidgetsBinding.instance.lifecycleState;
    final bool isForeground;
    if (lifecycleState == null) {
      isForeground = true;
    } else {
      isForeground = lifecycleState == AppLifecycleState.resumed ||
          lifecycleState == AppLifecycleState.inactive;
    }

    final _NotificationBehavior behavior =
        _resolveBehavior(config, data, isForeground);
    if (!behavior.shouldNotify) {
      return;
    }

    final payload = MessageNotificationPayload(
      sessionId: data.sessionId,
      sessionType: _conversationTypeToValue(data.conversationType),
      messageClientId: message.messageClientId,
    );

    if (Platform.isWindows) {
      await _showWindowsNativeToast(
        message: message,
        data: data,
      );
      return;
    }

    final notificationId = _resolveNotificationId(message);

    final notificationDetails = NotificationDetails(
      iOS: DarwinNotificationDetails(
        presentAlert: behavior.presentAlert,
        presentBadge: false,
        presentSound: behavior.presentSound,
        subtitle: data.subtitle,
        threadIdentifier: data.sessionId,
      ),
    );

    try {
      await _plugin.show(
        notificationId,
        data.title,
        data.body,
        notificationDetails,
        payload: payload.toJsonString(),
      );
    } on PlatformException catch (e) {
      if (kDebugMode) {
        debugPrint('local notification show failed: $e');
      }
    }
  }

  Future<bool> _shouldSkip(
      NIMMessage message, MessageNotificationData data) async {
    if (SystemAccounts.shouldSuppressUserNotification(message)) {
      return true;
    }
    final account = IMKitClient.account();
    if (account != null && account == data.senderId) {
      return true;
    }
    final type = message.messageType;
    if (type == NIMMessageType.notification) {
      return true;
    }
    if (!Platform.isWindows) {
      return false;
    }
    if (message.conversationType == NIMConversationType.team) {
      final teamId = message.receiverId;
      final members = await NimCore.instance.teamService.getTeamMemberList(
          teamId!,
          NIMTeamType.typeNormal,
          NIMTeamMemberQueryOption(
              roleQueryType:
                  NIMTeamMemberRoleQueryType.memberRoleQueryTypeManager));
      if (members.data?.memberList
              ?.where((m) =>
                  m.accountId == account &&
                  m.memberRole == NIMTeamMemberRole.memberRoleNormal)
              .isNotEmpty ==
          true) {
        return true;
      }
    }
    return false;
  }

  int _resolveNotificationId(NIMMessage message) {
    final clientId = message.messageClientId;
    if (clientId?.isNotEmpty == true) {
      return clientId.hashCode;
    }
    final serverId = message.messageServerId;
    if (serverId?.isNotEmpty == true) {
      return serverId.hashCode;
    }
    return DateTime.now().millisecondsSinceEpoch.remainder(0x7fffffff);
  }

  String _conversationTypeToValue(NIMConversationType type) {
    switch (type) {
      case NIMConversationType.p2p:
        return 'p2p';
      case NIMConversationType.team:
        return 'team';
      case NIMConversationType.superTeam:
        return 'superTeam';
      default:
        return 'unknown';
    }
  }

  void _handleNotificationResponse(NotificationResponse response) {
    final payload = MessageNotificationPayload.fromPayload(response.payload);
    if (payload != null) {
      _responseController.add(payload);
    }
  }

  _NotificationBehavior _resolveBehavior(
    NotificationAndSoundConfig config,
    MessageNotificationData data,
    bool isForeground,
  ) {
    final isGroupConversation =
        data.conversationType == NIMConversationType.team ||
            data.conversationType == NIMConversationType.superTeam;

    if (isForeground) {
      if (!config.foregroundNotification) {
        return _NotificationBehavior.skip();
      }
      final allowSession =
          isGroupConversation ? config.foregroundGroup : config.foregroundC2C;
      if (!allowSession) {
        return _NotificationBehavior.skip();
      }
      final presentAlert = true;
      final presentSound = config.foregroundSound;
      return _NotificationBehavior(
        presentAlert: presentAlert,
        presentSound: presentSound,
      );
    }

    if (!config.backgroundNotification) {
      return _NotificationBehavior.skip();
    }
    final allowSession =
        isGroupConversation ? config.backgroundGroup : config.backgroundC2C;
    if (!allowSession) {
      return _NotificationBehavior.skip();
    }
    final presentAlert = true;
    final presentSound = config.backgroundSound;
    return _NotificationBehavior(
      presentAlert: presentAlert,
      presentSound: presentSound,
    );
  }

  bool _shouldThrottleWindowsNotification() {
    final lastShown = _lastWindowsNotificationAt;
    if (lastShown == null) {
      return false;
    }
    return DateTime.now().difference(lastShown) < _windowsNotificationThrottle;
  }

  Future<void> _showWindowsNativeToast({
    required NIMMessage message,
    required MessageNotificationData data,
  }) async {
    if (_shouldThrottleWindowsNotification()) {
      return;
    }

    String? avatarUrl;
    try {
      avatarUrl = await MessageNotificationHelper.resolveAvatarUrlForMessage(
        message,
      );
    } catch (_) {
      avatarUrl = null;
    }

    String? senderId;
    if (message.conversationType == NIMConversationType.p2p) {
      senderId = data.sessionId;
    } else {
      senderId = message.senderId;
    }

    String? groupId;
    if (message.conversationType == NIMConversationType.team ||
        message.conversationType == NIMConversationType.superTeam) {
      groupId = data.sessionId;
    }

    try {
      _lastWindowsNotificationAt = DateTime.now();
      await NativeToast.show(
        title: data.title,
        text: data.body,
        userID: groupId == null ? senderId : null,
        groupID: groupId,
        durationMs: 5000,
        isDark: WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
        avatar: avatarUrl,
      );
    } catch (error, stackTrace) {
      debugPrint('Native toast failed: $error\n$stackTrace');
    }
  }
}

class _NotificationBehavior {
  const _NotificationBehavior({
    required this.presentAlert,
    required this.presentSound,
  });

  final bool presentAlert;
  final bool presentSound;

  bool get shouldNotify => presentAlert || presentSound;

  factory _NotificationBehavior.skip() =>
      const _NotificationBehavior(presentAlert: false, presentSound: false);
}

class MessageNotificationPayload {
  const MessageNotificationPayload({
    required this.sessionId,
    required this.sessionType,
    this.messageClientId,
  });

  final String sessionId;
  final String sessionType;
  final String? messageClientId;

  Map<String, dynamic> toJson() => {
        'sessionId': sessionId,
        'sessionType': sessionType,
        if (messageClientId?.isNotEmpty == true)
          'messageClientId': messageClientId,
      };

  String toJsonString() => jsonEncode(toJson());

  Map<String, String> toNavigationArguments() => {
        'sessionId': sessionId,
        'sessionType': sessionType,
      };

  static MessageNotificationPayload? fromPayload(String? payload) {
    if (payload == null || payload.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(payload) as Map<String, dynamic>;
      final sessionId = decoded['sessionId'] as String?;
      final sessionType = decoded['sessionType'] as String?;
      final clientId = decoded['messageClientId'] as String?;
      if (sessionId == null || sessionType == null) {
        return null;
      }
      return MessageNotificationPayload(
        sessionId: sessionId,
        sessionType: sessionType,
        messageClientId: clientId,
      );
    } catch (_) {
      return null;
    }
  }
}
