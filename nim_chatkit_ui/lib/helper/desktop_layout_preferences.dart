import 'package:flutter/foundation.dart';

/// 提供桌面端布局的共享状态，比如快捷账号面板的展开情况。
class DesktopLayoutPreferences extends ChangeNotifier {
  DesktopLayoutPreferences._();

  static final DesktopLayoutPreferences instance = DesktopLayoutPreferences._();

  bool _quickAccountPanelExpanded = false;

  bool get quickAccountPanelExpanded => _quickAccountPanelExpanded;

  set quickAccountPanelExpanded(bool value) {
    if (_quickAccountPanelExpanded == value) {
      return;
    }
    _quickAccountPanelExpanded = value;
    notifyListeners();
  }
}
