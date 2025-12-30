import 'dart:async';

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:im_demo/l10n/S.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:netease_common_ui/base/default_language.dart';

import 'auth_input_formatters.dart';
import 'auth_widgets.dart';

/// 用于输入原设备验证码的页面。
class DeviceVerifyPage extends StatefulWidget {
  final String account;
  final Future<NIMResult<void>> Function() onSendCode;
  final Future<NIMResult<void>> Function(String code) onVerifyCode;

  const DeviceVerifyPage({
    Key? key,
    required this.account,
    required this.onSendCode,
    required this.onVerifyCode,
  }) : super(key: key);

  @override
  State<DeviceVerifyPage> createState() => _DeviceVerifyPageState();
}

class _DeviceVerifyPageState extends State<DeviceVerifyPage> {
  static const int _codeLength = 6;
  static const int _initialCountdown = 60;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  late final List<String> _prevTexts;

  Timer? _countdownTimer;
  int _countdown = 0;
  bool _sending = false;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      _codeLength,
      (_) => TextEditingController(),
    );
    _focusNodes = List.generate(_codeLength, (_) => FocusNode());
    _prevTexts = List.filled(_codeLength, '');
    if (_focusNodes.isNotEmpty) {
      _focusNodes.first.requestFocus();
    }
    _sendCode(initial: true);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    for (final ctrl in _controllers) {
      ctrl.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();
  bool get _completed => _code.length == _codeLength;

  Future<void> _sendCode({bool initial = false}) async {
    if (_sending) {
      return;
    }
    if (!initial && _countdown > 0) {
      return;
    }
    setState(() {
      _sending = true;
    });

    final result = await widget.onSendCode();

    if (!mounted) {
      return;
    }

    setState(() {
      _sending = false;
    });

    if (result.isSuccess || result.code == 20005) {
      if (!initial) {
        ChatToast.toast(S.of(context).verifyDeviceSendSuccessToast);
      }
      _startCountdown();
      return;
    }

    ChatToast.toast(_mapVerifyMessage(result));
  }

  void _startCountdown() {
    setState(() {
      _countdown = _initialCountdown;
    });

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown <= 1) {
        setState(() {
          _countdown = 0;
        });
        timer.cancel();
        return;
      }
      setState(() {
        _countdown--;
      });
    });
  }

  void _handleDigitChanged(int index, String value) {
    String digit = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digit.length > 1) {
      digit = digit.substring(digit.length - 1);
    }
    if (digit != _controllers[index].text) {
      _controllers[index].text = digit;
      _controllers[index].selection =
          TextSelection.collapsed(offset: digit.length);
    }

    if (digit.isNotEmpty && _prevTexts[index] != digit) {
      if (index < _codeLength - 1) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _focusNodes[index].unfocus();
      }
    } else if (digit.isEmpty && _prevTexts[index].isNotEmpty) {
      if (index > 0) {
        _focusNodes[index - 1].requestFocus();
        _controllers[index - 1].selection = TextSelection.collapsed(
            offset: _controllers[index - 1].text.length);
      }
    }

    _prevTexts[index] = digit;
    setState(() {});
  }

  void _handleBackspaceEmpty(int index) {
    if (_controllers[index].text.isNotEmpty) {
      return;
    }
    if (index > 0) {
      _focusNodes[index - 1].requestFocus();
      _controllers[index - 1].text = '';
      _prevTexts[index - 1] = '';
      _controllers[index - 1].selection =
          const TextSelection.collapsed(offset: 0);
      setState(() {});
    }
  }

  Future<void> _verify() async {
    if (!_completed) {
      ChatToast.toast(S.of(context).verifyDeviceCodeRequiredToast);
      return;
    }
    if (_verifying) {
      return;
    }
    setState(() {
      _verifying = true;
    });

    final result = await widget.onVerifyCode(_code);

    if (!mounted) {
      return;
    }

    setState(() {
      _verifying = false;
    });

    if (result.isSuccess) {
      Navigator.of(context).pop(true);
      return;
    }

    ChatToast.toast(_mapVerifyMessage(result));
  }

  String _maskAccount(String account) {
    if (account.length <= 2) {
      return account;
    }
    return '${account[0]}***${account[account.length - 1]}';
  }

  Widget _buildOtpFields() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(_codeLength, (index) {
        return _OtpDigitBox(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          onChanged: (value) => _handleDigitChanged(index, value),
          onBackspaceEmpty: () => _handleBackspaceEmpty(index),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final bool isDesktop = AuthPageContainer.isDesktop;

    final Widget content = SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isDesktop)
                AuthDesktopPageHeader(
                  title: s.verifyDeviceTitle,
                  onBack: () => Navigator.of(context).maybePop(),
                )
              else
                const SizedBox(height: 16),
              Text(
                s.verifyDeviceAccountTip(_maskAccount(widget.account)),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                s.verifyDeviceInstruction,
                style: const TextStyle(fontSize: 14, color: Color(0xFF4F5460)),
              ),
              const SizedBox(height: 32),
              _buildOtpFields(),
              const SizedBox(height: 12),
              Row(
                children: [
                  TextButton(
                    onPressed: (_countdown > 0 || _sending)
                        ? null
                        : () {
                            _sendCode();
                          },
                    child: _countdown > 0
                        ? Text(s.verifyDeviceResendWithCountdown(_countdown))
                        : Text(s.verifyDeviceResend),
                  ),
                  if (_sending)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _verifying ? null : _verify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF337EFF),
                    disabledBackgroundColor: const Color(0xFFD5D8DC),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _verifying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          s.authSubmitButton,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      appBar: isDesktop
          ? null
          : AppBar(
              title: Text(s.verifyDeviceTitle),
              elevation: 0,
            ),
      backgroundColor: isDesktop ? const Color(0xFFEFF1F4) : Colors.white,
      body: AuthPageContainer(child: content),
    );
  }
}

