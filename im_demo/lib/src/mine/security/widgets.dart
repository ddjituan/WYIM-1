import 'dart:async';

import 'package:common/common.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:laicai_chat/l10n/S.dart';

enum SecurityTabPosition {
  single,
  first,
  middle,
  last,
  singleInGroup,
}

class SecurityTab extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final SecurityTabPosition position;
  final Widget? leftWidget;
  final Widget? rightWidget;
  final Widget? bottomWidget;
  final bool forceShowArrow;
  final Color? fontColor;

  const SecurityTab({
    Key? key,
    required this.text,
    this.onTap,
    this.position = SecurityTabPosition.single,
    this.leftWidget,
    this.rightWidget,
    this.bottomWidget,
    this.forceShowArrow = false,
    this.fontColor,
  }) : super(key: key);

  EdgeInsets _marginFor(BuildContext context) {
    switch (position) {
      case SecurityTabPosition.single:
        return const EdgeInsets.only(top: 20, left: 16, right: 16);
      default:
        return const EdgeInsets.symmetric(horizontal: 16);
    }
  }

  BorderRadius _radiusFor() {
    const radius = Radius.circular(12);
    switch (position) {
      case SecurityTabPosition.first:
        return const BorderRadius.vertical(top: radius);
      case SecurityTabPosition.middle:
        return BorderRadius.zero;
      case SecurityTabPosition.last:
        return const BorderRadius.vertical(bottom: radius);
      case SecurityTabPosition.singleInGroup:
        return const BorderRadius.all(Radius.circular(12));
      case SecurityTabPosition.single:
        return const BorderRadius.all(Radius.circular(12));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tab = Container(
      margin: _marginFor(context),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: _radiusFor(),
      ),
      constraints: const BoxConstraints(minHeight: 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: bottomWidget != null ? null : 28,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (leftWidget != null) ...[
                  leftWidget!,
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    text,
                    style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: fontColor ?? const Color(0xFF212226),
                        ) ??
                        TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: fontColor ?? const Color(0xFF212226),
                        ),
                  ),
                ),
                if (rightWidget != null) ...[
                  const SizedBox(width: 8),
                  rightWidget!,
                  const SizedBox(width: 8),
                ],
                if ((rightWidget == null && bottomWidget == null) ||
                    forceShowArrow)
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: Color(0xFF9095A1),
                  ),
              ],
            ),
          ),
          if (bottomWidget != null) bottomWidget!,
        ],
      ),
    );

    if (onTap == null) {
      return tab;
    }

    return GestureDetector(onTap: onTap, child: tab);
  }
}

class SecurityTabsGroup extends StatelessWidget {
  final List<SecurityTab> children;
  final String? title;
  final String? footer;
  final bool showDivider;

  const SecurityTabsGroup({
    Key? key,
    required this.children,
    this.title,
    this.footer,
    this.showDivider = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(left: 20, bottom: 8),
              child: Text(
                title!,
                style: theme.textTheme.titleSmall,
              ),
            ),
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (showDivider && i < children.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Divider(height: 1, color: Color(0xFFE5E6EB)),
              ),
          ],
          if (footer != null)
            Padding(
              padding: const EdgeInsets.only(left: 20, top: 8),
              child: Text(
                footer!,
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class SecurityTabSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const SecurityTabSwitch({
    Key? key,
    required this.value,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CupertinoSwitch(value: value, onChanged: onChanged);
  }
}

enum SecurityVerifyWay {
  mobile,
  email,
}

enum SecuritySendCodeType {
  register,
  login,
  updatePwd,
  bindMobile,
  bindEmail,
  updateMobileNew,
  updateMobileOld,
  updateEmailNew,
  updateEmailOld,
  forgetPwd,
  login2fa,
  bindGoogleAuth,
  unbindGoogleAuth,
}

void showSecurityToast(BuildContext context, String message) {
  ChatToast.toast(message);
}

class SecurityTips extends StatelessWidget {
  final String text;

  const SecurityTips({Key? key, required this.text}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        color: Color(0xFF6B7280),
      ),
    );
  }
}

class SecurityTitle extends StatelessWidget {
  final String text;

  const SecurityTitle({Key? key, required this.text}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        color: Color(0xFF111827),
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class CommonInputBox extends StatelessWidget {
  final Widget child;

  const CommonInputBox({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }
}

class SecurityTextField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final String hintText;
  final bool obscureText;
  final FocusNode? focusNode;
  final TextInputType keyboardType;

  const SecurityTextField({
    Key? key,
    required this.controller,
    this.onChanged,
    required this.hintText,
    this.obscureText = false,
    this.focusNode,
    this.keyboardType = TextInputType.text,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CommonInputBox(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Center(
          child: TextField(
            focusNode: focusNode,
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscureText,
            decoration: InputDecoration(
              hintText: hintText,
              border: InputBorder.none,
            ),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}

class SecuritySubmitButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool enabled;
  final bool loading;

  const SecuritySubmitButton({
    Key? key,
    required this.text,
    this.onPressed,
    this.enabled = true,
    this.loading = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 16),
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: enabled && !loading ? onPressed : null,
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(text),
      ),
    );
  }
}

class SecuritySwitchButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;

  const SecuritySwitchButton(
      {Key? key, required this.text, required this.onPressed})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.swap_horiz, size: 18),
      label: Text(text),
    );
  }
}

class SecurityCodeInput extends StatefulWidget {
  final TextEditingController controller;
  final String account;
  final SecuritySendCodeType type;
  final bool enable;
  final VoidCallback onSendCode;
  final FocusNode? focusNode;
  final SecurityVerifyWay verifyWay;

  const SecurityCodeInput({
    Key? key,
    required this.controller,
    required this.type,
    required this.account,
    required this.enable,
    required this.onSendCode,
    required this.verifyWay,
    this.focusNode,
  }) : super(key: key);

  @override
  State<SecurityCodeInput> createState() => _SecurityCodeInputState();
}

class _SecurityCodeInputState extends State<SecurityCodeInput> {
  bool _canSend = true;
  int _seconds = 0;
  Timer? _timer;
  bool _sending = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    setState(() {
      _seconds = 60;
      _canSend = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_seconds <= 1) {
        timer.cancel();
        setState(() {
          _seconds = 0;
          _canSend = true;
        });
      } else {
        setState(() {
          _seconds -= 1;
        });
      }
    });
  }

  Future<void> _handleSendCode() async {
    if (!_canSend || !widget.enable) {
      return;
    }
    setState(() => _sending = true);
    try {
      // TODO(flipped): 调用发送验证码接口 type/account/verifyWay
      widget.onSendCode();
      _startCountdown();
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return CommonInputBox(
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                focusNode: widget.focusNode,
                controller: widget.controller,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  hintText: s.securityCodeHintSixDigits,
                  counterText: '',
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: _canSend ? _handleSendCode : null,
            child: _sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_seconds > 0 ? '${_seconds}s' : s.securityGetCode),
          ),
        ],
      ),
    );
  }
}

class SecurityGoogleCodeInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;

  const SecurityGoogleCodeInput(
      {Key? key, required this.controller, this.focusNode})
      : super(key: key);

  Future<void> _pasteFromClipboard(BuildContext context) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (RegExp(r'^\d{6}$').hasMatch(text)) {
      controller.text = text;
    } else {
      showSecurityToast(context, S.of(context).securityClipboardNotSixDigits);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return CommonInputBox(
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                focusNode: focusNode,
                controller: controller,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  hintText: s.securityCodeHint,
                  counterText: '',
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: () => _pasteFromClipboard(context),
            child: Text(s.commonPaste),
          ),
        ],
      ),
    );
  }
}
