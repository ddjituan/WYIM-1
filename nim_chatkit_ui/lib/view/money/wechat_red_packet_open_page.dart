import 'dart:async';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';
import 'package:nim_chatkit_ui/view/money/wechat_red_packet_detail_page.dart';
import 'package:nim_chatkit_ui/view/money/wechat_red_packet_ui.dart';

/// 微信风格开红包全屏页
class WeChatRedPacketOpenPage extends StatefulWidget {
  const WeChatRedPacketOpenPage({
    super.key,
    required this.money,
    required this.senderDisplayName,
    this.onOpen,
  });

  final ChatMoneyMessage money;
  final String senderDisplayName;
  final Future<String?> Function()? onOpen;

  static Future<void> show(
    BuildContext context, {
    required ChatMoneyMessage money,
    required String senderDisplayName,
    Future<String?> Function()? onOpen,
  }) {
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        pageBuilder: (_, __, ___) => WeChatRedPacketOpenPage(
          money: money,
          senderDisplayName: senderDisplayName,
          onOpen: onOpen,
        ),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  State<WeChatRedPacketOpenPage> createState() =>
      _WeChatRedPacketOpenPageState();
}

class _WeChatRedPacketOpenPageState extends State<WeChatRedPacketOpenPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  Timer? _frameTimer;
  int _frameIndex = 0;
  bool _opening = false;
  bool _opened = false;
  String? _claimedAmount;

  static const Color _goldText = Color(0xFFDDB978);
  static const double _avatarSize = 44;
  static const Duration _openAnimDuration = Duration(seconds: 2);

  static const List<String> _openingFrames = <String>[
    'images/redpacket/bus_redpackets_open_btn_2.png',
    'images/redpacket/bus_redpackets_open_btn_3.png',
    'images/redpacket/bus_redpackets_open_btn_4.png',
    'images/redpacket/bus_redpackets_open_btn_5.png',
    'images/redpacket/bus_redpackets_open_btn_4.png',
    'images/redpacket/bus_redpackets_open_btn_3.png',
  ];

  String get _greeting {
    final title = widget.money.title.trim();
    return title.isNotEmpty ? title : S.of().moneyGreetingDefault;
  }

  String get _openButtonPath {
    if (_opening) {
      return _openingFrames[_frameIndex % _openingFrames.length];
    }
    return 'images/redpacket/bus_redpackets_open_btn_1.png';
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0.92,
      upperBound: 1.0,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _frameTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _startFrames() {
    _frameTimer?.cancel();
    _frameIndex = 0;
    _frameTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || !_opening) {
        return;
      }
      setState(() {
        _frameIndex = (_frameIndex + 1) % _openingFrames.length;
      });
    });
  }

  Future<void> _handleOpen() async {
    if (_opening || _opened) {
      return;
    }
    _pulseController.stop();
    setState(() => _opening = true);
    _startFrames();

    await Future<void>.delayed(_openAnimDuration);
    if (!mounted) {
      return;
    }

    final claimedAmount = await widget.onOpen?.call();
    if (!mounted) {
      return;
    }

    _frameTimer?.cancel();
    if (claimedAmount != null) {
      setState(() {
        _opening = false;
        _opened = true;
        _claimedAmount =
            claimedAmount.trim().isEmpty ? null : claimedAmount.trim();
      });
      return;
    }

    setState(() => _opening = false);
    _pulseController.repeat(reverse: true);
  }

  void _openDetail() {
    NavigationHelper.pushReplacement<void, void>(
      context,
      (_) => WeChatRedPacketDetailPage(
        money: widget.money,
        senderDisplayName: widget.senderDisplayName,
        claimedAmount: _claimedAmount,
      ),
    );
  }

  Widget _buildOpenedAmountText() {
    final amount = _claimedAmount?.trim();
    if (amount == null || amount.isEmpty) {
      return Text(
        S.of().moneyClaimedLabel,
        style: const TextStyle(
          color: _goldText,
          fontSize: 15,
        ),
      );
    }

    final displayAmount = amount.startsWith('¥') ? amount : '¥$amount';

    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: const TextStyle(color: _goldText),
        children: [
          TextSpan(
            text: displayAmount,
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w500,
              height: 1.0,
            ),
          ),
          TextSpan(
            text: S.of().moneyCurrencyYuan,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSenderHeader(Color textColor, Color greetingColor) {
    return Column(
      children: [
        FutureBuilder<UserAvatarInfo>(
          future: loadMoneyUserAvatarInfo(widget.money.senderId),
          builder: (context, snapshot) {
            final userInfo = snapshot.data;
            final avatarName = userInfo?.avatarName?.isNotEmpty == true
                ? userInfo!.avatarName!
                : widget.senderDisplayName;
            return Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: CustomAvatar(
                width: _avatarSize,
                height: _avatarSize,
                radius: _avatarSize / 2,
                avatar: userInfo?.avatar,
                name: avatarName,
                bgCode: CustomAvatarColor.avatarColor(
                  content: widget.money.senderId,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Text(
          S.of().moneyRedPacketOf(widget.senderDisplayName),
          style: TextStyle(
            color: textColor,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            _greeting,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: greetingColor,
              fontSize: 22,
              fontWeight: FontWeight.w500,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOpenButton() {
    final button = Image.asset(
      _openButtonPath,
      package: kPackage,
      width: 96,
      height: 96,
      fit: BoxFit.contain,
    );

    return GestureDetector(
      onTap: _opening ? null : _handleOpen,
      child: _opening
          ? button
          : ScaleTransition(scale: _pulseController, child: button),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cardWidth = (width - 48).clamp(280.0, 360.0);
    final topHeight = cardWidth * (1163 / 817);

    final topTextColor = _opened
        ? WeChatMoneyTheme.redPacketOpenedTopText
        : WeChatMoneyTheme.redPacketGold;
    final greetingColor = _opened
        ? WeChatMoneyTheme.redPacketOpenedGreetingText
        : WeChatMoneyTheme.redPacketGold.withValues(alpha: 0.92);

    return Material(
      type: MaterialType.transparency,
      child: Scaffold(
        backgroundColor: const Color(0x99000000),
        body: Stack(
          children: [
            Center(
              child: SizedBox(
                width: cardWidth,
                height: topHeight + (_opened ? 120 : 80),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        _opened
                            ? 'images/redpacket/bg_redpacket_opened.webp'
                            : 'images/redpacket/bus_redpackets_open_bg.webp',
                        package: kPackage,
                        width: cardWidth,
                        height: topHeight,
                        fit: BoxFit.fill,
                        errorBuilder: (_, __, ___) => Container(
                          width: cardWidth,
                          height: topHeight,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                Color(0xFFFA6A4A),
                                Color(0xFFE94435),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: topHeight * 0.08,
                      left: 0,
                      right: 0,
                      child: _buildSenderHeader(topTextColor, greetingColor),
                    ),
                    if (!_opened)
                      Positioned(
                        top: topHeight * 0.52,
                        left: 0,
                        right: 0,
                        child: Center(child: _buildOpenButton()),
                      ),
                    if (_opened)
                      Positioned(
                        top: topHeight * 0.46,
                        left: 0,
                        right: 0,
                        child: Column(
                          children: [
                            _buildOpenedAmountText(),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: _openDetail,
                              child: Text(
                                S.of().moneyOpenDetail,
                                style: const TextStyle(
                                  color: _goldText,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 8,
              right: 12,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white70, size: 28),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
