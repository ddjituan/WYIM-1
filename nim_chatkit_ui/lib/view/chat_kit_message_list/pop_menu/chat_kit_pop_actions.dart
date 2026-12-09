// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:nim_chatkit/services/message/chat_message.dart';

class PopMenuAction {
  bool Function(ChatMessage message)? onMessageCopy;

  bool Function(ChatMessage message)? onMessageCopyData;

  bool Function(ChatMessage message)? onMessageCopyText;

  bool Function(ChatMessage message)? onMessageCopyMoneyAnalysis;

  bool Function(ChatMessage message)? onMessageSave;

  bool Function(ChatMessage message)? onMessageReply;

  bool Function(ChatMessage message)? onMessageEdit;

  bool Function(ChatMessage message)? onMessageForward;

  bool Function(ChatMessage message, bool isCancel)? onMessagePin;

  bool Function(ChatMessage message)? onMessageMultiSelect;

  bool Function(ChatMessage message)? onMessageCollect;

  bool Function(ChatMessage message)? onMessageDelete;

  bool Function(ChatMessage message)? onMessageRevoke;

  bool Function(bool isVoiceFromSpeaker)? onVoiceSpeakerSwitch;

  bool Function(ChatMessage message, String reaction)? onMessageQuickReaction;

  bool Function(ChatMessage message)? onMessageReadStatus;

  bool Function(ChatMessage message)? onMessageTranslate;

  bool Function(ChatMessage message)? onMessageCancelTranslate;

  bool Function(ChatMessage message)? onMessageVoiceToText;

  bool Function(ChatMessage message)? onMessageCancelVoiceToText;

  bool Function(ChatMessage message)? onMessageLocate;

  PopMenuAction(
      {this.onMessageCollect,
      this.onMessageCopy,
      this.onMessageCopyData,
      this.onMessageCopyText,
      this.onMessageCopyMoneyAnalysis,
      this.onMessageSave,
      this.onMessageReply,
      this.onMessageEdit,
      this.onMessageForward,
      this.onMessagePin,
      this.onMessageMultiSelect,
      this.onMessageDelete,
      this.onMessageRevoke,
      this.onVoiceSpeakerSwitch,
      this.onMessageQuickReaction,
      this.onMessageReadStatus,
      this.onMessageTranslate,
      this.onMessageCancelTranslate,
      this.onMessageVoiceToText,
      this.onMessageCancelVoiceToText,
      this.onMessageLocate});
}
