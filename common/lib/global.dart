import 'package:flutter/material.dart';
import 'package:nim_conversationkit_ui/view_model/conversation_view_model.dart';

class Global {
  static ConversationViewModel? conversationViewModel;
  static String pushLanguage = 'zh';
  // static String pushLanguage = 'en';
  // static String pushLanguage = 'vi';
  static String get pushContent {
    switch (pushLanguage) {
      case 'zh':
        return '你收到一条新消息';
      case 'en':
        return 'You have a new message';
      case 'vi':
        return 'Bạn có một tin nhắn mới';
      default:
        return '你收到一条新消息';
    }
  }

  static bool startDataSync = false;
  static final ValueNotifier<String> conversationTitleNotifier =
      ValueNotifier<String>('');
}
