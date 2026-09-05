import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';

/// 福袋右上角入口出现前的滑入/停留/滑出引导动画（使用旧版福袋图）。
class LuckyBagCornerIntro extends StatefulWidget {
  const LuckyBagCornerIntro({
    super.key,
    required this.onComplete,
  });

  final VoidCallback onComplete;

  static const double imageSize = 32;
  static const double cardPadding = 8;
  static const Duration slideDuration = Duration(milliseconds: 320);
  static const Duration holdDuration = Duration(seconds: 2);

  static double get cardWidth => imageSize + cardPadding * 2;

  @override
  State<LuckyBagCornerIntro> createState() => _LuckyBagCornerIntroState();
}

class _LuckyBagCornerIntroState extends State<LuckyBagCornerIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _slideOffset;

  @override
  void initState() {
    super.initState();
    final totalDuration = LuckyBagCornerIntro.slideDuration * 2 +
        LuckyBagCornerIntro.holdDuration;
    _controller = AnimationController(
      vsync: this,
      duration: totalDuration,
    );
    final slideInEnd = LuckyBagCornerIntro.slideDuration.inMilliseconds /
        totalDuration.inMilliseconds;
    final slideOutStart = (LuckyBagCornerIntro.slideDuration.inMilliseconds +
            LuckyBagCornerIntro.holdDuration.inMilliseconds) /
        totalDuration.inMilliseconds;
    _slideOffset = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: LuckyBagCornerIntro.cardWidth,
          end: 0,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: slideInEnd * 100,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(0),
        weight: (slideOutStart - slideInEnd) * 100,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0,
          end: LuckyBagCornerIntro.cardWidth,
        ).chain(CurveTween(curve: Curves.easeInCubic)),
        weight: (1 - slideOutStart) * 100,
      ),
    ]).animate(_controller);
    _controller.forward().then((_) {
      if (mounted) {
        widget.onComplete();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _slideOffset,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_slideOffset.value, 0),
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(LuckyBagCornerIntro.cardPadding),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26000000),
              blurRadius: 10,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Image.asset(
          'images/luckybag/ic_lucky_bag.png',
          package: kPackage,
          width: LuckyBagCornerIntro.imageSize,
          height: LuckyBagCornerIntro.imageSize,
        ),
      ),
    );
  }
}
