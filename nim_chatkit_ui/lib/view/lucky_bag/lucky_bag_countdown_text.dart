import 'dart:async';

import 'package:common/lucky_bag_models.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';

/// 福袋开奖倒计时，每秒刷新。
class LuckyBagCountdownText extends StatefulWidget {
  const LuckyBagCountdownText({
    super.key,
    required this.drawTs,
    this.style,
    this.textAlign,
    this.onExpired,
    this.detailStyle = false,
    this.sheetTimerStyle = false,
  });

  final int drawTs;
  final TextStyle? style;
  final TextAlign? textAlign;
  final VoidCallback? onExpired;
  final bool detailStyle;
  final bool sheetTimerStyle;

  @override
  State<LuckyBagCountdownText> createState() => _LuckyBagCountdownTextState();
}

class _LuckyBagCountdownTextState extends State<LuckyBagCountdownText> {
  Timer? _timer;
  Duration _remain = Duration.zero;
  bool _expiredNotified = false;

  @override
  void initState() {
    super.initState();
    _refreshRemain();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _refreshRemain());
  }

  @override
  void didUpdateWidget(covariant LuckyBagCountdownText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.drawTs != widget.drawTs) {
      _expiredNotified = false;
      _refreshRemain();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _refreshRemain() {
    final endMs = LuckyBagInfo.normalizeEpochMs(widget.drawTs);
    final now = DateTime.now().millisecondsSinceEpoch;
    final next = endMs > now
        ? Duration(milliseconds: endMs - now)
        : Duration.zero;
    if (!mounted) {
      return;
    }
    if (next != _remain) {
      setState(() => _remain = next);
    }
    if (next == Duration.zero &&
        widget.drawTs > 0 &&
        !_expiredNotified) {
      _expiredNotified = true;
      widget.onExpired?.call();
    }
  }

  static String formatRemain(
    Duration remain,
    ChatKitClientLocalizations l10n, {
    bool detailStyle = false,
    bool sheetTimerStyle = false,
  }) {
    final total = remain.inSeconds;
    if (total <= 0) {
      return l10n.luckyBagDrawing;
    }
    final m = total ~/ 60;
    final s = total % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    if (sheetTimerStyle) {
      return '$mm:$ss';
    }
    if (detailStyle) {
      return l10n.luckyBagDetailCountdown(mm, ss);
    }
    return l10n.luckyBagCountdown(mm, ss);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sheetTimerStyle) {
      final l10n = S.of(context) as ChatKitClientLocalizations;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatRemain(
              _remain,
              l10n,
              sheetTimerStyle: true,
            ),
            style: widget.style ??
                const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFFF6B9D),
                  height: 1.1,
                ),
            textAlign: widget.textAlign,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.luckyBagCountdownLabel,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFFFF6B9D),
            ),
          ),
        ],
      );
    }
    return Text(
      formatRemain(
        _remain,
        S.of(context) as ChatKitClientLocalizations,
        detailStyle: widget.detailStyle,
      ),
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
