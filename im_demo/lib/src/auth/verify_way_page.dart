import 'package:flutter/material.dart';
import 'package:nim_core_v2/nim_core.dart';

import 'package:laicai_chat/l10n/S.dart';

import 'auth_widgets.dart';
import 'verify_page.dart';

typedef SendDeviceCode = Future<NIMResult<void>> Function();
typedef VerifyDeviceCode = Future<NIMResult<void>> Function(String code);
typedef VerifySafePassword = Future<NIMResult<void>> Function(
    String safePassword);

class VerifyWayPage extends StatelessWidget {
  final String account;
  final SendDeviceCode onSendDeviceCode;
  final VerifyDeviceCode onVerifyDeviceCode;
  final VerifySafePassword onVerifySafePassword;

  const VerifyWayPage({
    Key? key,
    required this.account,
    required this.onSendDeviceCode,
    required this.onVerifyDeviceCode,
    required this.onVerifySafePassword,
  }) : super(key: key);

  Future<void> _openDeviceVerify(BuildContext context) async {
    final success = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DeviceVerifyPage(
          account: account,
          onSendCode: onSendDeviceCode,
          onVerifyCode: onVerifyDeviceCode,
        ),
      ),
    );
    if (success == true) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _openSafePasswordVerify(BuildContext context) async {
    final success = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SafePasswordVerifyPage(
          onVerifySafePassword: onVerifySafePassword,
        ),
      ),
    );
    if (success == true) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final bool isDesktop = AuthPageContainer.isDesktop;

    final Widget content = SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isDesktop)
              AuthDesktopPageHeader(
                title: s.verifyWayTitle,
                onBack: () => Navigator.of(context).maybePop(),
              )
            else
              const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.info,
                    color: Theme.of(context).primaryColor,
                    size: 80,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    s.verifyWayLoginPrompt,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.verifyWaySecurityNote,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _WayItem(
              icon: Icons.phone_iphone,
              title: s.verifyDeviceTitle,
              subtitle: s.verifyWayDeviceSubtitle,
              onTap: () => _openDeviceVerify(context),
            ),
            const SizedBox(height: 16),
            _WayItem(
              icon: Icons.lock_outline,
              title: s.safePasswordVerifyTitle,
              subtitle: s.verifyWaySafePasswordSubtitle,
              onTap: () => _openSafePasswordVerify(context),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: isDesktop
          ? null
          : AppBar(
              title: Text(s.verifyWayTitle),
              elevation: 0,
            ),
      backgroundColor: isDesktop ? const Color(0xFFEFF1F4) : Colors.white,
      body: AuthPageContainer(child: content),
    );
  }
}

class _WayItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _WayItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xfff5f5f5),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF4F5460),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
