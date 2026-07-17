// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:common/common.dart';
import 'package:common/other_settings_settings.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart' as intl;
import 'package:lottie/lottie.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/model/ait/ait_contacts_model.dart';
import 'package:nim_chatkit/model/ait/ait_msg.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/view_model/chat_view_model.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:provider/provider.dart';

import '../../../helper/chat_message_helper.dart';

class ChatKitMessageTextItem extends StatefulWidget {
  final NIMMessage message;

  final ChatUIConfig? chatUIConfig;

  final bool needPadding;

  final int? maxLines;
  final void Function(Offset?)? onSecondaryTap;
  final bool checkDetailEnable;

  const ChatKitMessageTextItem({
    Key? key,
    required this.message,
    this.chatUIConfig,
    this.needPadding = true,
    this.maxLines,
    this.onSecondaryTap,
    this.checkDetailEnable = false,
  }) : super(key: key);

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
  final FocusNode _desktopFocusNode =
      FocusNode(debugLabel: 'chat_text_desktop_focus');
  final GlobalKey _selectableTextKey = GlobalKey();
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
    _desktopFocusNode.dispose();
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
    final bool isDesktop = NavigationHelper.isDesktop;
    final Widget textWidget = isDesktop
        ? Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (event) {
              if (event.kind == PointerDeviceKind.mouse &&
                  event.buttons == kSecondaryMouseButton) {
                widget.onSecondaryTap?.call(event.position);
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _desktopFocusNode.requestFocus(),
              child: SelectableText.rich(
                TextSpan(children: spans),
                key: _selectableTextKey,
                maxLines: widget.maxLines,
                focusNode: _desktopFocusNode,
                enableInteractiveSelection: true,
                contextMenuBuilder: _buildDesktopEmptyMenu,
              ),
            ),
          )
        : widget.maxLines == null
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
      child: _wrapWithDesktopTimestamp(textWidget),
    );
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
        onTapAitLink: _handleAitTap,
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
      onTapAitLink: _handleAitTap,
    );
  }

  Future<void> _handleAitTap(String account, String mentionText) async {
    final customTap = widget.chatUIConfig?.onTapAitLink;
    if (customTap != null) {
      customTap.call(account, mentionText);
      return;
    }

    if (account == AitContactsModel.accountAll) {
      return;
    }

    if (IMKitClient.account() == account) {
      gotoMineInfoPage(context);
      return;
    }

    final conversationId = widget.message.conversationId;
    final conversationType = widget.message.conversationType;
    if (conversationId != null &&
        (conversationType == NIMConversationType.team ||
            conversationType == NIMConversationType.superTeam)) {
      final viewModel = context.read<ChatViewModel>();
      final teamId = ChatKitUtils.getConversationTargetId(conversationId);
      final canOpenProfile = await canOpenTeamMemberProfile(
        teamId: teamId,
        teamType: conversationType == NIMConversationType.superTeam
            ? NIMTeamType.typeSuper
            : NIMTeamType.typeNormal,
        targetAccountId: account,
        restrictForNormalMembers: viewModel.memberInfoRestricted,
        currentRole: viewModel.myTeamRole,
        currentAccountId: IMKitClient.account(),
      );
      if (!mounted || !canOpenProfile) {
        return;
      }
    }

    goToContactDetail(context, account);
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
    final locale = Localizations.localeOf(context);
    final duration = _desktopTimezoneOffsetForLocale(locale);
    final utcTime = DateTime.fromMillisecondsSinceEpoch(timestamp, isUtc: true);
    final localizedTime = utcTime.add(duration);
    final localeName = locale.countryCode?.isNotEmpty == true
        ? '${locale.languageCode}_${locale.countryCode}'
        : locale.languageCode;
    return intl.DateFormat.yMd(localeName).add_Hm().format(localizedTime);
  }
}

Duration _desktopTimezoneOffsetForLocale(Locale locale) {
  switch (locale.languageCode.toLowerCase()) {
    case 'zh':
      return const Duration(hours: 8);
    case 'en':
      return const Duration(hours: -5);
    case 'vi':
      return const Duration(hours: 7);
    default:
      return DateTime.now().timeZoneOffset;
  }
}

class _MessageTimePreference {
  static final ValueNotifier<bool?> notifier = ValueNotifier<bool?>(null);
  static bool _loading = false;
  static bool _listeningStore = false;

  static void _ensureStoreListener() {
    if (_listeningStore) {
      return;
    }
    _listeningStore = true;
    OtherSettingsStore.showEachMessageTimeNotifier.addListener(() {
      final value = OtherSettingsStore.showEachMessageTimeNotifier.value;
      if (notifier.value != value) {
        notifier.value = value;
      }
    });
  }

  static Future<void> refresh() async {
    if (_loading) return;
    _ensureStoreListener();
    _loading = true;
    try {
      final config = await OtherSettingsStore.load();
      final value = config.showEachMessageTime;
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

Widget _buildDesktopEmptyMenu(
  BuildContext context,
  EditableTextState state,
) {
  return const SizedBox.shrink();
}
