import 'package:common/lucky_bag_models.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/view/lucky_bag/lucky_bag_countdown_text.dart';

/// 聊天页会话列表右上角悬浮入口：状态 + 福袋图标（倒计时悬浮在图标底部）。
class LuckyBagCornerEntry extends StatelessWidget {
  const LuckyBagCornerEntry({
    super.key,
    required this.info,
    required this.onTap,
  });

  static const double statusFontSize = 10;
  static const double statusHeight = 11;
  static const double statusGap = 2;
  static const double imageSize = 32;

  /// 状态区域高度，用于引导动画与图标纵向对齐。
  static const double countdownBlockHeight = statusHeight + statusGap;

  final LuckyBagInfo info;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LuckyBagCountdownText(
            info: info,
            style: const TextStyle(
              fontSize: statusFontSize,
              height: 1.1,
              color: Color(0xFFFF6B9D),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: statusGap),
          SizedBox(
            width: imageSize,
            height: imageSize,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Image.asset(
                  'images/luckybag/ic_lucky_bag_small.png',
                  package: kPackage,
                  width: imageSize,
                  height: imageSize,
                ),
                if (info.shouldShowCountdown)
                  Positioned(
                    bottom: 2,
                    child: LuckyBagCountdownText(
                      info: info,
                      overlayStyle: true,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
