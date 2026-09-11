import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 密码输入框：显隐/清空在组件内更新，避免父级整页 rebuild。
class AuthObscuredTextField extends StatefulWidget {
  const AuthObscuredTextField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.decoration,
    this.inputFormatters,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final InputDecoration decoration;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onChanged;

  @override
  State<AuthObscuredTextField> createState() => _AuthObscuredTextFieldState();
}

class _AuthObscuredTextFieldState extends State<AuthObscuredTextField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        final hasText = value.text.isNotEmpty;
        return TextField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          obscureText: _obscured,
          decoration: widget.decoration.copyWith(
            suffixIcon: hasText
                ? _AuthFieldSuffix(
                    onClear: () {
                      widget.controller.clear();
                      widget.onChanged?.call();
                    },
                    onToggleVisibility: () {
                      setState(() => _obscured = !_obscured);
                    },
                    obscured: _obscured,
                  )
                : null,
          ),
          textInputAction: widget.textInputAction,
          inputFormatters: widget.inputFormatters,
          onChanged: (_) => widget.onChanged?.call(),
          onSubmitted: widget.onSubmitted,
        );
      },
    );
  }
}

/// 普通输入框：清空按钮在组件内更新。
class AuthClearTextField extends StatelessWidget {
  const AuthClearTextField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.decoration,
    this.inputFormatters,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.maxLength,
    this.maxLengthEnforcement,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final InputDecoration decoration;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onChanged;
  final int? maxLength;
  final MaxLengthEnforcement? maxLengthEnforcement;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final hasText = value.text.isNotEmpty;
        return TextField(
          controller: controller,
          focusNode: focusNode,
          maxLength: maxLength,
          maxLengthEnforcement: maxLengthEnforcement,
          decoration: decoration.copyWith(
            suffixIcon: hasText
                ? IconButton(
                    splashRadius: 18,
                    onPressed: () {
                      controller.clear();
                      onChanged?.call();
                    },
                    icon: const Icon(
                      Icons.close,
                      size: 18,
                      color: Color(0xFFB8BCC4),
                    ),
                  )
                : null,
          ),
          textInputAction: textInputAction,
          inputFormatters: inputFormatters,
          onChanged: (_) => onChanged?.call(),
          onSubmitted: onSubmitted,
        );
      },
    );
  }
}

class _AuthFieldSuffix extends StatelessWidget {
  const _AuthFieldSuffix({
    required this.onClear,
    required this.onToggleVisibility,
    required this.obscured,
  });

  final VoidCallback onClear;
  final VoidCallback onToggleVisibility;
  final bool obscured;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onClear,
          child: const SizedBox(
            height: 40,
            width: 32,
            child: Icon(Icons.close, size: 18, color: Color(0xFFB8BCC4)),
          ),
        ),
        InkWell(
          onTap: onToggleVisibility,
          child: SizedBox(
            height: 40,
            width: 32,
            child: Icon(
              Icons.visibility_outlined,
              size: 20,
              color: obscured ? const Color(0xFFB8BCC4) : primary,
            ),
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}
