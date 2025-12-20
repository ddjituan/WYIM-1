// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart' as intl;
import 'package:lottie/lottie.dart';
import 'package:nim_chatkit/model/ait/ait_msg.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import '../../../helper/chat_message_helper.dart';
import '../../../view_model/chat_view_model.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';

class ChatKitMessageTextItem extends StatefulWidget {
  final NIMMessage message;

  final ChatUIConfig? chatUIConfig;

  final bool needPadding;

  final int? maxLines;

  const ChatKitMessageTextItem(
      {Key? key,
      required this.message,
      this.chatUIConfig,
      this.needPadding = true,
      this.maxLines})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => ChatKitMessageTextState();
}

class ChatKitMessageTextState extends State<ChatKitMessageTextItem> {
  // 电话号码正则表达式
  // ignore: unused_field
  static final RegExp _phoneRegex = RegExp(
    r'(?:(?:\+86)|(?:86))?\s*1[3-9]\d{9}|(?:0\d{2,3}[-\s]?)?\d{7,8}',
  );

  bool? _showEachMessageTime;
  late final VoidCallback _prefListener;

  @override
  void initState() {
    super.initState();
    _prefListener = () {
      if (!mounted) return;
      setState(() {
        _showEachMessageTime = _MessageTimePreference.notifier.value;
      });
    };
    _MessageTimePreference.notifier.addListener(_prefListener);
    _showEachMessageTime = _MessageTimePreference.notifier.value;
    _MessageTimePreference.refresh();
  }