class _OtpDigitBox extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onBackspaceEmpty;

  const _OtpDigitBox({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onBackspaceEmpty,
  });

  @override
  State<_OtpDigitBox> createState() => _OtpDigitBoxState();
}

class _OtpDigitBoxState extends State<_OtpDigitBox> {
  void _handleKey(RawKeyEvent event) {
    if (!widget.focusNode.hasFocus) {
      return;
    }
    if (event is RawKeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        widget.controller.text.isEmpty) {
      widget.onBackspaceEmpty();
    }
  }

  @override
  void initState() {
    super.initState();
    RawKeyboard.instance.addListener(_handleKey);
    widget.focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_handleFocusChange);
    RawKeyboard.instance.removeListener(_handleKey);
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted || !widget.focusNode.hasFocus) {
      return;
    }
    final text = widget.controller.text;
    widget.controller.selection = TextSelection.collapsed(offset: text.length);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          filled: true,
          fillColor: const Color(0xFFF4F5F7),
          counterText: '',
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF337EFF), width: 1.5),
          ),
        ),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(1),
        ],
        onChanged: widget.onChanged,
        onTap: _handleFocusChange,
      ),
    );
  }
}

/// 安全密码验证页面。
class SafePasswordVerifyPage extends StatefulWidget {
  final Future<NIMResult<void>> Function(String safePassword)
      onVerifySafePassword;

  const SafePasswordVerifyPage({
    Key? key,
    required this.onVerifySafePassword,
  }) : super(key: key);

  @override
  State<SafePasswordVerifyPage> createState() => _SafePasswordVerifyPageState();
}

class _SafePasswordVerifyPageState extends State<SafePasswordVerifyPage> {
  static final RegExp _safePwdRegex = RegExp(r'^\d{8}$');

  final TextEditingController _controller = TextEditingController();
  bool _verifying = false;
  bool _showPassword = false;
  String? _safePasswordError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _calculateSafePasswordError({bool force = false}) {
    final s = S.of(context);
    final value = _controller.text.trim();
    if (value.isEmpty) {
      return force ? s.safePasswordErrorRequired : null;
    }
    if (!_safePwdRegex.hasMatch(value)) {
      return s.safePasswordErrorDigitsOnly;
    }
    if (!_isSafePasswordValid(value)) {
      return s.safePasswordErrorRule;
    }
    return null;
  }

  bool _isSafePasswordValid(String value) {
    if (!_safePwdRegex.hasMatch(value)) {
      return false;
    }
    if (_isRepeatedDigits(value) || _isSequentialDigits(value)) {
      return false;
    }
    return true;
  }

  bool _isRepeatedDigits(String value) {
    if (value.isEmpty) {
      return false;
    }
    for (var i = 1; i < value.length; i++) {
      if (value[i] != value[0]) {
        return false;
      }
    }
    return true;
  }

  bool _isSequentialDigits(String value) {
    if (value.length < 2) {
      return false;
    }
    var ascending = true;
    var descending = true;
    for (var i = 0; i < value.length - 1; i++) {
      final current = value.codeUnitAt(i);
      final next = value.codeUnitAt(i + 1);
      if (next - current != 1) {
        ascending = false;
      }
      if (current - next != 1) {
        descending = false;
      }
      if (!ascending && !descending) {
        return false;
      }
    }
    return ascending || descending;
  }

