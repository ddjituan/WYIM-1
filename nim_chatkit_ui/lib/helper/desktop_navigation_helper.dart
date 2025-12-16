import 'package:nim_core_v2/nim_core.dart';

abstract class DesktopChatNavigator {
  Future<void> navigateToChat({
    String? userID,
    String? groupID,
    String? conversationId,
    NIMConversationType? conversationType,
    NIMMessage? anchor,
  });
}

class DesktopNavigatorRegistry {
  DesktopNavigatorRegistry._();

  static final DesktopNavigatorRegistry instance = DesktopNavigatorRegistry._();

  DesktopChatNavigator? _navigator;

  DesktopChatNavigator? get navigator => _navigator;

  void register(DesktopChatNavigator navigator) {
    _navigator = navigator;
  }

  void unregister(DesktopChatNavigator navigator) {
    if (identical(_navigator, navigator)) {
      _navigator = null;
    }
  }

  Future<void> navigateToChat({
    String? userID,
    String? groupID,
    String? conversationId,
    NIMConversationType? conversationType,
    NIMMessage? anchor,
  }) async {
    await _navigator?.navigateToChat(
      userID: userID,
      groupID: groupID,
      conversationId: conversationId,
      conversationType: conversationType,
      anchor: anchor,
    );
  }
}
