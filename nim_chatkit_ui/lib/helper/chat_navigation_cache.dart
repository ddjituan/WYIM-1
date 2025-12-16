class ChatNavigationCache {
  ChatNavigationCache._();

  static int? _pendingInitialUnread;

  static void setPendingInitialUnread(int? unread) {
    _pendingInitialUnread = unread;
  }

  static int? takePendingInitialUnread() {
    final value = _pendingInitialUnread;
    _pendingInitialUnread = null;
    return value;
  }
}
