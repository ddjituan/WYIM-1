import 'dart:math' as math;
import 'package:common/common.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AuthLogo extends StatelessWidget {
  const AuthLogo({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.hardEdge,
            child: CommonImage.asset(
              'assets/app_logo.png',
              width: 120,
              height: 120,
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class AuthSectionTitle extends StatelessWidget {
  const AuthSectionTitle({Key? key, required this.text}) : super(key: key);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          text,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF337EFF),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 3,
          width: 56,
          decoration: BoxDecoration(
            color: const Color(0xFF337EFF),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}

class AuthHeader extends StatelessWidget {
  const AuthHeader({
    Key? key,
    this.leading,
    required this.actionText,
    required this.onActionTap,
    this.actions,
  }) : super(key: key);

  final Widget? leading;
  final String actionText;
  final VoidCallback onActionTap;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          leading ?? const SizedBox(),
          GestureDetector(
            onTap: onActionTap,
            child: Container(
              color: Colors.transparent,
              child: Text(
                actionText,
                style: const TextStyle(
                  color: Color(0xFF337EFF),
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const Spacer(),
          if (actions != null) ...actions!,
        ],
      ),
    );
  }
}

class AuthPageContainer extends StatelessWidget {
  const AuthPageContainer({Key? key, required this.child}) : super(key: key);

  final Widget child;

  static bool get isDesktop {
    if (kIsWeb) {
      return false;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return true;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!isDesktop) {
      return child;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double horizontalPadding = math.max(
          32,
          math.min(constraints.maxWidth * 0.18, 160),
        );
        final double verticalPadding = math.max(
          32,
          math.min(constraints.maxHeight * 0.12, 120),
        );

        final double availableWidth =
            constraints.maxWidth - horizontalPadding * 2;
        final double cardWidth = availableWidth <= 0
            ? math.min(constraints.maxWidth, 460)
            : math.min(availableWidth, 460);

        final double availableHeight =
            constraints.maxHeight - verticalPadding * 2;
        final double cardHeight = availableHeight <= 0
            ? constraints.maxHeight
            : math.min(availableHeight, 900);

        return Container(
          color: Colors.white,
          alignment: Alignment.center,
          child: Center(
            child: SizedBox(
              width: cardWidth,
              child: Material(
                color: Colors.white,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class AuthDesktopPageHeader extends StatelessWidget {
  const AuthDesktopPageHeader(
      {Key? key, required this.title, required this.onBack})
      : super(key: key);

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            splashRadius: 20,
            icon: const Icon(
              Icons.arrow_back_ios_new,
              size: 20,
              color: Color(0xFF337EFF),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
