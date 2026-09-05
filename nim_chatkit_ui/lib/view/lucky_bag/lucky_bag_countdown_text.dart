import 'dart:async';

import 'package:common/lucky_bag_models.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';

/// 福袋状态/倒计时展示。
class LuckyBagCountdownText extends StatefulWidget {
  const LuckyBagCountdownText({
    super.key,
    required this.info,
    this.style,
    this.textAlign,
    this.detailStyle = false,
    this.sheetTimerStyle = false,
    this.overlayStyle = false,
  });

  final LuckyBagInfo info;
  final TextStyle? style;
  final TextAlign? textAlign;
  final bool detailStyle;
  final bool sheetTimerStyle;

  /// 悬浮在福袋图标正中，仅显示 mm:ss
  final bool overlayStyle;

  @override
  State<LuckyBagCountdownText> createState() => _LuckyBagCountdownTextState();
}

class _LuckyBagCountdownTextState extends State<LuckyBagCountdownText> {
  Timer? _timer;
  Duration _remain = Duration.zero;

  @override
  void initState() {
    super.initState();
    _refreshRemain();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _refreshRemain());
  }

  @override
  void didUpdateWidget(covariant LuckyBagCountdownText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.info.tradeNo != widget.info.tradeNo ||
        oldWidget.info.startTs != widget.info.startTs ||
        oldWidget.info.endTs != widget.info.endTs ||
        oldWidget.info.state != widget.info.state) {
      _refreshRemain();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _refreshRemain() {
    final next = widget.info.countdownRemain;
    if (!mounted) {
      return;
    }
    if (next != _remain) {
      setState(() => _remain = next);
    }
  }

  static String formatCountdown(Duration remain) {
    final total = remain.inSeconds;
    if (total <= 0) {
      return '00:00';
    }
    final m = total ~/ 60;
    final s = total % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  static String statusText(
    LuckyBagInfo info,
    ChatKitClientLocalizations l10n,
  ) {
    switch (info.displayPhase) {
      case LuckyBagDisplayPhase.inProgress:
        return l10n.luckyBagInProgress;
      case LuckyBagDisplayPhase.drawing:
        return l10n.luckyBagDrawing;
      case LuckyBagDisplayPhase.drawn:
        return l10n.luckyBagDrawn;
    }
  }

  static String formatRemain(
    LuckyBagInfo info,
    Duration remain,
    ChatKitClientLocalizations l10n, {
    bool detailStyle = false,
    bool sheetTimerStyle = false,
    bool overlayStyle = false,
  }) {
    if (overlayStyle) {
      return formatCountdown(remain);
    }
    if (!detailStyle && !sheetTimerStyle) {
      return statusText(info, l10n);
    }
    if (!info.shouldShowCountdown) {
      return statusText(info, l10n);
    }
    final mmss = formatCountdown(remain);
    if (sheetTimerStyle) {
      return mmss;
    }
    if (detailStyle) {
      final parts = mmss.split(':');
      return l10n.luckyBagDetailCountdown(parts[0], parts[1]);
    }
    return l10n.luckyBagCountdown(
      mmss.split(':')[0],
      mmss.split(':')[1],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context) as ChatKitClientLocalizations;
    final text = formatRemain(
      widget.info,
      _remain,
      l10n,
      detailStyle: widget.detailStyle,
      sheetTimerStyle: widget.sheetTimerStyle,
      overlayStyle: widget.overlayStyle,
    );

    if (widget.overlayStyle) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          text,
          style: widget.style ??
              const TextStyle(
                fontSize: 9,
                height: 1.1,
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
          textAlign: TextAlign.center,
          maxLines: 1,
        ),
      );
    }

    if (widget.sheetTimerStyle) {
      final showCountdown = widget.info.shouldShowCountdown;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: widget.style ??
                TextStyle(
                  fontSize: showCountdown ? 28 : 16,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFFF6B9D),
                  height: 1.1,
                ),
            textAlign: widget.textAlign,
          ),
          if (showCountdown) ...[
            const SizedBox(height: 4),
            Text(
              l10n.luckyBagCountdownLabel,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFFFF6B9D),
              ),
            ),
          ],
        ],
      );
    }

    return Text(
      text,
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
