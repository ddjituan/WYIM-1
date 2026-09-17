// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/utils/display_name_helper.dart';
import 'package:netease_common_ui/extension.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/manager/ai_user_manager.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_core_v2/nim_core.dart';

class ConversationInfo {
  NIMConversation conversation;
  String? _targetId;
  bool haveBeenAit = false;
  String? _nickName;
  String? _cachedDisplayName;
  bool _displayNameResolved = false;

  ///是否在线，只有P2P 有效
  bool isOnline = false;

  ConversationInfo(this.conversation) {
    _targetId =
        ChatKitUtils.getConversationTargetId(this.conversation.conversationId);
  }

  String get targetId {
    return _targetId!;
  }

  setNickName(String? nick) {
    this._nickName = nick;
    final resolved = nick?.trim();
    if (resolved != null &&
        resolved.isNotEmpty &&
        !_isMaskedDisplayName(resolved)) {
      _cachedDisplayName = resolved;
    }
  }

  void cacheDisplayName(String? name) {
    final resolved = name?.trim();
    if (resolved == null ||
        resolved.isEmpty ||
        resolved == targetId ||
        _isMaskedDisplayName(resolved)) {
      return;
    }
    _cachedDisplayName = resolved;
  }

  void markDisplayNameResolved() {
    _displayNameResolved = true;
  }

  void refreshCachedDisplayName({bool markResolved = false}) {
    if (conversation.type == NIMConversationType.p2p) {
      final resolved = _resolveP2PDisplayName();
      if (resolved != null) {
        _cachedDisplayName = resolved;
      }
    } else {
      final resolved = _resolveTeamDisplayName();
      if (resolved != null) {
        _cachedDisplayName = resolved;
      }
    }
    if (markResolved) {
      _displayNameResolved = true;
    }
  }

  bool _isMaskedDisplayName(String name) {
    return name == DisplayNameHelper.maskAccount(targetId);
  }

  String? _resolveP2PDisplayName() {
    final contact = getIt<ContactProvider>().getContactInCache(targetId);
    if (contact != null) {
      final name = DisplayNameHelper.resolveFromContact(
        alias: contact.friend?.alias,
        nickname: contact.user.name,
        accountId: targetId,
      );
      if (!_isMaskedDisplayName(name)) {
        return name;
      }
    }

    final remark = _nickName?.trim();
    if (remark?.isNotEmpty == true && !_isMaskedDisplayName(remark!)) {
      return remark;
    }

    final conversationName = conversation.name?.trim();
    if (conversationName?.isNotEmpty == true &&
        conversationName != targetId &&
        !_isMaskedDisplayName(conversationName!)) {
      return conversationName;
    }

    return null;
  }

  String? _resolveTeamDisplayName() {
    final remark = _nickName?.trim();
    if (remark?.isNotEmpty == true) {
      return remark;
    }
    final conversationName = conversation.name?.trim();
    if (conversationName?.isNotEmpty == true) {
      return conversationName;
    }
    return null;
  }

  String _maskedTargetId() {
    return DisplayNameHelper.maskAccount(targetId);
  }

  String getName() {
    if (conversation.type == NIMConversationType.p2p) {
      // 联系人缓存（含备注）更新后应优先于已缓存的昵称展示。
      final resolved = _resolveP2PDisplayName();
      if (resolved != null) {
        _cachedDisplayName = resolved;
        return resolved;
      }

      final cached = _cachedDisplayName?.trim();
      if (cached?.isNotEmpty == true && !_isMaskedDisplayName(cached!)) {
        return cached!;
      }

      if (!_displayNameResolved) {
        final conversationName = conversation.name?.trim();
        if (conversationName?.isNotEmpty == true &&
            conversationName != targetId &&
            !_isMaskedDisplayName(conversationName!)) {
          return conversationName!;
        }
        return _maskedTargetId();
      }

      return _maskedTargetId();
    }

    final cached = _cachedDisplayName?.trim();
    if (cached?.isNotEmpty == true) {
      return cached!;
    }

    final resolved = _resolveTeamDisplayName();
    if (resolved != null) {
      _cachedDisplayName = resolved;
      return resolved;
    }

    return _maskedTargetId();
  }

  String? getAvatar() {
    if (conversation.avatar?.isNotEmpty != true &&
        AIUserManager.instance.isAIUser(targetId)) {
      return AIUserManager.instance.getAIUserById(targetId)?.avatar;
    }
    return conversation.avatar;
  }

  bool isStickTop() {
    return this.conversation.stickTop;
  }

  bool isMute() {
    return this.conversation.mute;
  }

  NIMLastMessage? getLastMessage() {
    return conversation.lastMessage;
  }

  String getFormatTime() {
    // 使用空安全操作符来安全地访问嵌套属性
    final formattedTime =
        conversation.lastMessage?.messageRefer?.createTime?.formatDateTime();

    // 如果 formattedTime 是非空的，返回它；否则返回空字符串
    return formattedTime ?? '';
  }

  NIMMessageAttachment? getLastAttachment() {
    return this.conversation.lastMessage?.attachment;
  }

  String getConversationId() {
    return conversation.conversationId;
  }

  NIMConversationType getConversationType() {
    return conversation.type;
  }

  int getUnreadCount() {
    return conversation.unreadCount ?? 0;
  }

  bool isSame(ConversationInfo info) {
    return this.getConversationId() == info.getConversationId();
  }

  @override
  String toString() {
    return 'conversation:${conversation.toJson()}';
  }
}
