import 'dart:convert';
import 'dart:io';

import 'package:common/encrypt.dart';
import 'package:common/common.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:im_demo/l10n/S.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart' as ChatKitL10n;
import 'package:nim_chatkit_ui/model/red_packet_claim_tip.dart';
import 'package:nim_chatkit_ui/model/sticker_attachment.dart';
import 'package:nim_chatkit_ui/model/user_card_attachment.dart';
import 'package:nim_chatkit_ui/view/input/emoji/emoji.dart';
import 'package:nim_chatkit_ui/view/money/transfer_bubble_status_text.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:netease_common_ui/base/default_language.dart';

class _UserListFetchCacheEntry {
  _UserListFetchCacheEntry(this.future, this.expireAtMillis);

  final Future<NIMResult<List<NIMUserInfo>>> future;
  final int expireAtMillis;
}

class MessageNotificationHelper {
  MessageNotificationHelper._();

  static const String defaultNotifierAvatarAsset = 'assets/app_logo.png';
  static final BaseCacheManager _avatarCacheManager = DefaultCacheManager();
  static final UserInfoProviderAvatarInfo fallbackAvatarInfo =
      UserInfoProviderAvatarInfo(
          AvatarPathType.asset, defaultNotifierAvatarAsset);

  static const int _userListFetchTtlMs = 5000;
  static final Map<String, _UserListFetchCacheEntry> _userListFetchCache = {};

  static Future<NIMResult<List<NIMUserInfo>>> _getUserListDedup(
      List<String> accountIds) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final normalized = accountIds.toSet().toList()..sort();
    final key = normalized.join(',');
    final cached = _userListFetchCache[key];
    if (cached != null && cached.expireAtMillis > now) {
      LogUtils.instance.w('UserListDedupNotify',
          'hit count=${normalized.length} accounts=$key');
      return cached.future;
    }

    final future = NimCore.instance.userService.getUserList(normalized);
    LogUtils.instance.w(
        'UserListDedupNotify', 'miss count=${normalized.length} accounts=$key');
    _userListFetchCache[key] =
        _UserListFetchCacheEntry(future, now + _userListFetchTtlMs);

    future.whenComplete(() {
      final entry = _userListFetchCache[key];
      if (entry != null && entry.future == future) {
        _userListFetchCache.remove(key);
      }
    });

