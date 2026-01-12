import 'package:flutter/material.dart';
import 'package:nim_conversationkit_ui/view_model/conversation_view_model.dart';
import 'package:nim_core_v2/nim_core.dart';

class Global {
  static String appName = "TFChat";
  static ConversationViewModel? conversationViewModel;
  // static String pushLanguage = 'zh';
  // static String pushLanguage = 'en';
  static String pushLanguage = 'vi';
  static String get pushContent {
    switch (pushLanguage) {
      case 'zh':
        return '你收到一条新消息';
      case 'en':
        return 'You have a new message';
      case 'vi':
        return 'Bạn có một tin nhắn mới';
      default:
        return 'You have a new message';
    }
  }

  static String? currentServerLocale;
  static String pushContentByLocale() {
    switch (currentServerLocale?.toLowerCase()) {
      case 'zh':
        return '你收到一条新消息';
      case 'en':
        return 'You have a new message';
      case 'vi':
        return 'Bạn có một tin nhắn mới';
      default:
        return 'You have a new message';
    }
  }

  static bool startDataSync = false;
  static final ValueNotifier<String> conversationTitleNotifier =
      ValueNotifier<String>('');
  static NIMLoginStatus loginStatus = NIMLoginStatus.loginStatusLogined;
}
