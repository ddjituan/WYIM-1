// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:common/common.dart';
import 'package:nim_chatkit/model/custom_type_constant.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';
import 'package:nim_core_v2/nim_core.dart';

class ChatUIKitCustomMessageType {
  static const int revokeNotification = 9001;
  static const int redPacketClaimTip = 9002;
}

class RevokeCustomMessageData {
  static const String _keyRevokerId = 'revokerId';
  static const String _keyRevokerName = 'revokerName';
  static const String _keyTargetId = 'targetId';
  static const String _keyTargetName = 'targetName';
  static const String _keyMessageType = 'messageType';
  static const String _keyMessageText = 'messageText';
  static const String _keyRevokeTime = 'revokeTime';

  final String revokerId;
  final String? revokerName;
  final String targetId;
  final String? targetName;
  final String messageType;
  final String? messageText;
  final int revokeTime;

  const RevokeCustomMessageData({
    required this.revokerId,
    required this.revokerName,
    required this.targetId,
    required this.targetName,
    required this.messageType,
    required this.messageText,
    required this.revokeTime,
  });

  static Map<String, dynamic> buildAttachment({
    required String revokerId,
    required String? revokerName,
    required String targetId,
    required String? targetName,
    required String messageType,
    String? messageText,
    required int revokeTime,
  }) {
    final Map<String, dynamic> data = {
      _keyRevokerId: revokerId,
      _keyRevokerName: revokerName,
      _keyTargetId: targetId,
      _keyTargetName: targetName,
      _keyMessageType: messageType,
      _keyMessageText: messageText,
      _keyRevokeTime: revokeTime,
    };
    data.removeWhere((key, value) {
      if (value == null) {
        return true;
      }
      if (value is String) {
        return value.isEmpty;
      }
      return false;
    });
    return {
      CustomMessageKey.type: ChatUIKitCustomMessageType.revokeNotification,
      CustomMessageKey.data: data,
    };
  }

  static RevokeCustomMessageData? fromMessage(NIMMessage message) {
    if (message.messageType != NIMMessageType.custom) {
      return null;
    }
    final raw = message.attachment?.raw;
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      return _fromDecodedPayload(decoded);
    } catch (_) {
      return null;
    }
  }

  static RevokeCustomMessageData? fromPayloadMap(Map<String, dynamic> payload) {
    return _fromDecodedPayload(payload);
  }

  static RevokeCustomMessageData? _fromDecodedPayload(dynamic decoded) {
    if (decoded is! Map) {
      return null;
    }
    if (decoded[CustomMessageKey.type] !=
        ChatUIKitCustomMessageType.revokeNotification) {
      return null;
    }
    final payload = decoded[CustomMessageKey.data];
    if (payload is! Map) {
      return null;
    }
    return _fromDataMap(payload.cast<String, dynamic>());
  }

  static RevokeCustomMessageData? _fromDataMap(Map<String, dynamic> data) {
    final revokerId = data[_keyRevokerId] as String?;
    final targetId = data[_keyTargetId] as String?;
    final messageType = data[_keyMessageType] as String?;
    final revokeTime = data[_keyRevokeTime] as int?;
    if (revokerId == null || targetId == null || messageType == null) {
      return null;
    }
    return RevokeCustomMessageData(
      revokerId: revokerId,
      revokerName: data[_keyRevokerName] as String?,
      targetId: targetId,
      targetName: data[_keyTargetName] as String?,
      messageType: messageType,
      messageText: data[_keyMessageText] as String?,
      revokeTime: revokeTime ?? 0,
    );
  }

  String buildNormalDisplayText({
    required ChatKitClientLocalizations i18n,
    String? viewerAccountId,
  }) {
    final contentLabel = _describeMessage(i18n);
    final bool revokerIsTarget = revokerId == targetId;
    final bool viewerIsRevoker =
        viewerAccountId != null && viewerAccountId == revokerId;
    final bool viewerIsTarget =
        viewerAccountId != null && viewerAccountId == targetId;
    final String revokerDisplay = _displayNameFor(
        nickname: revokerName,
        fallbackId: revokerId,
        isViewer: viewerIsRevoker,
        i18n: i18n);
    final String targetDisplay = _displayNameFor(
        nickname: targetName,
        fallbackId: targetId,
        isViewer: viewerIsTarget,
        i18n: i18n);
    if (revokerIsTarget) {
      if (viewerIsRevoker) {
        return i18n.chatMessageRevokeSelfTip(contentLabel);
      }
      return i18n.chatMessageRevokeUserTip(revokerDisplay, contentLabel);
    }
    return i18n.chatMessageRevokeUserTip(targetDisplay, contentLabel);
  }

  String buildDisplayText({
    required ChatKitClientLocalizations i18n,
    String? viewerAccountId,
  }) {
    final contentLabel = _describeMessage(i18n);
    final bool revokerIsTarget = revokerId == targetId;
    final bool viewerIsRevoker =
        viewerAccountId != null && viewerAccountId == revokerId;
    final bool viewerIsTarget =
        viewerAccountId != null && viewerAccountId == targetId;
    final String revokerDisplay = _displayNameFor(
        nickname: revokerName,
        fallbackId: revokerId,
        isViewer: viewerIsRevoker,
        i18n: i18n);
    final String targetDisplay = _displayNameFor(
        nickname: targetName,
        fallbackId: targetId,
        isViewer: viewerIsTarget,
        i18n: i18n);
    if (revokerIsTarget) {
      if (viewerIsRevoker) {
        return i18n.chatMessageRevokeSelfTip(contentLabel);
      }
      return i18n.chatMessageRevokeUserTip(revokerDisplay, contentLabel);
    }
    return i18n.chatMessageRevokedOperatorTip(
        revokerDisplay, targetDisplay, contentLabel);
  }

  String _displayNameFor({
    required String? nickname,
    required String fallbackId,
    required bool isViewer,
    required ChatKitClientLocalizations i18n,
  }) {
    if (isViewer) {
      return _selfPronoun(i18n);
    }
    return DisplayNameHelper.resolve(
      displayName: nickname,
      accountId: fallbackId,
    );
  }

  String _selfPronoun(ChatKitClientLocalizations i18n) {
    return i18n.chatPronounSelf;
  }

  String _describeMessage(ChatKitClientLocalizations i18n) {
    final messageTypeEnum = _messageTypeFromString(messageType);
    switch (messageTypeEnum) {
      case NIMMessageType.text:
        return i18n.chatMessageRevokedContentText;
      case NIMMessageType.image:
        return i18n.chatMessageRevokedContentImage;
      case NIMMessageType.audio:
        return i18n.chatMessageRevokedContentAudio;
      case NIMMessageType.video:
        return i18n.chatMessageRevokedContentVideo;
      case NIMMessageType.file:
        return i18n.chatMessageRevokedContentFile;
      case NIMMessageType.location:
        return i18n.chatMessageRevokedContentLocation;
      case NIMMessageType.call:
        return i18n.chatMessageRevokedContentCall;
      case NIMMessageType.custom:
        if (messageText == kCustomMessageStickerKey) {
          return i18n.chatMessageRevokedContentSticker;
        }
        return i18n.chatMessageRevokedContentGeneric;
      default:
        return i18n.chatMessageRevokedContentGeneric;
    }
  }

  static NIMMessageType? _messageTypeFromString(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return NIMMessageType.values
        .firstWhereOrNull((element) => element.name == raw);
  }
}
