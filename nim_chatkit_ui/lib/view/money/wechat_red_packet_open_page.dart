import 'dart:async';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';
import 'package:nim_chatkit_ui/view/money/wechat_red_packet_detail_page.dart';
import 'package:nim_chatkit_ui/view/money/wechat_red_packet_ui.dart';

enum RedPacketCoverMode {
  open,
  claimedPreview,
  expiredOnDate,
  expiredOver24Hours,
  fullyClaimed,
  exclusiveRestricted,
}

/// 微信风格开红包 / 红包封面全屏页
class WeChatRedPacketOpenPage extends StatefulWidget {
  const WeChatRedPacketOpenPage({
    super.key,
    required this.money,
    required this.senderDisplayName,
    this.mode = RedPacketCoverMode.open,
    this.claimedAmount,
    this.exclusiveTargetName,
    this.onOpen,
  });

  final ChatMoneyMessage money;
  final String senderDisplayName;
  final RedPacketCoverMode mode;
  final String? claimedAmount;
  final String? exclusiveTargetName;
  final Future<String?> Function()? onOpen;

  static Future<void> show(
    BuildContext context, {
    required ChatMoneyMessage money,
    required String senderDisplayName,
    RedPacketCoverMode mode = RedPacketCoverMode.open,
    String? claimedAmount,
    String? exclusiveTargetName,
    Future<String?> Function()? onOpen,
  }) {
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        pageBuilder: (_, __, ___) => WeChatRedPacketOpenPage(
          money: money,
          senderDisplayName: senderDisplayName,
          mode: mode,
          claimedAmount: claimedAmount,
          exclusiveTargetName: exclusiveTargetName,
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

  bool _isRedPacketExpired() {
    final accountId = IMKitClient.account() ?? '';
    return widget.money.isRedPacketExpiredForDisplay(accountId);
  }

  bool _isGroupRedPacket() {
    return widget.money.effectiveRedPacketState?.teamId?.isNotEmpty ?? false;
  }

  RedPacketCoverMode _resolveExpiredCoverMode() {
    if (_isGroupRedPacket() && !widget.money.isSingleRecipientRedPacket) {
      return RedPacketCoverMode.expiredOver24Hours;
    }
    return RedPacketCoverMode.expiredOnDate;
  }

  RedPacketCoverMode? _overrideMode;

  RedPacketCoverMode get _mode {
    if (_opened) {
      return RedPacketCoverMode.claimedPreview;
    }
    return _overrideMode ?? widget.mode;
  }

  String get _greeting {
    final title = widget.money.title.trim();
    return title.isNotEmpty ? title : S.of().moneyGreetingDefault;
  }

  bool get _isViewerSender {
    final accountId = IMKitClient.account() ?? '';
    return accountId.isNotEmpty && accountId == widget.money.senderId;
  }

  bool get _isExpiredCoverMode {
    return _mode == RedPacketCoverMode.expiredOnDate ||
        _mode == RedPacketCoverMode.expiredOver24Hours;
  }

  bool get _showExpiredDetailEntry {
    return _isExpiredCoverMode &&
        (widget.claimedAmount != null || _isViewerSender);
  }

  bool get _showDetailEntry {
    if (_mode == RedPacketCoverMode.claimedPreview) {
      return true;
    }
    if (_showExpiredDetailEntry) {
      return true;
    }
    return _opened || (_isViewerSender && _mode == RedPacketCoverMode.open);
  }

  String? get _resolvedClaimedAmount {
    final amount = (_claimedAmount ?? widget.claimedAmount)?.trim();
    if (amount == null || amount.isEmpty) {
      return null;
    }
    return amount;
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
    _claimedAmount = widget.claimedAmount;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0.92,
      upperBound: 1.0,
    );
    if (_mode == RedPacketCoverMode.open && !_opening && !_opened) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _frameTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _startOpenButtonFrames() {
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

  void _stopOpenButtonFrames() {
    _frameTimer?.cancel();
  }

  Future<void> _handleOpen() async {
    if (_opening || _opened || _mode != RedPacketCoverMode.open) {
      return;
    }
    if (_isRedPacketExpired()) {
      ChatToast.toast(S.of().moneyRedPacketExpiredOver24Hours);
      setState(() => _overrideMode = _resolveExpiredCoverMode());
      return;
    }
    _pulseController.stop();
    setState(() => _opening = true);
    _startOpenButtonFrames();

    await Future<void>.delayed(_openAnimDuration);
    if (!mounted) {
      return;
    }

    try {
      final claimedAmount = await widget.onOpen?.call();
      if (!mounted) {
        return;
      }

      _stopOpenButtonFrames();
      if (claimedAmount != null) {
        final resolvedAmount =
            claimedAmount.trim().isEmpty ? null : claimedAmount.trim();
        _openDetail(claimedAmount: resolvedAmount);
        return;
      }

      if (_isRedPacketExpired()) {
        setState(() {
          _opening = false;
          _overrideMode = _resolveExpiredCoverMode();
        });
        return;
      }

      setState(() => _opening = false);
      _pulseController.repeat(reverse: true);
    } catch (error, stackTrace) {
      _stopOpenButtonFrames();
      if (mounted) {
        setState(() => _opening = false);
        _pulseController.repeat(reverse: true);
      }
    }
  }

  Widget _buildDetailEntry({bool preview = false}) {
    return GestureDetector(
      onTap: _openDetail,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Text(
          preview ? S.of().moneyViewClaimDetail : S.of().moneyOpenDetail,
          style: const TextStyle(
            color: _goldText,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  void _openDetail({String? claimedAmount}) {
    NavigationHelper.pushReplacement<void, void>(
      context,
      (_) => WeChatRedPacketDetailPage(
        money: widget.money,
        senderDisplayName: widget.senderDisplayName,
        claimedAmount: claimedAmount ?? _resolvedClaimedAmount,
      ),
    );
  }

  Widget _buildAmountText({required String? amount, double fontSize = 48}) {
    if (amount == null || amount.isEmpty) {
      return Text(
        S.of().moneyClaimedLabel,
        style: TextStyle(
          color: _goldText,
          fontSize: fontSize * 0.32,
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
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w500,
              height: 1.0,
            ),
          ),
          TextSpan(
            text: S.of().moneyCurrencyYuan,
            style: TextStyle(
              fontSize: fontSize * 0.33,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCenterMessageText(String text, {double fontSize = 22}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: _goldText,
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
          height: 1.35,
        ),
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
            const avatarRadius = 4.0;
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(avatarRadius + 2),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: CustomAvatar(
                width: _avatarSize,
                height: _avatarSize,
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

  Widget _buildCenterContent() {
    switch (_mode) {
      case RedPacketCoverMode.open:
        if (_opening || !_opened) {
          return _buildOpenButton();
        }
        return _buildAmountText(amount: _resolvedClaimedAmount);
      case RedPacketCoverMode.claimedPreview:
        return _buildAmountText(amount: _resolvedClaimedAmount);
      case RedPacketCoverMode.expiredOnDate:
        return _buildCenterMessageText(S.of().moneyRedPacketExpiredOver24Hours);
      case RedPacketCoverMode.expiredOver24Hours:
        return _buildCenterMessageText(S.of().moneyRedPacketExpiredOver24Hours);
      case RedPacketCoverMode.fullyClaimed:
        return _buildCenterMessageText(S.of().moneyToastEmpty);
      case RedPacketCoverMode.exclusiveRestricted:
        final name = widget.exclusiveTargetName?.trim();
        final text = name == null || name.isEmpty
            ? S.of().moneyRedPacketExclusiveHint
            : S.of().moneyOnlyExclusive(name);
        return _buildCenterMessageText(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cardWidth = (width - 48).clamp(280.0, 360.0);
    final topHeight = cardWidth * (1163 / 817);
    final useOpenedBackground = _mode == RedPacketCoverMode.open && _opened;

    final topTextColor = useOpenedBackground
        ? WeChatMoneyTheme.redPacketOpenedTopText
        : WeChatMoneyTheme.redPacketGold;
    final greetingColor = useOpenedBackground
        ? WeChatMoneyTheme.redPacketOpenedGreetingText
        : WeChatMoneyTheme.redPacketGold.withValues(alpha: 0.92);

    final showBottomDetailInsideCover = _mode == RedPacketCoverMode.open &&
        !_opened &&
        !_opening &&
        _isViewerSender;
    final showBottomDetailBelowAmount =
        _mode == RedPacketCoverMode.claimedPreview ||
            (_mode == RedPacketCoverMode.open && _opened) ||
            _showExpiredDetailEntry;

    return Material(
      type: MaterialType.transparency,
      child: Scaffold(
        backgroundColor: const Color(0x99000000),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: cardWidth,
                height: topHeight + (_showDetailEntry ? 25 : 20),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        useOpenedBackground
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
                    Positioned(
                      top: topHeight * 0.52,
                      left: 0,
                      right: 0,
                      child: Center(child: _buildCenterContent()),
                    ),
                    if (showBottomDetailInsideCover)
                      Positioned(
                        top: topHeight * 0.8,
                        left: 0,
                        right: 0,
                        child: Center(child: _buildDetailEntry()),
                      ),
                    if (showBottomDetailBelowAmount)
                      Positioned(
                        top: _mode == RedPacketCoverMode.claimedPreview ||
                                _showExpiredDetailEntry
                            ? topHeight * 0.8
                            : topHeight * 0.72,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: _buildDetailEntry(
                            preview:
                                _mode == RedPacketCoverMode.claimedPreview ||
                                    _showExpiredDetailEntry,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 40,
                ),
                icon: const Icon(Icons.close, color: Colors.white70, size: 28),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
