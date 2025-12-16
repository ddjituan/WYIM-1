import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class ChatMediaSizeHelper {
  static const double _fallbackWidth = 266;
  static const double _fallbackHeight = 200;
  static const double _minWidth = 120;
  static const double _desktopMaxWidth = 300;
  static const double _mobileWidthDivisor = 1.7;

  static Size resolve({
    required BuildContext context,
    double? width,
    double? height,
  }) {
    final double maxWidth = _isDesktop
        ? _desktopMaxWidth
        : (MediaQuery.of(context).size.width / _mobileWidthDivisor);

    double baseWidth = (width ?? _fallbackWidth).toDouble();
    double baseHeight = (height ?? _fallbackHeight).toDouble();

    if (baseWidth <= 0 || baseHeight <= 0) {
      baseWidth = _fallbackWidth;
      baseHeight = _fallbackHeight;
    }

    // 原始尺寸过小（例如 44x44）时保持原比例展示，避免被强行放大至标准气泡宽度。
    final bool isTiny =
        baseWidth <= _minWidth && baseHeight <= _minWidth && width != null;
    if (isTiny) {
      return Size(baseWidth, baseHeight);
    }

    final double ratio = baseHeight / baseWidth;

    double displayWidth;
    if (ratio <= 1.4) {
      displayWidth = maxWidth;
      final double x = 1 - (ratio - 1);
      if (x > 0) {
        displayWidth = displayWidth * (x * 1.3);
      }
    } else {
      displayWidth = maxWidth * 0.56;
    }

    displayWidth = displayWidth.clamp(_minWidth, maxWidth).toDouble();
    final double displayHeight = baseHeight * (displayWidth / baseWidth);

    return Size(displayWidth, displayHeight);
  }

  static bool get _isDesktop {
    if (kIsWeb) {
      return false;
    }
    final platform = defaultTargetPlatform;
    return platform == TargetPlatform.macOS ||
        platform == TargetPlatform.windows ||
        platform == TargetPlatform.linux;
  }
}