  void _handleSafePasswordChanged(String _) {
    final error = _calculateSafePasswordError();
    setState(() {
      _safePasswordError = error;
    });
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF4F5F7),
      hintStyle: const TextStyle(color: Color(0xFFB8BCC4)),
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.transparent),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF337EFF), width: 1.5),
      ),
    );
  }

  Widget _buildSuffixIcons() {
    if (_controller.text.isEmpty) {
      return const SizedBox.shrink();
    }
    final List<Widget> actions = [
      InkWell(
        onTap: () {
          _controller.clear();
          setState(() {});
        },
        child: Container(
          color: Colors.transparent,
          height: 40,
          child: const Icon(
            Icons.close,
            size: 18,
            color: Color(0xFFB8BCC4),
          ),
        ),
      ),
      const SizedBox(width: 4),
      InkWell(
        onTap: () {
          setState(() {
            _showPassword = !_showPassword;
          });
        },
        child: Container(
          color: Colors.transparent,
          height: 40,
          child: Icon(
            Icons.visibility_outlined,
            size: 20,
            color: _showPassword
                ? Theme.of(context).primaryColor
                : const Color(0xFFB8BCC4),
          ),
        ),
      ),
      const SizedBox(width: 12),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: actions,
      mainAxisAlignment: MainAxisAlignment.end,
    );
  }

  Widget _buildFieldError(String? error) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 150),
      child: error == null
          ? const SizedBox(height: 8, key: ValueKey('safe-error-empty'))
          : Padding(
              key: ValueKey<String>('safe-error-$error'),
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  error,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFE6605C),
                  ),
                ),
              ),
            ),
    );
  }

  Future<void> _verify() async {
    final error = _calculateSafePasswordError(force: true);
    if (error != null) {
      setState(() {
        _safePasswordError = error;
      });
      ChatToast.toast(error);
      return;
    }
    if (_verifying) {
      return;
    }
    setState(() {
      _verifying = true;
    });

    final result = await widget.onVerifySafePassword(_controller.text.trim());

    if (!mounted) {
      return;
    }

    setState(() {
      _verifying = false;
    });

    if (result.isSuccess) {
      Navigator.of(context).pop(true);
      return;
    }

    ChatToast.toast(_mapVerifyMessage(result));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final bool isDesktop = AuthPageContainer.isDesktop;

    final Widget content = SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isDesktop)
                AuthDesktopPageHeader(
                  title: s.safePasswordVerifyTitle,
                  onBack: () => Navigator.of(context).maybePop(),
                )
              else
                const SizedBox(height: 16),
              Text(
                s.safePasswordVerifyInstruction,
                style: const TextStyle(fontSize: 14, color: Color(0xFF4F5460)),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _controller,
                maxLength: 8,
                obscureText: !_showPassword,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(s.safePasswordFieldHint).copyWith(
                  suffixIcon: _buildSuffixIcons(),
                ),
                inputFormatters: [AuthInputFormatters.safePassword],
                onChanged: _handleSafePasswordChanged,
                onSubmitted: (_) => _verify(),
              ),
              _buildFieldError(_safePasswordError),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _verifying ? null : _verify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF337EFF),
                    disabledBackgroundColor: const Color(0xFFD5D8DC),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _verifying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          s.authSubmitButton,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      appBar: isDesktop
          ? null
          : AppBar(
              title: Text(s.safePasswordVerifyTitle),
              elevation: 0,
            ),
      backgroundColor: isDesktop ? const Color(0xFFEFF1F4) : Colors.white,
      body: AuthPageContainer(child: content),
    );
  }
}

String _mapVerifyMessage(NIMResult<void> result) {
  final s = S.of();
  switch (result.code) {
    case 20001:
      return s.verifyErrorUserNotExist;
    case 20002:
      return s.verifyErrorPasswordIncorrect;
    case 20003:
      return s.verifyErrorUntrustedDevice;
    case 20004:
      return s.verifyErrorIllegalMethod;
    case 20005:
      return s.verifyErrorCodeSent;
    case 20006:
      return s.verifyErrorCodeIncorrect;
    case 20007:
      return s.verifyErrorCodeFrequent;
    case 20008:
      return s.verifyErrorSafePasswordIncorrect;
    case 20099:
      return s.verifyErrorService;
    default:
      return ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
  }
}
