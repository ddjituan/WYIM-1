import 'dart:io';

import 'package:flutter/material.dart';
import 'package:nim_conversationkit_ui/model/conversation_info.dart';
import 'package:nim_conversationkit_ui/view_model/conversation_view_model.dart';
import 'package:nim_core_v2/nim_core.dart';

class Global {
  static String appName = "NevaChat";
  static ConversationViewModel? conversationViewModel;
  // static String pushLanguage = 'zh';
  // static String pushLanguage = 'en';
  static String pushLanguage = 'vi';
  static String dirName = "laicaiIM";
  static String get pushContent {
    switch (pushLanguage) {
      case 'zh':
        return '你收到一条新消息';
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
      case 'vi':
        return 'Bạn có một tin nhắn mới';
      default:
        return 'You have a new message';
    }
  }

  static String addFriendMessage() {
    final locale = Platform.isWindows || Platform.isMacOS
        ? currentServerLocale
        : pushLanguage;
    switch (locale) {
      case 'zh':
        return '我们已经是好友了,现在开始聊天吧~';
      case 'vi':
        return 'Chúng ta đã là bạn, bắt đầu trò chuyện nhé~';
      default:
        return 'Nice to meet you，let\'s chat!';
    }
  }

  static String agreeFriendMessage() {
    final locale = Platform.isWindows || Platform.isMacOS
        ? currentServerLocale
        : pushLanguage;
    switch (locale) {
      case 'zh':
        return '我通过了你的好友申请，现在可以开始聊天了';
      case 'vi':
        return 'Tôi đã đồng ý lời mời kết bạn, chúng ta có thể bắt đầu trò chuyện';
      default:
        return 'I accepted your friend request. Let\'s chat!';
    }
  }

  static String aitAllText() {
    final locale = Platform.isWindows || Platform.isMacOS
        ? currentServerLocale
        : pushLanguage;
    switch (locale) {
      case 'zh':
        return '所有人';
      default:
        return 'All';
    }
  }

  static bool startDataSync = false;
  static final ValueNotifier<String> conversationTitleNotifier =
      ValueNotifier<String>('');
  static NIMLoginStatus loginStatus = NIMLoginStatus.loginStatusLogined;

  static List<ConversationInfo>? conversationList = [];
}
