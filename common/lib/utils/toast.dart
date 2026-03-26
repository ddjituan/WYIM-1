import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

class ChatNavigation {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
}

class ChatToast {
  static final FToast _fToast = FToast();
  static bool _inited = false;

  static void _ensureInit() {
    if (_inited) return;
    final ctx = ChatNavigation.navigatorKey.currentContext;
    if (ctx != null) {
      _fToast.init(ctx);
      _inited = true;
    }
  }

  static void init(BuildContext context) {
    _fToast.init(context);
    _inited = true;
  }

  static show(String msg) {
    _ensureInit();
    // If still没有可用的 Overlay，则回退到全局 Overlay 方案
    final overlayState = ChatNavigation.navigatorKey.currentState?.overlay;
    if (overlayState == null) {
      ChatToastManager.show(msg);
      return;
    }
    try {
      _fToast.showToast(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.0),
            color: Colors.black54,
          ),
          child: Text(msg, style: const TextStyle(color: Colors.white)),
        ),
        gravity: ToastGravity.CENTER,
        toastDuration: const Duration(seconds: 1),
      );
    } catch (_) {
      // FToast 依赖的 Overlay 不可用时，回退到全局 Overlay 或系统 toast
      if (!ChatToastManager.show(msg)) {
        Fluttertoast.showToast(
          msg: msg,
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.CENTER,
          timeInSecForIosWeb: 1,
          backgroundColor: Colors.black54,
          textColor: Colors.white,
        );
      }
    }
  }

  static toast(String msg) {
    final shown = ChatToastManager.show(msg);
    if (!shown) {
      Fluttertoast.showToast(
        msg: msg,
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.CENTER,
        timeInSecForIosWeb: 1,
        backgroundColor: Colors.black54,
        textColor: Colors.white,
      );
    }
  }
}

/// Overlay 版 Toast，忽略键盘的 viewInsets，
/// 保证在 iOS 第三方键盘等场景下也能真正居中。
class ChatToastManager {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static bool show(
    String msg, {
    Duration duration = const Duration(seconds: 1),
    Color backgroundColor = Colors.black54,
    Color textColor = Colors.white,
  }) {
    final overlayState = ChatNavigation.navigatorKey.currentState?.overlay;
    if (overlayState == null) {
      return false;
    }

    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;

    final entry = OverlayEntry(
      builder: (context) {
        final media = MediaQuery.of(context);
        // 移除 viewInsets，避免键盘影响位置计算
        return Material(
          color: Colors.transparent,
          child: MediaQuery(
            data: media.copyWith(viewInsets: EdgeInsets.zero),
            child: IgnorePointer(
              ignoring: true,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: backgroundColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          msg,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: textColor, fontSize: 14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    _entry = entry;
    overlayState.insert(entry);

    _timer = Timer(duration, () {
      try {
        entry.remove();
      } finally {
        if (_entry == entry) _entry = null;
        _timer = null;
      }
    });

    return true;
  }

  static void dismiss() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }
}