    return future;
  }

  static Future<bool> shouldSuppressNotification(NIMMessage message) async {
    if (shouldSuppressNotificationSync(message)) {
      return true;
    }
    if (message.conversationType == NIMConversationType.p2p) {
      final targetId = await resolveConversationTargetId(message.conversationId);
      if (SystemAccounts.isRegisterAccount(targetId)) {
        return true;
      }
    }
    return false;
  }

  /// Android 原生通知回调有 500ms 超时，必须走同步判断。
  static bool shouldSuppressNotificationSync(
    NIMMessage message, {
    String? nick,
  }) {
    return SystemAccounts.shouldSuppressUserNotification(message, nick: nick);
  }

  static Future<String?> buildNotifyContent(
      String? nick, NIMMessage? message) async {
    if (message == null) {
      return null;
    }
    if (shouldSuppressNotificationSync(message, nick: nick)) {
      return null;
    }

    String? displayText;
    if (message.messageType == NIMMessageType.text) {
      final raw = message.text ?? '';
      if (raw.isEmpty) {
        return null;
      }
      try {
        displayText = Encrypt.shared.decrypt(raw);
        final currentLanguage = CommonUIDefaultLanguage.commonDefaultLanguage;
        if (displayText.isNotEmpty) {
          if (currentLanguage == languageEn) {
            displayText = _replaceEmojiTags(displayText, _emojiTagEnMap);
          } else if (currentLanguage == 'vi') {
            displayText = _replaceEmojiTags(displayText, _emojiTagViMap);
          }
        }
      } catch (_) {
        displayText = raw;
      }
    } else if (message.messageType == NIMMessageType.custom) {
      final isStickerMessage = StickerAttachment.fromMessage(message) != null;
      if (isStickerMessage) {
        displayText = S.of().notificationMessageTypeSticker;
      } else {
        final isUserCardMessage = UserCardAttachment.fromMessage(message) != null;
        if (isUserCardMessage) {
          displayText = S.of().notificationMessageTypeUserCard;
        } else {
          displayText = _buildMoneyNotifyText(message);
        }
      }
    }

    if (displayText == null) {
      return null;
    }

    if (nick?.isNotEmpty == true &&
        message.conversationType != NIMConversationType.p2p) {
      return '$nick: $displayText';
    }
    return displayText;
  }

  /// Android 通知栏 ticker；返回 null 时不展示该条提醒。
  static Future<String?> buildNotifyTicker(
      String? nick, NIMMessage? message) async {
    if (message != null &&
        shouldSuppressNotificationSync(message, nick: nick)) {
      return null;
    }
    return buildNotifyContent(nick, message);
  }

  static String? _buildMoneyNotifyText(NIMMessage message) {
    String? raw;
    try {
      raw = message.attachment?.raw;
    } catch (_) {
      raw = null;
    }

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final payload = Map<String, dynamic>.from(decoded);
          if (RedPacketClaimTipData.fromPayloadMap(payload) != null) {
            return null;
          }
        }
      } catch (_) {}
    }

    final money = ChatMoneyMessage.fromAttachment(
      customMessageKey: message.text,
      raw: raw,
      fallbackSenderId: message.senderId,
      fallbackCreateTime: message.createTime,
    );
    if (money == null) {
      return null;
    }

    final l10n = ChatKitL10n.S.of();
    if (money.isRedPacket) {
      final greeting = money.title.trim().isNotEmpty
          ? money.title.trim()
          : l10n.moneyGreetingDefault;
      return l10n.moneyBriefRedPacket(greeting);
    }
    if (money.isTransfer) {
      final accountId = IMKitClient.account() ?? '';
      return transferConversationPreviewText(money, l10n, accountId);
    }
    return money.brief;
  }

  static Future<UserInfoProviderAvatarInfo?> buildAvatarForMessageNotifier(
      NIMSessionType? sessionType, String? sessionId) async {
    if (sessionId?.isNotEmpty != true) {
      return fallbackAvatarInfo;
    }
    if (SystemAccounts.isRegisterAccount(sessionId)) {
      return null;
    }
    final normalizedSessionId = sessionId!;
    final url = await _resolveAvatarUrl(sessionType, normalizedSessionId);
    if (url?.isNotEmpty == true) {
      final file = await _downloadAvatarToLocal(url!);
      if (file != null) {
        return UserInfoProviderAvatarInfo(AvatarPathType.file, file.path);
      }
    }
    return fallbackAvatarInfo;
  }

  static Future<String?> buildDisplayNameForMessageNotifier(
      String? account, String? sessionId, NIMSessionType? sessionType) async {
    if (SystemAccounts.isRegisterAccount(account) ||
        SystemAccounts.isRegisterAccount(sessionId)) {
      return null;
    }
    if (account?.isNotEmpty == true) {
      switch (sessionType) {
        case NIMSessionType.team:
        case NIMSessionType.superTeam:
          if (sessionId?.isNotEmpty == true) {
            try {
              return await getUserNickInTeam(sessionId!, account!);
            } catch (_) {}
          }
          break;
        case NIMSessionType.p2p:
          return await _getP2PDisplayName(account!);
        default:
          break;
      }
      return await _getP2PDisplayName(account!);
    }
    return null;
  }

  static Future<String?> buildTitleForMessageNotifier(
      NIMMessage? message) async {
    if (message == null) {
      return null;
    }
    if (shouldSuppressNotificationSync(message)) {
      return null;
    }
    final conversationType = message.conversationType;
    final targetId = await resolveConversationTargetId(message.conversationId);
    if (targetId == null) {
      return null;
    }

    if (conversationType == NIMConversationType.team ||
        conversationType == NIMConversationType.superTeam) {
      return await _getTeamName(targetId, conversationType) ?? targetId;
    }

    if (conversationType == NIMConversationType.p2p) {
      return await _getP2PDisplayName(targetId) ?? targetId;
    }
    return null;
  }

  static Future<MessageNotificationData?> buildLocalNotificationData(
      NIMMessage message) async {
    if (await shouldSuppressNotification(message)) {
      return null;
    }
    final conversationType = message.conversationType;
    final senderId = message.senderId;
    if (conversationType == null || senderId == null) {
      return null;
    }

    final sessionId = await resolveConversationTargetId(message.conversationId);
    if (sessionId == null) {
      return null;
    }

    final sessionType = mapConversationTypeToSessionType(conversationType);
    final displayName = sessionType != null
        ? await buildDisplayNameForMessageNotifier(
            senderId, sessionId, sessionType)
        : senderId;

    final body = await buildNotifyContent(displayName, message) ??
        _fallbackBody(message);

    if (body.trim().isEmpty) {
      return null;
    }

    final title = await buildTitleForMessageNotifier(message) ?? sessionId;

    final subtitle = (conversationType == NIMConversationType.team ||
            conversationType == NIMConversationType.superTeam)
        ? displayName
        : null;

    return MessageNotificationData(
      sessionId: sessionId,
      conversationType: conversationType,
      sessionType: sessionType,
      title: title,
      body: body,
      senderId: senderId,
      displayName: displayName,
      subtitle: subtitle,
    );
  }

  static Future<String?> resolveAvatarUrlForMessage(NIMMessage message) async {
    final conversationType = message.conversationType;
    if (conversationType == null) {
      return null;
    }

    final sessionId = await resolveConversationTargetId(message.conversationId);
    if (sessionId == null) {
      return null;
    }

    final sessionType = mapConversationTypeToSessionType(conversationType);
    if (sessionType == null) {
      return null;
    }

    return _resolveAvatarUrl(sessionType, sessionId);
  }

  static String _fallbackBody(NIMMessage message) {
    final s = S.of();
    final type = message.messageType;
    if (type == NIMMessageType.text) {
      var text = message.text;

      if (text != null && text.trim().isNotEmpty) {
        final currentLanguage = CommonUIDefaultLanguage.commonDefaultLanguage;
        if (text.isNotEmpty) {
          if (currentLanguage == languageEn) {
            text = _replaceEmojiTags(text, _emojiTagEnMap);
          } else if (currentLanguage == 'vi') {
            text = _replaceEmojiTags(text, _emojiTagViMap);
          }
        }
        return text;
      }
    }
    if (type == null) {
      return '[${s.notificationMessageTypeUnknown}]';
    }
    return '[${_messageTypeLabel(type)}]';
  }

  static NIMSessionType? mapConversationTypeToSessionType(
      NIMConversationType? conversationType) {
    switch (conversationType) {
      case NIMConversationType.p2p:
        return NIMSessionType.p2p;
      case NIMConversationType.team:
        return NIMSessionType.team;
      case NIMConversationType.superTeam:
        return NIMSessionType.superTeam;
      default:
        return null;
    }
  }

  static Future<String?> resolveConversationTargetId(
      String? conversationId) async {
    if (conversationId?.isNotEmpty == true) {
      try {
        final result = await NimCore.instance.conversationIdUtil
            .conversationTargetId(conversationId!);
        if (result.isSuccess && result.data?.isNotEmpty == true) {
          return result.data;
        }
      } catch (_) {
        return conversationId;
      }
    }
    return conversationId;
  }

  static Future<String?> _resolveAvatarUrl(
      NIMSessionType? sessionType, String sessionId) async {
    try {
      if (sessionType == NIMSessionType.team ||
          sessionType == NIMSessionType.superTeam) {
        final teamType = sessionType == NIMSessionType.superTeam
            ? NIMTeamType.typeSuper
            : NIMTeamType.typeNormal;
        final teamResult =
            await NimCore.instance.teamService.getTeamInfo(sessionId, teamType);
        if (teamResult.isSuccess) {
          final avatar = teamResult.data?.avatar;
          if (avatar?.isNotEmpty == true) {
            return avatar;
          }
        }
      } else if (sessionType == NIMSessionType.p2p) {
        final contact = await _getContact(sessionId);
        final avatar = contact?.user.avatar;
        if (avatar?.isNotEmpty == true) {
          return avatar;
        }
        final userResult = await _getUserListDedup([sessionId]);
        if (userResult.isSuccess && userResult.data?.isNotEmpty == true) {
          final info = userResult.data!.firstWhere(
              (element) => element.accountId == sessionId,
              orElse: () => userResult.data!.first);
          if (info.avatar?.isNotEmpty == true) {
            return info.avatar;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<File?> _downloadAvatarToLocal(String url) async {
    try {
      final cached = await _avatarCacheManager.getFileFromCache(url);
      if (cached?.file != null && await cached!.file.exists()) {
        return cached.file;
      }
      final file = await _avatarCacheManager.getSingleFile(url);
      if (await file.exists()) {
        return file;
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> _getP2PDisplayName(String accountId) async {
    try {
      final contact = await _getContact(accountId);
      if (contact != null) {
        return DisplayNameHelper.resolve(
          displayName: contact.getName(),
          accountId: accountId,
        );
      }
    } catch (_) {}
    try {
      final result = await _getUserListDedup([accountId]);
      if (result.isSuccess && result.data?.isNotEmpty == true) {
        final info = result.data!.firstWhere(
            (element) => element.accountId == accountId,
            orElse: () => result.data!.first);
        if (info.name?.isNotEmpty == true) {
          return DisplayNameHelper.resolve(
            displayName: info.name,
            accountId: accountId,
          );
        }
      }
    } catch (_) {}
    return DisplayNameHelper.resolve(
      displayName: accountId,
      accountId: accountId,
    );
  }

  static Future<String?> _getTeamName(
      String teamId, NIMConversationType? conversationType) async {
    final teamType = conversationType == NIMConversationType.superTeam
        ? NIMTeamType.typeSuper
        : NIMTeamType.typeNormal;
    try {
      final result =
          await NimCore.instance.teamService.getTeamInfo(teamId, teamType);
      if (result.isSuccess && result.data != null) {
        final name = result.data!.name;
        if (name.isNotEmpty) {
          return name;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<ContactInfo?> _getContact(String accountId) async {
    if (!getIt.isRegistered<ContactProvider>()) {
      return null;
    }
    try {
      return await getIt<ContactProvider>()
          .getContact(accountId, needFriend: false);
    } catch (_) {
      return null;
    }
  }
}

String _messageTypeLabel(NIMMessageType type) {
  final s = S.of();
  String msg;
  switch (type) {
    case NIMMessageType.text:
      msg = s.notificationMessageTypeText;
      break;
    case NIMMessageType.image:
      msg = s.notificationMessageTypeImage;
      break;
    case NIMMessageType.video:
      msg = s.notificationMessageTypeVideo;
      break;
    case NIMMessageType.audio:
      msg = s.notificationMessageTypeAudio;
      break;
    case NIMMessageType.location:
      msg = s.notificationMessageTypeLocation;
      break;
    case NIMMessageType.file:
      msg = s.notificationMessageTypeFile;
      break;
    case NIMMessageType.custom:
      msg = s.notificationMessageTypeCustom;
      break;
    case NIMMessageType.notification:
      msg = s.notificationMessageTypeNotification;
      break;
    case NIMMessageType.tip:
      msg = s.notificationMessageTypeTip;
      break;
    default:
      msg = s.notificationMessageTypeUnknown;
      break;
  }
  return msg;
  // final raw = type.toString();
  // final dotIndex = raw.indexOf('.');
  // if (dotIndex >= 0 && dotIndex + 1 < raw.length) {
  //   return raw.substring(dotIndex + 1);
  // }
  // return raw;
}

class MessageNotificationData {
  MessageNotificationData({
    required this.sessionId,
    required this.conversationType,
    required this.sessionType,
    required this.title,
    required this.body,
    required this.senderId,
    this.displayName,
    this.subtitle,
  });

  final String sessionId;
  final NIMConversationType conversationType;
  final NIMSessionType? sessionType;
  final String title;
  final String body;
  final String senderId;
  final String? displayName;
  final String? subtitle;
}

Map<String, String> _buildEmojiTagMap(String targetKey) {
  final result = <String, String>{};
  for (final item in emojiData) {
    final tag = item['tag'];
    final localizedTag = item[targetKey];
    if (tag is String && localizedTag is String && tag.isNotEmpty) {
      result[tag] = localizedTag;
    }
  }
  return result;
}

final Map<String, String> _emojiTagEnMap = _buildEmojiTagMap('tagEn');
final Map<String, String> _emojiTagViMap = _buildEmojiTagMap('tagVi');

String _replaceEmojiTags(String text, Map<String, String> replacements) {
  var result = text;
  replacements.forEach((sourceTag, targetTag) {
    result = result.replaceAll(sourceTag, targetTag);
  });
  return result;
}