  @override
  void dispose() {
    _MessageTimePreference.notifier.removeListener(_prefListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    //处理数字人返回的消息
    if (widget.maxLines == null &&
        ChatMessageHelper.isReceivedMessageFromAi(widget.message)) {
      //占位
      if (widget.message.aiConfig?.aiStreamStatus ==
          V2NIMMessageAIStreamStatus
              .V2NIM_MESSAGE_AI_STREAM_STATUS_PLACEHOLDER) {
        return Container(
            // lottie 动画占位
            padding: widget.needPadding
                ? const EdgeInsets.only(
                    left: 16, top: 12, right: 16, bottom: 12)
                : null,
            child: _wrapWithDesktopTimestamp(
              Lottie.asset('lottie/ani_ai_stream_holder.json',
                  package: kPackage, width: 24, height: 24),
            ));
      } else {
        return Container(
            padding: widget.needPadding
                ? const EdgeInsets.only(
                    left: 16, top: 12, right: 16, bottom: 12)
                : null,
            child: _wrapWithDesktopTimestamp(Markdown(
              data: widget.message.text ?? '',
              shrinkWrap: true, // 关键：收缩内容高度// 最大行数控制// 溢出处理)),
              padding: EdgeInsets.all(0.0),
              physics: ClampingScrollPhysics(), //禁用内部的滚动
            )));
      }
    }
    String text;
    try {
      text = Encrypt.shared.decrypt(widget.message.text ?? '');
    } catch (e) {
      text = widget.message.text ?? '';
    }

    var matches = RegExp("\\[[^\\[]{1,10}\\]").allMatches(text);
    List<InlineSpan> spans = [];
    int preIndex = 0;
    var remoteExtension = null;
    if (widget.message.serverExtension?.isNotEmpty == true &&
        !ChatMessageHelper.isReceivedMessageFromAi(widget.message)) {
      remoteExtension = jsonDecode(widget.message.serverExtension!);
    }
    if (matches.isNotEmpty) {
      for (final match in matches) {
        if (match.start > preIndex) {
          spans.addAll(_buildTextSpans(
              context, text.substring(preIndex, match.start), preIndex,
              end: match.start,
              chatUIConfig: widget.chatUIConfig,
              remoteExtension: remoteExtension));
        }
        var span = ChatMessageHelper.imageSpan(match.group(0));
        if (span != null) {
          spans.add(span);
        } else if (match.group(0)?.isNotEmpty == true) {
          spans.addAll(_buildTextSpans(context, match.group(0)!, 0,
              chatUIConfig: widget.chatUIConfig,
              remoteExtension: remoteExtension));
        }
        preIndex = match.end;
      }
      if (preIndex < text.length) {
        spans.addAll(_buildTextSpans(
            context, text.substring(preIndex, text.length), preIndex,
            chatUIConfig: widget.chatUIConfig,
            remoteExtension: remoteExtension));
      }
    } else {
      spans.addAll(_buildTextSpans(context, text, 0,
          chatUIConfig: widget.chatUIConfig, remoteExtension: remoteExtension));
    }
    final Widget textWidget = widget.maxLines == null
        ? Text.rich(TextSpan(children: spans))
        : Text.rich(
            TextSpan(children: spans),
            maxLines: widget.maxLines,
            overflow: TextOverflow.ellipsis,
          );
    return Container(
      //放到里面
      padding: widget.needPadding
          ? const EdgeInsets.only(left: 16, top: 12, right: 16, bottom: 12)
          : null,
      child:
          _wrapWithDesktopTimestamp(_wrapWithTranslation(context, textWidget)),
    );
  }

  Widget _wrapWithTranslation(BuildContext context, Widget child) {
    return child;
    // final chatViewModel = context.watch<ChatViewModel>();
    // final translation = chatViewModel.translationForMessage(widget.message);
    // final isTranslating = chatViewModel.isMessageTranslating(widget.message);
    // final errorCode = chatViewModel.translationErrorCode(widget.message);

    // if (translation == null && !isTranslating && errorCode == null) {
    //   return child;
    // }

    // Widget statusWidget;
    // if (isTranslating) {
    //   statusWidget = Row(
    //     mainAxisSize: MainAxisSize.min,
    //     children: [
    //       const SizedBox(
    //         width: 14,
    //         height: 14,
    //         child: CircularProgressIndicator(strokeWidth: 2),
    //       ),
    //       const SizedBox(width: 6),
    //       Text(
    //         S.of(context).chatTranslating,
    //         style: const TextStyle(fontSize: 12, color: Color(0xFF8A93A3)),
    //       ),
    //     ],
    //   );
    // } else if (translation != null) {
    //   statusWidget = Text(
    //     translation,
    //     style: const TextStyle(fontSize: 13, color: Color(0xFF4D627B)),
    //   );
    // } else {
    //   final codeText = errorCode == null ? '' : ' ($errorCode)';
    //   statusWidget = Text(
    //     '翻译失败$codeText',
    //     style: const TextStyle(fontSize: 12, color: Color(0xFFB3261E)),
    //   );
    // }

    // return Column(
    //   crossAxisAlignment: CrossAxisAlignment.start,
    //   mainAxisSize: MainAxisSize.min,
    //   children: [
    //     child,
    //     const SizedBox(height: 6),
    //     statusWidget,
    //   ],
    // );
  }

  List<InlineSpan> _buildTextSpans(
    BuildContext context,
    String text,
    int startIndex, {
    int? end,
    ChatUIConfig? chatUIConfig,
    dynamic remoteExtension,
  }) {
    // 如果是数字人消息，使用原有逻辑
    if (ChatMessageHelper.isReceivedMessageFromAi(widget.message)) {
      return ChatMessageHelper.textSpan(
        context,
        false,
        text,
        startIndex,
        end: end,
        chatUIConfig: chatUIConfig,
        remoteExtension: remoteExtension,
      );
    }

    return ChatMessageHelper.buildTextSpansWithPhoneAndUrlDetection(
      context,
      widget.message.isSelf ?? false,
      text,
      startIndex,
      end: end,
      chatUIConfig: chatUIConfig,
      remoteExtension: remoteExtension,
    );
  }

  bool _shouldShowDesktopTimestamp() {
    return widget.maxLines == null &&
        NavigationHelper.isDesktop &&
        (_showEachMessageTime ?? false);
  }

  Widget _wrapWithDesktopTimestamp(Widget child) {
    if (!_shouldShowDesktopTimestamp()) {
      return child;
    }
    final timestampText = _formatDesktopTimestamp();
    if (timestampText == null) {
      return child;
    }
    final bool isSelf = widget.message.isSelf ?? false;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: child),
        const SizedBox(width: 6),
        Text(
          timestampText,
          style: const TextStyle(fontSize: 11, color: Color(0xFF8A93A3)),
          textAlign: isSelf ? TextAlign.left : TextAlign.right,
        ),
      ],
    );
  }

  String? _formatDesktopTimestamp() {
    final int? timestamp = widget.message.createTime;
    if (timestamp == null || timestamp <= 0) {
      return null;
    }
    final dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return intl.DateFormat('HH:mm').format(dateTime);
  }
}

class _MessageTimePreference {
  static const String _keyShowEachMessageTime = 'other_show_each_message_time';
  static final ValueNotifier<bool?> notifier = ValueNotifier<bool?>(null);
  static bool _loading = false;

  static Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    try {
      final accountId =
          getIt<IMLoginService>().userInfo?.accountId?.trim() ?? '';
      final accountKey = accountId.isEmpty ? 'default' : accountId;
      final scopedKey = '${_keyShowEachMessageTime}_$accountKey';
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getBool(scopedKey) ?? false;
      if (notifier.value != value) {
        notifier.value = value;
      }
    } finally {
      _loading = false;
    }
  }
}

class AitItemModel {
  String account;
  String text;
  AitSegment segment;

  AitItemModel(this.account, this.text, this.segment);
}
