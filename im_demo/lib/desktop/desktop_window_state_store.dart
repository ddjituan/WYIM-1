import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DesktopWindowState {
  const DesktopWindowState({
    this.windowRect,
    this.quickAccountPanelExpanded = true,
  });

  final Rect? windowRect;
  final bool quickAccountPanelExpanded;
}

class DesktopWindowStateStore {
  DesktopWindowStateStore._();

  static const String _windowStateSourceValue = 'window_manager_v1';
  static const String _windowLeftKey = 'desktop.window.left';
  static const String _windowTopKey = 'desktop.window.top';
  static const String _windowWidthKey = 'desktop.window.width';
  static const String _windowHeightKey = 'desktop.window.height';
  static const String _windowStateSourceKey = 'desktop.window.state.source';
  static const String _quickAccountPanelExpandedKey =
      'desktop.quick_account_panel.expanded';

  static Future<DesktopWindowState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final left = prefs.getDouble(_windowLeftKey);
    final top = prefs.getDouble(_windowTopKey);
    final width = prefs.getDouble(_windowWidthKey);
    final height = prefs.getDouble(_windowHeightKey);
    final stateSource = prefs.getString(_windowStateSourceKey);
    final quickAccountPanelExpanded =
        prefs.getBool(_quickAccountPanelExpandedKey) ?? true;

    Rect? windowRect;
    if (stateSource == _windowStateSourceValue &&
        left != null &&
        top != null &&
        width != null &&
        height != null) {
      if (width > 0 && height > 0) {
        windowRect = Rect.fromLTWH(left, top, width, height);
      }
    }

    return DesktopWindowState(
      windowRect: windowRect,
      quickAccountPanelExpanded: quickAccountPanelExpanded,
    );
  }

  static Future<void> saveWindowRect(Rect rect) async {
    if (rect.width <= 0 || rect.height <= 0) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await Future.wait<void>([
      prefs.setDouble(_windowLeftKey, rect.left),
      prefs.setDouble(_windowTopKey, rect.top),
      prefs.setDouble(_windowWidthKey, rect.width),
      prefs.setDouble(_windowHeightKey, rect.height),
      prefs.setString(_windowStateSourceKey, _windowStateSourceValue),
    ]);
  }

  static Future<void> saveQuickAccountPanelExpanded(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_quickAccountPanelExpandedKey, value);
  }

  static Future<void> clearWindowRect() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait<void>([
      prefs.remove(_windowLeftKey),
      prefs.remove(_windowTopKey),
      prefs.remove(_windowWidthKey),
      prefs.remove(_windowHeightKey),
      prefs.remove(_windowStateSourceKey),
    ]);
  }
}
