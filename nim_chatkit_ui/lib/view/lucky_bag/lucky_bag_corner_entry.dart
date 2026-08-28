import 'package:common/lucky_bag_models.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_countdown_text.dart';

/// 聊天页会话列表右上角悬浮入口：倒计时 + 福袋图标。
class LuckyBagCornerEntry extends StatelessWidget {
  const LuckyBagCornerEntry({
    super.key,
    required this.info,
    required this.onTap,
    this.onExpired,
  });

  static const double countdownFontSize = 10;
  static const double countdownHeight = 11;
  static const double countdownGap = 2;
  static const double imageSize = 32;

  /// 倒计时区域高度，用于引导动画与图标纵向对齐。
  static const double countdownBlockHeight =
      countdownHeight + countdownGap;

  final LuckyBagInfo info;
  final VoidCallback onTap;
  final VoidCallback? onExpired;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LuckyBagCountdownText(
            drawTs: info.drawTs,
            onExpired: onExpired,
            style: const TextStyle(
              fontSize: countdownFontSize,
              height: 1.1,
              color: Color(0xFFFF6B9D),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: countdownGap),
          Image.asset(
            'images/luckybag/ic_lucky_bag_small.png',
            package: kPackage,
            width: imageSize,
            height: imageSize,
          ),
        ],
      ),
    );
  }
}
