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
  });

  final int drawTs;
  final TextStyle? style;
  final TextAlign? textAlign;
  final VoidCallback? onExpired;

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

  static String formatRemain(Duration remain, ChatKitClientLocalizations l10n) {
    final total = remain.inSeconds;
    if (total <= 0) {
      return l10n.luckyBagDrawing;
    }
    final m = total ~/ 60;
    final s = total % 60;
    return l10n.luckyBagCountdown(
      m.toString().padLeft(2, '0'),
      s.toString().padLeft(2, '0'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      formatRemain(_remain, S.of(context) as ChatKitClientLocalizations),
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
