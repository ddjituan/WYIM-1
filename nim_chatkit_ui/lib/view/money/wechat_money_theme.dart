import 'package:flutter/material.dart';

/// 红包/转账视觉规范
abstract final class WeChatMoneyTheme {
  static const Color pageBg = Color(0xFFEDEDED);
  static const Color cardBg = Colors.white;
  static const Color textPrimary = Color(0xFF191919);
  static const Color textSecondary = Color(0xFF888888);
  static const Color textHint = Color(0xFFB2B2B2);
  static const Color divider = Color(0xFFE5E5E5);

  static const Color redPacketPrimary = Color(0xFFFA9D3B);
  static const Color redPacketDeep = Color(0xFFEB4B3B);
  static const Color redPacketButton = Color(0xFFF3544C);
  static const Color redPacketGold = Color(0xFFF8E2B3);

  /// 已拆开红包上半部分（米色底）文字色
  static const Color redPacketOpenedTopText = Color(0xFFC89B5C);
  static const Color redPacketOpenedGreetingText = Color(0xFF8B5E28);

  static const Color transferPrimary = Color(0xFFFA9D3B);
  static const Color transferGreen = Color(0xFF07C160);
  static const Color transferGreenDark = Color(0xFF06AE56);

  static const double bubbleWidth = 240;
  static const double rowHeight = 56;

  /// 转账气泡背景图宽高比（238×81）
  static const double transferBubbleAspectRatio = 238 / 81;
  static double get transferBubbleMinHeight =>
      bubbleWidth / transferBubbleAspectRatio;

  /// 已领取/已领完红包的淡化透明度
  static const double dimRedPacketOpacity = 0.72;
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(8));
}
