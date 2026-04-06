import 'package:flutter/services.dart';

/// 窗口状态工具类 - 通过手动记录来追踪窗口信息
class NativeWindowUtils {
  static const MethodChannel _windowChannel =
      MethodChannel('app.window/control');

  /// 从原生端读取当前窗口矩形，返回 null 表示读取失败。
  static Future<Rect?> getWindowRect() async {
    try {
      final result =
          await _windowChannel.invokeMethod<List<dynamic>>('getWindowRect');
      if (result == null || result.length < 4) {
        return null;
      }

      final left = (result[0] as num).toDouble();
      final top = (result[1] as num).toDouble();
      final width = (result[2] as num).toDouble();
      final height = (result[3] as num).toDouble();

      if (width <= 0 || height <= 0) {
        return null;
      }
      return Rect.fromLTWH(left, top, width, height);
    } catch (_) {
      return null;
    }
  }

  /// 使用 bitsdojo_window 设置窗口大小和位置
  /// 这个可能无法正确读取，但设置时我们记录值
  static Rect? _lastSetRect;

  static Rect? get lastSetRect => _lastSetRect;

  /// 记录最后设置的窗口矩形
  static void recordWindowRect(Rect rect) {
    _lastSetRect = rect;
    print('[NativeWindowUtils] Recorded window rect: $rect');
  }
}
