import 'package:nim_core_v2/nim_core.dart';

class ChatNavigationCache {
  ChatNavigationCache._();

  static int? _pendingInitialUnread;
  static _PendingPinnedServerExtension? _pendingPinnedServerExtension;

  static void setPendingInitialUnread(int? unread) {
    _pendingInitialUnread = unread;
  }

  static int? takePendingInitialUnread() {
    final value = _pendingInitialUnread;
    _pendingInitialUnread = null;
    return value;
  }

  static void setPendingPinnedServerExtension({
    required String conversationId,
    required NIMConversationType conversationType,
    String? serverExtension,
  }) {
    _pendingPinnedServerExtension = _PendingPinnedServerExtension(
      conversationId: conversationId,
      conversationType: conversationType,
      serverExtension: serverExtension,
    );
  }

  static String? takePendingPinnedServerExtension({
    required String conversationId,
    required NIMConversationType conversationType,
  }) {
    final value = _pendingPinnedServerExtension;
    if (value == null ||
        value.conversationId != conversationId ||
        value.conversationType != conversationType) {
      return null;
    }
    _pendingPinnedServerExtension = null;
    return value.serverExtension;
  }
}

class _PendingPinnedServerExtension {
  final String conversationId;
  final NIMConversationType conversationType;
  final String? serverExtension;

  const _PendingPinnedServerExtension({
    required this.conversationId,
    required this.conversationType,
    this.serverExtension,
  });
}
