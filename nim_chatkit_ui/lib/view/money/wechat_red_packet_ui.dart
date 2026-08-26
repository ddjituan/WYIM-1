import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';

/// 红包页顶部红色弧形背景
class RedPacketArcHeader extends StatelessWidget {
  const RedPacketArcHeader({
    super.key,
    required this.height,
    this.child,
    this.color = WeChatMoneyTheme.redPacketDeep,
  });

  final double height;
  final Widget? child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _RedPacketArcClipper(),
      child: Container(
        width: double.infinity,
        height: height,
        color: color,
        child: child,
      ),
    );
  }
}

class _RedPacketArcClipper extends CustomClipper<Path> {
  static const double _arcDepth = 36;

  @override
  Path getClip(Size size) {
    final path = Path();
    final sideY = size.height - _arcDepth;
    path.moveTo(0, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width, sideY);
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height,
      0,
      sideY,
    );
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// 开红包圆形按钮
class RedPacketOpenButton extends StatelessWidget {
  const RedPacketOpenButton({
    super.key,
    required this.onTap,
    this.spinning = false,
    this.rotation = 0,
    this.scale = 1,
  });

  final VoidCallback? onTap;
  final bool spinning;
  final double rotation;
  final double scale;

  static const Color _gold = Color(0xFFEECF8B);
  static const Color _goldDark = Color(0xFFC9A45A);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: spinning ? null : onTap,
      child: Transform.scale(
        scale: scale,
        child: Transform.rotate(
          angle: rotation,
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: <Color>[Color(0xFFF5DFA8), _gold],
              ),
              border: Border.all(color: _goldDark, width: 4),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: const Text(
              '開',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w600,
                color: Color(0xFF6B3A10),
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<UserAvatarInfo> loadMoneyUserAvatarInfo(String accountId) async {
  if (accountId.isEmpty) {
    return UserAvatarInfo('', avatarName: '');
  }
  final cached = accountId.getCacheAvatar(accountId);
  if (cached.avatar?.isNotEmpty == true) {
    return cached;
  }
  final name = await accountId.getUserName();
  final avatar = await accountId.getAvatar();
  final avatarName = await accountId.getUserName(needAlias: false);
  return UserAvatarInfo(
    name,
    avatar: avatar,
    avatarName: avatarName,
  );
}
