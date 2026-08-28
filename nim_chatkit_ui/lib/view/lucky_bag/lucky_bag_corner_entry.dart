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
              fontSize: 10,
              height: 1.1,
              color: Color(0xFFFF6B9D),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Image.asset(
            'images/luckybag/ic_lucky_bag.png',
            package: kPackage,
            width: 32,
            height: 32,
          ),
        ],
      ),
    );
  }
}
