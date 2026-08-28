import 'dart:async';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';

/// 群聊顶部进行中福袋条：奖品 / 倒计时 / 参与人数 / 参与按钮
class LuckyBagBanner extends StatefulWidget {
  const LuckyBagBanner({
    super.key,
    required this.info,
    required this.joined,
    required this.joining,
    required this.onJoin,
    this.onDismiss,
  });

  final LuckyBagInfo info;
  final bool joined;
  final bool joining;
  final VoidCallback onJoin;
  final VoidCallback? onDismiss;

  @override
  State<LuckyBagBanner> createState() => _LuckyBagBannerState();
}

class _LuckyBagBannerState extends State<LuckyBagBanner> {
  Timer? _timer;
  Duration _remain = Duration.zero;

  @override
  void initState() {
    super.initState();
    _refreshRemain();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      _refreshRemain();
    });
  }

  @override
  void didUpdateWidget(covariant LuckyBagBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.info.drawTs != widget.info.drawTs ||
        oldWidget.info.id != widget.info.id) {
      _refreshRemain();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _refreshRemain() {
    final endMs = LuckyBagInfo.normalizeEpochMs(widget.info.drawTs);
    final now = DateTime.now().millisecondsSinceEpoch;
    final next = endMs > now
        ? Duration(milliseconds: endMs - now)
        : Duration.zero;
    if (next != _remain) {
      setState(() => _remain = next);
    }
    if (next == Duration.zero && widget.info.drawTs > 0) {
      widget.onDismiss?.call();
    }
  }

  String _formatRemain(Duration d) {
    final total = d.inSeconds;
    if (total <= 0) {
      return S.of().luckyBagDrawing;
    }
    final m = total ~/ 60;
    final s = total % 60;
    return S.of().luckyBagCountdown(
          m.toString().padLeft(2, '0'),
          s.toString().padLeft(2, '0'),
        );
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final canJoin = !widget.joined && !widget.joining && info.isOpen;

    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF0F5), Color(0xFFFFFFFF)],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFFD0E0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Image.asset(
              'images/luckybag/ic_lucky_bag.png',
              package: kPackage,
              width: 44,
              height: 44,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.prizeName.isEmpty
                        ? S.of().luckyBagAction
                        : info.prizeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${S.of().luckyBagJoinedCount(info.joinNum)} · ${_formatRemain(_remain)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF888888),
                    ),
                  ),
                  Text(
                    S.of().luckyBagWinnerCountLabel(info.winnerCount),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF888888),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 34,
              child: ElevatedButton(
                onPressed: canJoin ? widget.onJoin : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B9D),
                  disabledBackgroundColor: const Color(0xFFFFB6CD),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                ),
                child: widget.joining
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        widget.joined
                            ? S.of().luckyBagJoined
                            : S.of().luckyBagJoinAction,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
