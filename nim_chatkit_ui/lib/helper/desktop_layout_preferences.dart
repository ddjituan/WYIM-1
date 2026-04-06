import 'package:flutter/foundation.dart';

/// 提供桌面端布局的共享状态，比如快捷账号面板的展开情况。
class DesktopLayoutPreferences extends ChangeNotifier {
  DesktopLayoutPreferences._();

  static final DesktopLayoutPreferences instance = DesktopLayoutPreferences._();

  static const double desktopNavigationWidth = 72;
  static const double quickAccountPanelWidth = 260;
  static const double conversationSidebarWidth = 320;
  static const double splitChatMinWidth = 520;
  static const double desktopMinWindowWidth = 505;

  bool _quickAccountPanelExpanded = true;

  static bool shouldUseCompactHomeLayout({
    required double windowWidth,
    required bool quickAccountPanelExpanded,
  }) {
    final requiredWidth = desktopNavigationWidth +
        conversationSidebarWidth +
        splitChatMinWidth +
        (quickAccountPanelExpanded ? quickAccountPanelWidth : 0);
    return windowWidth < requiredWidth;
  }

  bool get quickAccountPanelExpanded => _quickAccountPanelExpanded;

  set quickAccountPanelExpanded(bool value) {
    if (_quickAccountPanelExpanded == value) {
      return;
    }
    _quickAccountPanelExpanded = value;
    notifyListeners();
  }
}
