import 'dart:convert';
import 'dart:io';

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:im_demo/l10n/S.dart';
import 'package:netease_common_ui/base/default_language.dart';

class SecurityChangeSafePasswordPage extends StatefulWidget {
  const SecurityChangeSafePasswordPage({Key? key}) : super(key: key);

  @override
  State<SecurityChangeSafePasswordPage> createState() =>
      _SecurityChangeSafePasswordPageState();
}

class _SecurityChangeSafePasswordPageState
    extends State<SecurityChangeSafePasswordPage> {
  final TextEditingController _oldPwdCtrl = TextEditingController();
  final TextEditingController _newPwdCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  final FocusNode _oldFocus = FocusNode();
  final FocusNode _newFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  static final RegExp _safePasswordRegex = RegExp(r'^\d{8}$');

  String? _oldError;
  String? _newError;
  String? _confirmError;

  bool _showOldPwd = false;
  bool _showNewPwd = false;
  bool _showConfirmPwd = false;

  bool _isSubmitting = false;
  bool _canSubmit = false;

  @override
  void initState() {
    super.initState();
    _oldPwdCtrl.addListener(_updateSubmitState);
    _newPwdCtrl.addListener(_updateSubmitState);
    _confirmCtrl.addListener(_updateSubmitState);
  }

  @override
  void dispose() {
    _oldPwdCtrl.removeListener(_updateSubmitState);
    _newPwdCtrl.removeListener(_updateSubmitState);
    _confirmCtrl.removeListener(_updateSubmitState);
    _oldPwdCtrl.dispose();
    _newPwdCtrl.dispose();
    _confirmCtrl.dispose();
    _oldFocus.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _updateSubmitState() {
    final oldValid = _validateOld(force: false);
    final newValid = _validateNew(force: false);
    final confirmValid = _validateConfirm(force: false);
    final canSubmit = oldValid && newValid && confirmValid;
    if (!mounted) {
      return;
    }
    setState(() {
      _canSubmit = canSubmit;
    });
  }

  bool _validateOld({required bool force}) {
    final value = _oldPwdCtrl.text.trim();
    String? error;
    final s = S.of(context);
    if (value.isEmpty) {
      error = force ? s.changeSafePasswordOldRequired : null;
    } else if (!_safePasswordRegex.hasMatch(value)) {
      error = s.registerSafePasswordDigitsRule;
    }
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _oldError = error;
    });
    return error == null;
  }

  bool _validateNew({required bool force}) {
    final value = _newPwdCtrl.text.trim();
    String? error;
    final s = S.of(context);
    if (value.isEmpty) {
      error = force ? s.safePasswordErrorRequired : null;
    } else if (!_safePasswordRegex.hasMatch(value)) {
      error = s.safePasswordErrorDigitsOnly;
    } else if (_isRepeatedDigits(value) || _isSequentialDigits(value)) {
      error = s.safePasswordErrorRule;
    } else if (value == _oldPwdCtrl.text.trim()) {
      error = s.changeSafePasswordNewSameAsOld;
    }
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _newError = error;
    });
    return error == null;
  }

  bool _validateConfirm({required bool force}) {
    final value = _confirmCtrl.text.trim();
    String? error;
    final s = S.of(context);
    if (value.isEmpty) {
      error = force ? s.registerConfirmRequired : null;
    } else if (value != _newPwdCtrl.text.trim()) {
      error = s.registerConfirmMismatch;
    }
    if (!mounted) {
      return error == null;
    }
    setState(() {
      _confirmError = error;
    });
    return error == null;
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

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF4F5F7),
      hintStyle: const TextStyle(color: Color(0xFFB8BCC4)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(10),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.transparent, width: 0),
        borderRadius: BorderRadius.circular(10),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF337EFF), width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF337EFF), width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF337EFF), width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  Widget _buildVisibilitySuffix({
    required bool visible,
    required VoidCallback onToggle,
    required TextEditingController controller,
    required BuildContext context,
  }) {
    if (controller.text.isEmpty) {
      return const SizedBox.shrink();
    }
    final List<Widget> actions = [
      InkWell(
        onTap: () {
          controller.clear();
          _updateSubmitState();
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
          setState(onToggle);
        },
        child: Container(
          color: Colors.transparent,
          height: 40,
          child: Icon(
            Icons.visibility_outlined,
            size: 20,
            color: visible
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

  Widget _buildError(String? error) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 150),
      child: error == null
          ? const SizedBox(height: 8, key: ValueKey('error-empty'))
          : Padding(
              key: ValueKey<String>('error-$error'),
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

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    final s = S.of(context);
    final oldValid = _validateOld(force: true);
    final newValid = _validateNew(force: true);
    final confirmValid = _validateConfirm(force: true);
    if (!oldValid || !newValid || !confirmValid) {
      return;
    }

    if (_isSubmitting) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    await Future<void>.delayed(const Duration(milliseconds: 300));

    final params = NIMUserUpdateParam(
        serverExtension: jsonEncode({
      'action': 'update_safe_pwd',
      'old_pwd': _oldPwdCtrl.text.trim(),
      'new_pwd': _newPwdCtrl.text,
    }));
    final result =
        await NimCore.instance.userService.updateSelfUserProfile(params);

    if (!mounted) {
      return;
    }
    setState(() {
      _isSubmitting = false;
    });

    // 20000：修改成功
    // 20001：旧密码不正确
    // 20002：新密码必须是8位数字
    // 20003：新密码不能是相同数字
    // 20004：新密码不能是连续数字
    // 20099：服务异常
    if (result.code == 20000) {
      ChatToast.toast(s.changeSafePasswordSuccess);

      Navigator.of(context).pop(_newPwdCtrl.text.trim());
      return;
    }

    String msg = ErrorCode.message(
      result.code,
      locale: CommonUIDefaultLanguage.commonDefaultLanguage,
    );
    switch (result.code) {
      case 20001:
        msg = s.changeSafePasswordOldIncorrect;
        break;
      case 20002:
        msg = s.registerSafePasswordDigitsRule;
        break;
      case 20003:
        msg = s.registerSafePasswordDuplicateRule;
        break;
      case 20004:
        msg = s.registerSafePasswordSequenceRule;
        break;
      case 20099:
        msg = s.commonServiceExceptionShort;
        break;
    }
    ChatToast.toast(msg);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          s.changeSafePasswordTitle,
          style: const TextStyle(color: Color(0xFF111827), fontSize: 18),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          color: const Color(0xFF337EFF),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                TextField(
                  controller: _oldPwdCtrl,
                  focusNode: _oldFocus,
                  decoration:
                      _inputDecoration(s.changeSafePasswordOldHint).copyWith(
                    suffixIcon: _buildVisibilitySuffix(
                      visible: _showOldPwd,
                      onToggle: () {
                        _showOldPwd = !_showOldPwd;
                      },
                      controller: _oldPwdCtrl,
                      context: context,
                    ),
                  ),
                  obscureText: !_showOldPwd,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: false,
                    signed: false,
                  ),
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                  onSubmitted: (_) => _newFocus.requestFocus(),
                ),
                _buildError(_oldError),
                const SizedBox(height: 12),
                TextField(
                  controller: _newPwdCtrl,
                  focusNode: _newFocus,
                  decoration:
                      _inputDecoration(s.changeSafePasswordNewHint).copyWith(
                    suffixIcon: _buildVisibilitySuffix(
                      visible: _showNewPwd,
                      onToggle: () {
                        _showNewPwd = !_showNewPwd;
                      },
                      controller: _newPwdCtrl,
                      context: context,
                    ),
                  ),
                  obscureText: !_showNewPwd,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: false,
                    signed: false,
                  ),
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                  onSubmitted: (_) => _confirmFocus.requestFocus(),
                ),
                _buildError(_newError),
                const SizedBox(height: 12),
                TextField(
                  controller: _confirmCtrl,
                  focusNode: _confirmFocus,
                  decoration: _inputDecoration(s.changeSafePasswordConfirmHint)
                      .copyWith(
                    suffixIcon: _buildVisibilitySuffix(
                      visible: _showConfirmPwd,
                      onToggle: () {
                        _showConfirmPwd = !_showConfirmPwd;
                      },
                      controller: _confirmCtrl,
                      context: context,
                    ),
                  ),
                  obscureText: !_showConfirmPwd,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: false,
                    signed: false,
                  ),
                  textInputAction: Platform.isIOS
                      ? TextInputAction.done
                      : TextInputAction.none,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                  onSubmitted: (_) => _handleSubmit(),
                ),
                _buildError(_confirmError),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed:
                        !_canSubmit || _isSubmitting ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF337EFF),
                      disabledBackgroundColor: const Color(0xFFD5D8DC),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isSubmitting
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
                            s.changePasswordSubmit,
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
      ),
    );
  }
}
