// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:azlistview_plus/azlistview_plus.dart';
import 'package:common/common.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:extended_text_field/extended_text_field.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:image/image.dart' as img;

import 'package:image_picker/image_picker.dart';
import 'package:netease_common/netease_common.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_plugin_core_kit/netease_plugin_core_kit.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit_ui/model/user_card_attachment.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit/model/ait/ait_contacts_model.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/manager/ai_user_manager.dart';
import 'package:nim_chatkit/message/message_helper.dart';
import 'package:nim_chatkit/message/message_revoke_info.dart';
import 'package:nim_chatkit_ui/helper/chat_draft_store.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/desktop_sender_label_preferences.dart';
import 'package:nim_chatkit_ui/helper/permission_dialog_helper.dart';
import 'package:nim_chatkit_ui/view/ait/ait_manager.dart';
import 'package:nim_chatkit_ui/view/ait/ait_model.dart';
import 'package:nim_chatkit_ui/view/input/emoji/emoji_text.dart';
import 'package:nim_chatkit_ui/view/input/emoji_panel.dart';
import 'package:nim_chatkit_ui/view/input/ne_special_text_span_builder.dart';
import 'package:nim_chatkit_ui/view/input/translate_panel.dart';
import 'package:nim_teamkit_ui/widgets/team_az_list_view.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:scroll_to_index/scroll_to_index.dart';
import 'package:video_player/video_player.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

import '../../chat_kit_client.dart';
import '../../l10n/S.dart';
import '../../view_model/chat_view_model.dart';
import 'actions.dart';
import 'package:nim_chatkit_ui/view/money/money_chat_actions.dart';
import 'package:nim_chatkit_ui/view/money/money_chat_flow.dart';
import 'more_panel.dart';
import 'record_panel.dart';
import 'quick_reply/quick_reply_store.dart';

class BottomInputField extends StatefulWidget {
  const BottomInputField(
      {Key? key,
      required this.scrollController,
      required this.conversationType,
      required this.conversationId,
      this.hint,
      this.chatUIConfig,
      this.desktopQuickReplyVisible = false,
      this.onDesktopQuickReplyVisibilityChange,
      this.onSpeakIntervalStateChange})
      : super(key: key);

  final String? hint;
  final NIMConversationType conversationType;
  final AutoScrollController scrollController;
  final ChatUIConfig? chatUIConfig;
  final String conversationId;
  final bool desktopQuickReplyVisible;
  final ValueChanged<bool>? onDesktopQuickReplyVisibilityChange;
  final ValueChanged<int>? onSpeakIntervalStateChange;

  @override
  State<StatefulWidget> createState() => BottomInputFieldState();
}

class BottomInputFieldState extends State<BottomInputField>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  static const String _kTeamExtensionTextOnlyKey = 'yxTextOnlyMode';
  static const String _kDesktopMessageTimeAction = 'desktop_message_time';
  static const String _kDesktopAccountTypeAction = 'desktop_account_type';
  static const String blank = ' ';
  static const String _kDesktopDeviceInfoAction = 'desktop_device_info';
  static const double _kMobileActionButtonSize = 40;
  static const double _kMobileInputMinHeight = 36;

  late TextEditingController inputController;
  late TextEditingController titleController;
  late ScrollController _scrollController;
  late FocusNode _focusNode;
  late ChatViewModel _viewModel;

  String inputText = '';

  bool mute = false;
  bool _keyboardShow = false;
  bool _recording = false;

  /// none, input, record, emoji, more
  String _currentType = ActionConstants.none;

  bool _rawKeyboardListenerAttached = false;
  bool _isHandlingPaste = false;

  bool _showSendButton = false;
  late AnimationController _sendButtonController;
  bool _inputHasFocus = false;
  bool _inputStateRebuildScheduled = false;
  bool _desktopShowEachMessageTime = false;
  bool _desktopShowAccountType = DesktopSenderLabelPreferences.showAccountType;
  bool _desktopShowDeviceInfo = DesktopSenderLabelPreferences.showDeviceInfo;
  bool _desktopMessageTimeListenerAttached = false;
  bool _lastMuteState = false;
  bool _muteCleanupScheduled = false;

  AitManager? _aitManager;
  String? _currentConversationId;

  bool _isExpanded = false;

  // 展开输入框翻译面板
  bool _isTranslating = false;
  final GlobalKey<dynamic> _translatePanel = GlobalKey();

  ChatMessage? _replyMessageTemp;
  Timer? _speakIntervalTimer;
  Timer? _restoreFocusTimer;
  String _desktopDraftSignature = '';
  int _speakIntervalRemain = 0;
  int _sendFocusToken = 0;

  static const double _kDesktopToolbarButtonSize = 34;
  static const double _kDesktopEmojiPanelWidth = 360;
  static const double _kDesktopEmojiPanelHeight = 197;
  static const double _kDesktopEmojiPanelGap = 8;
  static const double _kDesktopEmojiPanelHorizontalAdjust = 170;
  static const Offset _kDesktopEmojiPanelOffset = Offset(
      -(_kDesktopEmojiPanelWidth - _kDesktopToolbarButtonSize) / 2 +
          _kDesktopEmojiPanelHorizontalAdjust,
      -(_kDesktopEmojiPanelHeight + _kDesktopEmojiPanelGap));
  static const double _kDesktopMentionPanelWidth = 320;
  static const double _kDesktopMentionPanelMaxHeight = 360;
  static const double _kDesktopMentionHeaderHeight = 40;
  static const double _kDesktopMentionRowHeight = 48;
  static const double _kDesktopMentionPanelGap = 8;

  final LayerLink _desktopEmojiLink = LayerLink();
  final GlobalKey _desktopEmojiButtonKey = GlobalKey();
  final GlobalKey _desktopEmojiPanelKey = GlobalKey();
  OverlayEntry? _desktopEmojiOverlay;
  bool _desktopEmojiVisible = false;
  bool _desktopEmojiPointerRouteAttached = false;
  bool _desktopMediaPickerActive = false;
  bool _desktopDraggingFiles = false;

  final ImagePicker _cameraPicker = ImagePicker();

  OverlayEntry? _mobileAttachmentOverlay;
  bool _mobileAttachmentVisible = false;
  final LayerLink _desktopMentionLink = LayerLink();
  final GlobalKey _desktopInputContainerKey = GlobalKey();
  OverlayEntry? _desktopMentionOverlay;
  Completer<dynamic>? _desktopMentionCompleter;
  Offset _desktopMentionCaretOffset = Offset.zero;
  double _desktopMentionPanelHeight =
      _kDesktopMentionHeaderHeight + _kDesktopMentionRowHeight;
  int? _desktopMentionTriggerIndex;
  String _desktopMentionFilter = '';

  hideAllPanel() {
    _removeDesktopEmojiPanel();
    _focusNode.unfocus();
    setState(() {
      _currentType = ActionConstants.none;
      _isExpanded = false;
    });
  }

  addMention(String accId) {
    if (enableAit()) {
      _addAitMember(accId, reAdd: true);
    }
  }

  bool _isTextOnlyRestricted() {
    if (widget.conversationType != NIMConversationType.team) {
      return false;
    }
    final current = NIMChatCache.instance.currentChatSession;
    if (current?.conversationId != widget.conversationId ||
        current?.conversationType != widget.conversationType) {
      return false;
    }
    final role = NIMChatCache.instance.myTeamRole();
    if (role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager) {
      return false;
    }
    final extension = NIMChatCache.instance.teamInfo?.serverExtension;
    return _readTextOnlyFlag(extension);
  }

  bool _readTextOnlyFlag(String? extension) {
    if (extension == null || extension.isEmpty) {
      return false;
    }
    try {
      final decoded = json.decode(extension);
      if (decoded is Map) {
        final value = decoded[_kTeamExtensionTextOnlyKey];
        if (value is bool) {
          return value;
        }
        if (value is num) {
          return value != 0;
        }
        if (value is String) {
          final normalized = value.toLowerCase();
          return normalized == 'true' || normalized == '1';
        }
      }
    } catch (_) {
      // ignore malformed extension content
    }
    return false;
  }

  void _showTextOnlyToast() {
    ChatToast.toast(S.of(context).chatTextOnlyModeToast);
  }

  int _fetchSpeakIntervalLimit() {
    if (widget.conversationType != NIMConversationType.team) {
      return 0;
    }
    final role = NIMChatCache.instance.myTeamRole();
    if (role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager) {
      return 0;
    }
    final extension = NIMChatCache.instance.teamInfo?.serverExtension;
    if (extension == null || extension.isEmpty) {
      return 0;
    }
    try {
      final decoded = json.decode(extension);
      if (decoded is Map && decoded[kTeamExtensionSpeakInterval] != null) {
        final dynamic raw = decoded[kTeamExtensionSpeakInterval];
        if (raw is int) {
          return raw;
        }
        if (raw is num) {
          return raw.toInt();
        }
        if (raw is String) {
          return int.tryParse(raw) ?? 0;
        }
      }
    } catch (_) {
      // ignore malformed extension content
    }
    return 0;
  }

  int? _prepareSpeakIntervalAllowance({bool showToast = true}) {
    final limit = _fetchSpeakIntervalLimit();
    if (limit <= 0) {
      return 0;
    }
    if (_speakIntervalRemain > 0) {
      if (showToast) {
        ChatToast.toast(
            S.of(context).chatSpeakIntervalCountdown(_speakIntervalRemain));
      }
      return null;
    }
    return limit;
  }

  void _notifySpeakIntervalStateChange() {
    widget.onSpeakIntervalStateChange?.call(_speakIntervalRemain);
  }

  void _startSpeakIntervalCountdown(int seconds) {
    if (seconds <= 0) {
      return;
    }
    _speakIntervalTimer?.cancel();
    if (!mounted) {
      return;
    }
    setState(() {
      _speakIntervalRemain = seconds;
    });
    _notifySpeakIntervalStateChange();
    _speakIntervalTimer =
        Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_speakIntervalRemain <= 1) {
        timer.cancel();
        setState(() {
          _speakIntervalRemain = 0;
        });
        _notifySpeakIntervalStateChange();
      } else {
        setState(() {
          _speakIntervalRemain -= 1;
        });
        _notifySpeakIntervalStateChange();
      }
    });
  }

  _onRecordActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) {
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    if (_currentType == ActionConstants.record) {
      _currentType = ActionConstants.none;
    } else {
      _focusNode.unfocus();
      _currentType = ActionConstants.record;
    }
    setState(() {});
  }

  _onEmojiActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) {
    if (_isDesktopPlatform) {
      if (_desktopEmojiVisible) {
        _removeDesktopEmojiPanel();
      } else {
        _focusNode.requestFocus();
        _showDesktopEmojiPanel();
      }
      return;
    }
    if (_currentType == ActionConstants.emoji) {
      _currentType = ActionConstants.none;
    } else {
      _focusNode.unfocus();
      _currentType = ActionConstants.emoji;
    }
    setState(() {});
  }

  _onImageActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) {
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    // 收起键盘
    _focusNode.unfocus();

    var style = const TextStyle(fontSize: 16, color: CommonColors.color_333333);
    showBottomChoose<int>(
            context: context,
            actions: [
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context, 1);
                },
                child: Text(
                  S.of(context).chatMessagePickPhoto,
                  style: style,
                ),
              ),
              CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context, 2);
                },
                child: Text(
                  S.of(context).chatMessagePickVideo,
                  style: style,
                ),
              ),
            ],
            showCancel: true)
        .then((value) async {
      if (value == 1) {
        if (await _ensureCameraPermission(context)) {
          await _capturePhotoFromCamera();
        }
      } else if (value == 2) {
        if (await _ensureCameraPermission(context, includeMicrophone: true)) {
          await _captureVideoFromCamera();
        }
      }
    });
  }

  _onMoreActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) {
    if (_currentType == ActionConstants.more) {
      _currentType = ActionConstants.none;
    } else {
      _focusNode.unfocus();
      _currentType = ActionConstants.more;
    }
    setState(() {});
  }

  Widget _actionIcon(String iconPath, String type) {
    bool selected = _currentType == type && !mute;
    final double iconSize = _isDesktopPlatform ? 18 : 24;
    return CommonSvgPicture.asset(
      iconPath,
      package: kPackage,
      width: iconSize,
      height: iconSize,
      colorFilter: ColorFilter.mode(
          selected ? CommonColors.color_337eff : CommonColors.color_656a72,
          BlendMode.srcIn),
    );
  }

  Widget _buildDesktopSendButton(bool canSend) {
    final theme = Theme.of(context);
    final ButtonStyle style = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      minimumSize: const Size(72, 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ).copyWith(
      backgroundColor: MaterialStateProperty.resolveWith<Color?>(
        (states) => states.contains(MaterialState.disabled)
            ? const Color(0xffd4d6da)
            : theme.primaryColor,
      ),
      foregroundColor:
          MaterialStateProperty.resolveWith<Color?>((states) => Colors.white),
      overlayColor: MaterialStateProperty.resolveWith<Color?>((states) {
        if (states.contains(MaterialState.pressed)) {
          return Colors.white.withOpacity(0.12);
        }
        return null;
      }),
    );
    return TextButton(
      onPressed: canSend ? _sendTextMessage : null,
      style: style,
      child: Text(
        S.of(context).chatMessageSendAction,
        style: const TextStyle(fontSize: 14),
      ),
    );
  }

  Widget _buildDesktopToolbarButton(ActionItem action) {
    VoidCallback? tapHandler;
    if (action.enable && action.onTap != null && !mute) {
      tapHandler = () {
        if (_isDesktopPlatform && action.type != ActionConstants.emoji) {
          _removeDesktopEmojiPanel();
        }
        if (_isDesktopPlatform && action.type != ActionConstants.quickReply) {
          widget.onDesktopQuickReplyVisibilityChange?.call(false);
        }
        action.onTap!(context, widget.conversationId, widget.conversationType,
            messageSender: (message) {
          _viewModel.sendMessage(message);
        });
      };
    }
    final bool isEmojiAction = action.type == ActionConstants.emoji;
    final bool isMessageTimeAction = action.type == _kDesktopMessageTimeAction;
    final bool isAccountTypeAction = action.type == _kDesktopAccountTypeAction;
    final bool isDeviceInfoAction = action.type == _kDesktopDeviceInfoAction;
    final bool emojiActive = isEmojiAction && _desktopEmojiVisible;
    final bool isQuickReplyAction = action.type == ActionConstants.quickReply;
    final bool quickReplyActive =
        isQuickReplyAction && widget.desktopQuickReplyVisible;
    Widget buildButton(bool showMessageTime) {
      final bool isActive = emojiActive ||
          quickReplyActive ||
          (isMessageTimeAction && showMessageTime) ||
          (isAccountTypeAction && _desktopShowAccountType) ||
          (isDeviceInfoAction && _desktopShowDeviceInfo);
      final Widget icon = isMessageTimeAction
          ? Icon(
              Icons.schedule_outlined,
              size: 18,
              color:
                  isActive ? const Color(0xFF337EFF) : const Color(0xFF232832),
            )
          : isAccountTypeAction
              ? Icon(
                  Icons.badge_outlined,
                  size: 18,
                  color: isActive
                      ? const Color(0xFF337EFF)
                      : const Color(0xFF232832),
                )
              : isDeviceInfoAction
                  ? Icon(
                      Icons.devices_other_outlined,
                      size: 18,
                      color: isActive
                          ? const Color(0xFF337EFF)
                          : const Color(0xFF232832),
                    )
                  : action.icon;
      Widget button = GestureDetector(
        onTap: tapHandler,
        child: Container(
          width: _kDesktopToolbarButtonSize,
          height: _kDesktopToolbarButtonSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive ? const Color(0xfff0f6ff) : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isActive ? const Color(0xff337eff) : Colors.transparent,
            ),
          ),
          child: icon,
        ),
      );
      if (isEmojiAction) {
        button = CompositedTransformTarget(
          link: _desktopEmojiLink,
          child: KeyedSubtree(key: _desktopEmojiButtonKey, child: button),
        );
      }
      return Tooltip(
        message: action.title ?? '',
        child: button,
        verticalOffset: -50,
      );
    }

    if (isMessageTimeAction) {
      return buildButton(_desktopShowEachMessageTime);
    }
    if (isAccountTypeAction) {
      return buildButton(false);
    }
    if (isDeviceInfoAction) {
      return buildButton(false);
    }
    return buildButton(false);
  }

  _onUserCardActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) async {
    final result = await NavigationHelper.pushNamed(
        context, '/contact/selectorPage',
        arguments: {
          'mostCount': 1,
          'returnContact': true,
        });

    if (result is List && result.isNotEmpty) {
      final contact = result.first;
      if (contact is ContactInfo) {
        final attachment = UserCardAttachment.buildAttachment(
            contact.user.avatar ?? '',
            contact.user.name ?? '',
            contact.user.accountId ?? '');
        final messageResult = await MessageCreator.createCustomMessage(
          kCustomMessageNamecardKey,
          jsonEncode(attachment),
        );
        if (messageResult.isSuccess && messageResult.data != null) {
          if (messageSender != null) {
            messageSender(messageResult.data!);
          } else {
            _viewModel.sendMessage(messageResult.data!);
          }
        }
      }
    }
  }

  _onHistoryActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) {
    final handler = widget.chatUIConfig?.onDesktopHistoryTap;
    if (handler == null) {
      return;
    }
    handler(context, sessionId, sessionType);
  }

  Future<void> _onDesktopToggleMessageTimeTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) async {
    final _ = context;
    final __ = sessionId;
    final ___ = sessionType;
    final ____ = messageSender;
    final nextValue = !_desktopShowEachMessageTime;
    if (mounted) {
      setState(() {
        _desktopShowEachMessageTime = nextValue;
      });
    } else {
      _desktopShowEachMessageTime = nextValue;
    }
    await OtherSettingsStore.save(
      OtherSettingsConfig(
        showEachMessageTime: nextValue,
        autoTranslate: OtherSettingsStore.autoTranslateNotifier.value,
      ),
    );
    if (mounted) {
      _focusNode.requestFocus();
    }
  }

  Future<void> _initDesktopMessageTimeCache() async {
    final config = await OtherSettingsStore.load();
    if (!_desktopMessageTimeListenerAttached) {
      OtherSettingsStore.showEachMessageTimeNotifier
          .addListener(_onDesktopMessageTimePreferenceChanged);
      _desktopMessageTimeListenerAttached = true;
    }
    final value = config.showEachMessageTime;
    if (!mounted) {
      _desktopShowEachMessageTime = value;
      return;
    }
    setState(() {
      _desktopShowEachMessageTime = value;
    });
  }

  void _onDesktopToggleAccountTypeTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) {
    final _ = context;
    final __ = sessionId;
    final ___ = sessionType;
    final ____ = messageSender;
    final nextValue = !_desktopShowAccountType;
    DesktopSenderLabelPreferences.showAccountTypeNotifier.value = nextValue;
    if (!mounted) {
      _desktopShowAccountType = nextValue;
      return;
    }
    setState(() {
      _desktopShowAccountType = nextValue;
    });
  }

  void _onDesktopToggleDeviceInfoTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) {
    final _ = context;
    final __ = sessionId;
    final ___ = sessionType;
    final ____ = messageSender;
    final nextValue = !_desktopShowDeviceInfo;
    DesktopSenderLabelPreferences.toggleShowDeviceInfo();
    if (!mounted) {
      _desktopShowDeviceInfo = nextValue;
      return;
    }
    setState(() {
      _desktopShowDeviceInfo = nextValue;
    });
  }

  void _onDesktopMessageTimePreferenceChanged() {
    final value = OtherSettingsStore.showEachMessageTimeNotifier.value;
    if (_desktopShowEachMessageTime == value) {
      return;
    }
    if (!mounted) {
      _desktopShowEachMessageTime = value;
      return;
    }
    setState(() {
      _desktopShowEachMessageTime = value;
    });
  }

  List<ActionItem> _buildDesktopToolbarActions(ActionItem? emojiAction) {
    final List<ActionItem> actions = [];
    actions.add(ActionItem(
        type: ActionConstants.emoji,
        title: S.of(context).bottomInputTooltipSticker,
        icon: _actionIcon('images/ic_send_emoji.svg', ActionConstants.emoji),
        onTap: _onEmojiActionTap));
    actions.add(ActionItem(
        type: 'desktop_image',
        title: S.of(context).bottomInputTooltipImage,
        icon: CommonSvgPicture.asset(
          'images/send_image.svg',
          package: kPackage,
          width: 18,
          height: 18,
          colorFilter:
              const ColorFilter.mode(Color(0xFF232832), BlendMode.srcIn),
        ),
        onTap: _onDesktopImageActionTap));
    actions.add(ActionItem(
        type: 'desktop_audio',
        title: S.of(context).bottomInputTooltipAudio,
        icon: const Icon(Icons.mic, size: 18, color: Color(0xFF232832)),
        onTap: _onDesktopAudioActionTap));
    actions.add(ActionItem(
        type: 'desktop_video',
        title: S.of(context).bottomInputTooltipVideo,
        icon: CommonSvgPicture.asset(
          'images/send_video.svg',
          package: kPackage,
          width: 18,
          height: 18,
          colorFilter:
              const ColorFilter.mode(Color(0xFF232832), BlendMode.srcIn),
        ),
        onTap: _onDesktopVideoActionTap));
    actions.add(ActionItem(
        type: 'user_card',
        title: S.of(context).bottomInputTooltipNamecard,
        icon: const Icon(Icons.person, size: 18, color: Color(0xFF232832)),
        onTap: _onUserCardActionTap));
    if (Global.enableMoneyFeatures &&
        widget.chatUIConfig?.enableMoneyChatActions == true &&
        MoneyChatFlow.canShowMoneyChatActions(
          widget.conversationType,
          widget.conversationId,
        )) {
      final isTeam = MoneyChatFlow.isTeamConversation(widget.conversationType);
      actions.addAll(
        MoneyChatActions.buildMoreActions(
          context: context,
          redPacketTitle: S.of(context).bottomInputTooltipRedPacket,
          transferTitle: S.of(context).bottomInputTooltipTransfer,
          luckyBagTitle: S.of(context).luckyBagAction,
          onSendRedPacket: MoneyChatFlow.onSendRedPacket,
          onSendTransfer: MoneyChatFlow.onSendTransfer,
          onSendLuckyBag: MoneyChatFlow.onSendLuckyBag,
          showLuckyBag: isTeam,
          desktopToolbar: true,
        ),
      );
    }
    final extraActions = widget.chatUIConfig?.moreActions;
    if (extraActions != null && extraActions.isNotEmpty) {
      actions.addAll(extraActions);
    }
    final bool historyEnabled =
        widget.chatUIConfig?.onDesktopHistoryTap != null;
    actions.add(ActionItem(
        type: 'history',
        title: S.of(context).teamMessageHistory,
        icon: const Icon(Icons.history, size: 18, color: Color(0xFF232832)),
        onTap: historyEnabled ? _onHistoryActionTap : null,
        enable: historyEnabled));
    actions.add(ActionItem(
        type: _kDesktopMessageTimeAction,
        title: S.of(context).bottomInputTooltipMessageTime,
        icon: const SizedBox.shrink(),
        onTap: _onDesktopToggleMessageTimeTap));
    final bool isTeamConversation =
        widget.conversationType == NIMConversationType.team ||
            widget.conversationType == NIMConversationType.superTeam;
    final isWindowsOrMac = defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS;
    if (isWindowsOrMac) {
      if (isTeamConversation) {
        actions.add(ActionItem(
            type: _kDesktopAccountTypeAction,
            title: S.of(context).bottomInputToggleAccountType,
            icon: const SizedBox.shrink(),
            onTap: _onDesktopToggleAccountTypeTap));
      }
      actions.add(ActionItem(
          type: _kDesktopDeviceInfoAction,
          title: S.of(context).bottomInputToggleDeviceInfo,
          icon: const SizedBox.shrink(),
          onTap: _onDesktopToggleDeviceInfoTap));
    }
    return actions;
  }

  Widget? _buildDesktopQuickReplyEdgeToggleButton() {
    if (widget.onDesktopQuickReplyVisibilityChange == null) {
      return null;
    }
    final bool visible = widget.desktopQuickReplyVisible;
    final VoidCallback onTap = () {
      widget.onDesktopQuickReplyVisibilityChange!(!visible);
      if (!visible && mounted) {
        _focusNode.requestFocus();
      }
    };
    final String iconAsset = visible
        ? 'images/ic_quick_reply_close.svg'
        : 'images/ic_quick_reply_open.svg';
    final Color iconColor =
        visible ? const Color(0xFF337EFF) : const Color(0xFF656A72);
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: _kDesktopToolbarButtonSize,
          height: _kDesktopToolbarButtonSize,
          alignment: Alignment.center,
          child: CommonSvgPicture.asset(
            iconAsset,
            package: kPackage,
            width: 18,
            height: 18,
            colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
          ),
        ),
      ),
    );
  }

  Widget _buildEmojiPanel({bool showSendButton = false, bool compact = false}) {
    return EmojiPanel(
      onEmojiSelected: _handleEmojiSelected,
      onEmojiDelete: _handleEmojiDelete,
      onEmojiSendClick: _handleEmojiSend,
      onStickerSelected: _handleStickerSelected,
      showSendButton: showSendButton,
      compact: compact,
    );
  }

  void _toggleMobileAttachmentMenu() {
    if (_mobileAttachmentVisible) {
      _hideMobileAttachmentMenu();
      return;
    }
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    if (mute) {
      return;
    }
    _focusNode.unfocus();
    _showMobileAttachmentMenu(() {
      _hideMobileAttachmentMenu();
      unawaited(_openAlbumPicker());
    });
  }

  void _showMobileAttachmentMenu(VoidCallback onAlbumTap) {
    final overlayState = Overlay.of(context);
    _mobileAttachmentOverlay?.remove();
    _mobileAttachmentOverlay = OverlayEntry(builder: (context) {
      final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
      // 输入栏高度 + 上下内边距，使弹出层在输入框上方居中
      const inputBarBottomOffset = 52.0;
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _hideMobileAttachmentMenu,
              child: const SizedBox(),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: bottomInset + inputBarBottomOffset,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: _buildMobileAttachmentMenu(onAlbumTap),
            ),
          ),
        ],
      );
    });
    overlayState.insert(_mobileAttachmentOverlay!);
    if (mounted) {
      setState(() {
        _mobileAttachmentVisible = true;
      });
    } else {
      _mobileAttachmentVisible = true;
    }
  }

  void _hideMobileAttachmentMenu({bool notifyState = true}) {
    if (_mobileAttachmentOverlay != null) {
      _mobileAttachmentOverlay!.remove();
      _mobileAttachmentOverlay = null;
    }
    if (_mobileAttachmentVisible) {
      if (mounted && notifyState) {
        setState(() {
          _mobileAttachmentVisible = false;
        });
      } else {
        _mobileAttachmentVisible = false;
      }
    }
  }

  Widget _buildMobileAttachmentMenuItem({
    required VoidCallback onTap,
    required Widget icon,
    required String label,
    required Color primary,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: primary.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: icon,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xff333333),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileAttachmentMenu(VoidCallback onAlbumTap) {
    final Color primary = Theme.of(context).primaryColor;
    final enableMoney = Global.enableMoneyFeatures &&
        (widget.chatUIConfig?.enableMoneyChatActions ??
            ChatKitClient.instance.chatUIConfig.enableMoneyChatActions);

    final items = <Widget>[
      _buildMobileAttachmentMenuItem(
        onTap: onAlbumTap,
        icon: Icon(Icons.photo_library_outlined, size: 24, color: primary),
        label: S.of(context).bottomInputAttachmentAlbum,
        primary: primary,
      ),
      _buildMobileAttachmentMenuItem(
        onTap: () {
          _hideMobileAttachmentMenu();
          _onUserCardActionTap(
              context, widget.conversationId, widget.conversationType);
        },
        icon: Icon(Icons.person, size: 24, color: primary),
        label: S.of(context).bottomInputTooltipNamecard,
        primary: primary,
      ),
    ];

    if (enableMoney &&
        MoneyChatFlow.canShowMoneyChatActions(
          widget.conversationType,
          widget.conversationId,
        )) {
      final isTeam = MoneyChatFlow.isTeamConversation(widget.conversationType);
      final moneyActions = MoneyChatActions.buildMoreActions(
        context: context,
        redPacketTitle: S.of(context).bottomInputTooltipRedPacket,
        transferTitle: S.of(context).bottomInputTooltipTransfer,
        luckyBagTitle: S.of(context).luckyBagAction,
        onSendRedPacket: MoneyChatFlow.onSendRedPacket,
        onSendTransfer: MoneyChatFlow.onSendTransfer,
        onSendLuckyBag: MoneyChatFlow.onSendLuckyBag,
        showLuckyBag: isTeam,
      );
      for (final action in moneyActions) {
        items.add(
          _buildMobileAttachmentMenuItem(
            onTap: () {
              _hideMobileAttachmentMenu();
              final onTap = action.onTap;
              if (onTap != null) {
                unawaited(
                  onTap(context, widget.conversationId, widget.conversationType),
                );
              }
            },
            icon: SizedBox(width: 24, height: 24, child: action.icon),
            label: action.title ?? '',
            primary: primary,
          ),
        );
      }
    }

    // 最多展示 4 个入口宽，超出左右滑动（相册/名片/红包/转账/福袋）
    const double itemWidth = 56;
    const double itemGap = 24;
    const double horizontalPadding = 18;
    const int maxVisibleItems = 4;
    final maxBubbleWidth = horizontalPadding * 2 +
        itemWidth * maxVisibleItems +
        itemGap * (maxVisibleItems - 1);

    return Material(
      color: Colors.transparent,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxBubbleWidth),
        padding: const EdgeInsets.symmetric(
            vertical: 16, horizontal: horizontalPadding),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xffe6e8ec)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A000000),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: itemGap),
                SizedBox(
                  width: itemWidth,
                  child: items[i],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  ActionItem? _resolveMobileLocationAction() {
    final actions = NimPluginCoreKit().itemPool.getMoreActions();
    for (final action in actions) {
      if (action.type == ActionConstants.location &&
          action.enable?.call(widget.conversationType) != false) {
        return ActionItem(
          type: action.type,
          icon: action.icon,
          title: action.title,
          onTap: action.onTap,
          permissions: action.permissions,
          deniedTip: action.deniedTip,
        );
      }
    }
    return null;
  }

  Future<void> _onMobileLocationActionTap() async {
    _hideMobileAttachmentMenu();
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    if (mute) {
      ChatToast.toast(S.of(context).chatTeamAllMute);
      return;
    }
    final action = _resolveMobileLocationAction();
    if (action == null || action.onTap == null || !action.enable) {
      ChatToast.toast(S.of(context).chatMessageNonsupport);
      return;
    }
    final granted = await requestActionPermissions(context, action);
    if (!granted || !mounted) {
      return;
    }
    action.onTap!.call(
      context,
      widget.conversationId,
      widget.conversationType,
      messageSender: (NIMMessage message) {
        _viewModel.sendMessage(message);
      },
    );
  }

  Future<void> _openAlbumPicker() async {
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    _focusNode.unfocus();
    _hideMobileAttachmentMenu();

    PermissionState permissionState;
    try {
      permissionState = await AssetPicker.permissionCheck(
        requestOption: PermissionRequestOption(
          androidPermission: const AndroidPermission(
            type: RequestType.common,
            mediaLocation: false,
          ),
        ),
      );

      if (permissionState != PermissionState.authorized &&
          permissionState != PermissionState.limited) {
        await PermissionDialogHelper.showPermissionDeniedDialog(
          context,
          message: S.of(context).chatPermissionSystemCheck,
        );
        return;
      }
    } catch (_) {
      await PermissionDialogHelper.showPermissionDeniedDialog(
        context,
        message: S.of(context).chatPermissionSystemCheck,
      );
      return;
    }

    await _warmUpAlbumPermissionIfNeeded(permissionState);

    List<AssetEntity>? result;
    try {
      result = await _pickChatAssets();
    } catch (_) {
      await PermissionDialogHelper.showPermissionDeniedDialog(
        context,
        message: S.of(context).chatPermissionSystemCheck,
      );
      return;
    }

    if (result == null || result.isEmpty) {
      return;
    }

    final pickedAssets = List<AssetEntity>.from(result);

    for (final asset in pickedAssets) {
      final file = await _loadAssetFile(
        asset,
        isOrigin: asset.type == AssetType.video,
      );
      if (file == null) {
        if (mounted) {
          ChatToast.toast(S.of(context).chatPermissionSystemCheck);
        }
        continue;
      }
      if (asset.type == AssetType.video) {
        final int size = await file.length();
        final int limit =
            (ChatKitClient.instance.chatUIConfig.maxVideoSize ?? 200) *
                1024 *
                1024;
        if (size > limit) {
          ChatToast.toast(
            S.of(context).chatMessageFileSizeOverLimit(
                '${ChatKitClient.instance.chatUIConfig.maxVideoSize ?? 200}'),
          );
          continue;
        }
        final int? allowance = _prepareSpeakIntervalAllowance();
        if (allowance == null) {
          return;
        }
        VideoPlayerController controller;
        if (Platform.isAndroid) {
          controller = VideoPlayerController.file(
            file,
            viewType: VideoViewType.platformView,
          );
        } else {
          controller = VideoPlayerController.file(file);
        }
        try {
          await controller.initialize();
          final videoSize = controller.value.size;
          _viewModel.sendVideoMessage(
            file.path,
            asset.title,
            asset.duration * 1000,
            videoSize.width.isFinite ? videoSize.width.toInt() : asset.width,
            videoSize.height.isFinite ? videoSize.height.toInt() : asset.height,
          );
        } finally {
          await controller.dispose();
        }
        if (allowance > 0) {
          _startSpeakIntervalCountdown(allowance);
          return;
        }
      } else {
        try {
          final bool needCompatibilityTranscode =
              _shouldForceJpegForCompatibility(file.path);
          final File fileToSend = needCompatibilityTranscode
              ? await _prepareCompressedImageForSend(file)
              : file;
          int width = asset.width;
          int height = asset.height;
          if (needCompatibilityTranscode) {
            final bytes = await fileToSend.readAsBytes();
            final uiImage = await _decodeUiImage(bytes);
            width = uiImage.width;
            height = uiImage.height;
          }
          String? imageType;
          final extIndex = fileToSend.path.lastIndexOf('.');
          if (extIndex >= 0 && extIndex < fileToSend.path.length - 1) {
            imageType = fileToSend.path.substring(extIndex + 1).toLowerCase();
          }
          final int? allowance = _prepareSpeakIntervalAllowance();
          if (allowance == null) {
            return;
          }
          _viewModel.sendImageMessage(
            fileToSend.path,
            _fileNameFromPath(fileToSend.path),
            width,
            height,
            imageType: imageType,
          );
          if (allowance > 0) {
            _startSpeakIntervalCountdown(allowance);
            return;
          }
        } catch (_) {
          if (mounted) {
            ChatToast.toast(S.of(context).chatMessageNonsupport);
          }
          continue;
        }
      }
    }
  }

  Future<void> _warmUpAlbumPermissionIfNeeded(
      PermissionState permissionState) async {
    if (!Platform.isIOS) {
      return;
    }
    if (permissionState != PermissionState.authorized &&
        permissionState != PermissionState.limited) {
      return;
    }
    try {
      final status = await Permission.photos.status;
      if (!status.isGranted && !status.isLimited) {
        await Permission.photos.request();
      }
    } catch (_) {
      // ignore warm-up failures
    }
    await Future.delayed(const Duration(milliseconds: 120));
  }

  Future<List<AssetEntity>?> _pickChatAssets() {
    return AssetPicker.pickAssets(
      context,
      pickerConfig: AssetPickerConfig(
        requestType: RequestType.common,
        maxAssets: 9,
        shouldRevertGrid: false,
        limitedPermissionOverlayPredicate: (state) => false,
        specialPickerType: SpecialPickerType.wechatMoment,
      ),
    );
  }

  Future<File?> _loadAssetFile(AssetEntity asset,
      {bool isOrigin = false}) async {
    try {
      final file = await asset.loadFile(isOrigin: isOrigin);
      if (file != null) {
        return file;
      }
    } on PlatformException catch (e) {
      if (kDebugMode) {
        debugPrint('asset loadFile failed: $e');
      }
    } catch (_) {}

    try {
      return await asset.originFile;
    } on PlatformException catch (e) {
      if (kDebugMode) {
        debugPrint('asset originFile failed: $e');
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> _ensureCameraPermission(BuildContext context,
      {bool includeMicrophone = false}) async {
    final permissions = <Permission>[Permission.camera];
    if (includeMicrophone) {
      permissions.add(Permission.microphone);
    }
    final statuses = await permissions.request();
    final granted = statuses.values.every((status) => status.isGranted);
    if (!granted) {
      await PermissionDialogHelper.showPermissionDeniedDialog(
        context,
        message: S.of(context).chatPermissionSystemCheck,
      );
    }
    return granted;
  }

  Future<void> _capturePhotoFromCamera() async {
    try {
      final XFile? photo = await _cameraPicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (photo == null) {
        return;
      }
      final file = File(photo.path);
      if (!file.existsSync()) {
        return;
      }
      final bool needCompatibilityTranscode =
          _shouldForceJpegForCompatibility(file.path);
      final File fileToSend = needCompatibilityTranscode
          ? await _prepareCompressedImageForSend(file)
          : file;
      final bytes = await fileToSend.readAsBytes();
      final uiImage = await _decodeUiImage(bytes);
      final fileName = _fileNameFromPath(fileToSend.path);
      final imageType = _imageExtensionFromPath(fileToSend.path);
      final int? allowance = _prepareSpeakIntervalAllowance();
      if (allowance == null) {
        return;
      }
      _viewModel.sendImageMessage(
        fileToSend.path,
        fileName,
        uiImage.width,
        uiImage.height,
        imageType: imageType,
      );
      if (allowance > 0) {
        _startSpeakIntervalCountdown(allowance);
      }
    } catch (_) {
      ChatToast.toast(S.of(context).chatMessageNonsupport);
    }
  }

  Future<void> _captureVideoFromCamera() async {
    try {
      final XFile? video =
          await _cameraPicker.pickVideo(source: ImageSource.camera);
      if (video == null) {
        return;
      }
      final file = File(video.path);
      if (!file.existsSync()) {
        return;
      }
      final int limit =
          (ChatKitClient.instance.chatUIConfig.maxVideoSize ?? 200) *
              1024 *
              1024;
      final int fileSize = await file.length();
      if (fileSize > limit) {
        ChatToast.toast(
          S.of(context).chatMessageFileSizeOverLimit(
              '${ChatKitClient.instance.chatUIConfig.maxVideoSize ?? 200}'),
        );
        return;
      }
      VideoPlayerController controller;
      if (Platform.isAndroid) {
        controller = VideoPlayerController.file(file,
            viewType: VideoViewType.platformView);
      } else {
        controller = VideoPlayerController.file(file);
      }
      try {
        await controller.initialize();
        final videoSize = controller.value.size;
        final int? allowance = _prepareSpeakIntervalAllowance();
        if (allowance == null) {
          return;
        }
        _viewModel.sendVideoMessage(
          video.path,
          _fileNameFromPath(video.path),
          controller.value.duration.inMilliseconds,
          videoSize.width.isFinite ? videoSize.width.toInt() : 0,
          videoSize.height.isFinite ? videoSize.height.toInt() : 0,
        );
        if (allowance > 0) {
          _startSpeakIntervalCountdown(allowance);
        }
      } finally {
        await controller.dispose();
      }
    } catch (_) {
      ChatToast.toast(S.of(context).chatMessageNonsupport);
    }
  }

  void _updateSendButtonVisibility() {
    final bool shouldShow = inputController.text.trim().isNotEmpty;
    if (shouldShow == _showSendButton) {
      return;
    }
    _showSendButton = shouldShow;
    if (shouldShow) {
      _sendButtonController.forward();
    } else {
      _sendButtonController.reverse();
    }
  }

  void _scheduleInputStateRebuild() {
    if (!mounted || _inputStateRebuildScheduled) {
      return;
    }
    _inputStateRebuildScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _inputStateRebuildScheduled = false;
      if (!mounted) {
        return;
      }
      setState(() {});
    });
  }

  void _handleMuteStateTransition(bool isMuted) {
    if (_lastMuteState == isMuted) {
      return;
    }
    _lastMuteState = isMuted;
    if (!isMuted) {
      return;
    }
    _isExpanded = false;
    _currentType = ActionConstants.none;
    if (_muteCleanupScheduled) {
      return;
    }
    _muteCleanupScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _muteCleanupScheduled = false;
      if (!mounted || !mute) {
        return;
      }
      if (titleController.text.isNotEmpty) {
        titleController.clear();
      }
      if (inputController.text.isNotEmpty) {
        inputController.clear();
      }
      inputText = '';
    });
  }

  Widget _buildMobileComposer({
    required String? hint,
    required double? inputHeight,
    required bool useExpandedField,
    required bool useFixedHeight,
    required int? computedMinLines,
    required int? computedMaxLines,
    required bool forceNewlineAction,
    ActionItem? emojiAction,
    ActionItem? moreAction,
    ActionItem? imageAction,
    ActionItem? voiceAction,
  }) {
    final List<Widget> children = [];

    if (moreAction != null) {
      final bool enabled = !mute && !_isTextOnlyRestricted();
      Widget plusButton = _buildMobileActionIcon(
        icon: Icons.add_circle_outline_rounded,
        onTap: enabled ? _toggleMobileAttachmentMenu : null,
        color: _mobileAttachmentVisible ? Theme.of(context).primaryColor : null,
      );
      children.add(plusButton);
      children.add(const SizedBox(width: 6));
    }

    if (imageAction != null) {
      final bool enabled = imageAction.enable && !mute;
      children.add(_buildMobileActionIcon(
        icon: Icons.camera_alt_outlined,
        onTap: enabled
            ? () {
                _hideMobileAttachmentMenu();
                unawaited(_triggerAction(imageAction));
              }
            : null,
      ));
      children.add(const SizedBox(width: 6));
    }

    Widget textField = ExtendedTextField(
      controller: inputController,
      scrollController: _scrollController,
      specialTextSpanBuilder: NeSpecialTextSpanBuilder(),
      focusNode: _focusNode,
      onTap: () => _hideMobileAttachmentMenu(),
      decoration: InputDecoration(
        border: InputBorder.none,
        isDense: true,
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xffb3b7bc), fontSize: 16),
        enabled: !mute,
      ),
      style: const TextStyle(color: CommonColors.color_333333, fontSize: 16),
      textInputAction: TextInputAction.newline,
      keyboardType: TextInputType.multiline,
      expands: useExpandedField,
      minLines: useExpandedField ? null : computedMinLines,
      maxLines: computedMaxLines,
      scrollPhysics: useFixedHeight ? const ClampingScrollPhysics() : null,
      onChanged: (value) {
        _handleAitText();
        _translatePanel.currentState?.onInputTextChange();
      },
      onEditingComplete: forceNewlineAction ? null : _sendTextMessage,
      enabled: !mute,
    );
    textField = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: _kMobileInputMinHeight,
        maxHeight: inputHeight ?? double.infinity,
      ),
      child: textField,
    );

    final Color fieldColor = mute ? const Color(0xffe3e4e4) : Colors.white;

    children.add(
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 12),
          decoration: BoxDecoration(
            color: fieldColor,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: const Color(0xffdfe2e5)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: textField),
              if (emojiAction != null) _buildEmojiToggleButton(emojiAction),
            ],
          ),
        ),
      ),
    );

    children.add(const SizedBox(width: 8));
    children.add(_buildSendOrMicButton(voiceAction));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: children,
    );
  }

  Widget _buildMobileActionIcon({
    required IconData icon,
    VoidCallback? onTap,
    Color? color,
  }) {
    final Color iconColor = color ??
        (onTap == null ? const Color(0xffc7cad1) : const Color(0xff656a72));
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.hardEdge,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            color: iconColor,
            size: 24,
          ),
        ),
      ),
    );
  }

  Widget _buildEmojiToggleButton(ActionItem emojiAction) {
    final bool active = _currentType == ActionConstants.emoji;
    final IconData iconData =
        active ? Icons.keyboard_alt_outlined : Icons.emoji_emotions_outlined;
    final bool enabled = emojiAction.enable && !mute;
    final Color iconColor = !enabled
        ? const Color(0xffc7cad1)
        : active
            ? Theme.of(context).primaryColor
            : const Color(0xff656a72);
    return GestureDetector(
      onTap: enabled ? () => unawaited(_triggerAction(emojiAction)) : null,
      child: Padding(
        padding: const EdgeInsets.only(left: 8, bottom: 7),
        child: Icon(iconData, color: iconColor, size: 22),
      ),
    );
  }

  Widget _buildSendOrMicButton(ActionItem? voiceAction) {
    return AnimatedBuilder(
      animation: _sendButtonController,
      builder: (context, child) {
        final bool canSend = !mute && _showSendButton;
        return Transform.rotate(
          angle: _sendButtonController.value * pi,
          child: canSend ? _buildSendButton() : _buildMicButton(voiceAction),
        );
      },
    );
  }

  Widget _buildSendButton() {
    return GestureDetector(
      onTap: () {
        if (!mute) {
          _sendTextMessage();
        }
      },
      child: Container(
        height: _kMobileActionButtonSize,
        width: _kMobileActionButtonSize,
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor,
          borderRadius: BorderRadius.circular(_kMobileActionButtonSize / 2),
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.arrow_downward,
          size: 20,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildMicButton(ActionItem? voiceAction) {
    final bool enabled = voiceAction != null && !mute;
    final bool recordingPanelVisible = _currentType == ActionConstants.record;
    final Color backgroundColor =
        recordingPanelVisible ? Theme.of(context).primaryColor : Colors.white;
    final Color borderColor = recordingPanelVisible
        ? Theme.of(context).primaryColor
        : const Color(0xffdfe2e5);
    final Color micIconColor = enabled
        ? (recordingPanelVisible ? Colors.white : const Color(0xff656a72))
        : const Color(0xffb4b8bf);
    final Widget mic = Container(
      height: _kMobileActionButtonSize,
      width: _kMobileActionButtonSize,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_kMobileActionButtonSize / 2),
        color: backgroundColor,
        border: Border.all(color: borderColor),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.mic,
        size: 20,
        color: micIconColor,
      ),
    );
    if (!enabled) {
      return mic;
    }
    return Tooltip(
      message: S.of(context).chatMessageVoiceIn,
      child: GestureDetector(
        onTap: () => unawaited(_triggerAction(voiceAction)),
        child: mic,
      ),
    );
  }

  Future<ui.Image> _decodeUiImage(Uint8List bytes) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromList(bytes, (ui.Image image) {
      completer.complete(image);
    });
    return completer.future;
  }

  void _handleRawKeyEvent(RawKeyEvent event) {
    if (!_isDesktopPlatform) {
      return;
    }
    if (!_focusNode.hasFocus) {
      return;
    }
    if (event is! RawKeyDownEvent || event.repeat) {
      return;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        _desktopMentionOverlay != null) {
      _finishDesktopMentionSelection();
      return;
    }
    final bool isCtrlV =
        event.isControlPressed && event.logicalKey == LogicalKeyboardKey.keyV;
    final bool isMetaV =
        event.isMetaPressed && event.logicalKey == LogicalKeyboardKey.keyV;
    if (isCtrlV || isMetaV) {
      unawaited(_handleDesktopPaste());
    }
  }

  Future<void> _handleDesktopPaste() async {
    if (_isHandlingPaste) {
      return;
    }
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    if (mute) {
      ChatToast.toast(S.of(context).chatTeamAllMute);
      return;
    }
    _isHandlingPaste = true;
    try {
      final imageBytes = await Pasteboard.image;
      if (imageBytes != null && imageBytes.isNotEmpty) {
        final sent = await _sendClipboardImageBytes(imageBytes);
        if (sent) {
          return;
        }
      }
      final filePaths = await Pasteboard.files();
      if (filePaths.isNotEmpty) {
        bool sent = false;
        for (final path in filePaths) {
          if (!_isImageFilePath(path)) {
            continue;
          }
          final file = File(path);
          if (!file.existsSync()) {
            continue;
          }
          try {
            final sentCurrent = await _sendClipboardImageFile(file);
            sent = sent || sentCurrent;
          } catch (_) {
            // Ignore individual file failures
          }
        }
        if (sent) {
          return;
        }
      }
    } catch (_) {
      ChatToast.toast(S.of(context).chatMessageNonsupport);
    } finally {
      _isHandlingPaste = false;
    }
  }

  Future<bool> _sendClipboardImageBytes(Uint8List bytes) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final separator = Platform.pathSeparator;
      final fileName =
          'paste_image_${DateTime.now().millisecondsSinceEpoch}.png';
      final filePath = '${tempDir.path}$separator$fileName';
      final file = File(filePath);
      await file.writeAsBytes(bytes, flush: true);
      final uiImage = await _decodeUiImage(bytes);
      final confirmed = await _showDesktopPastePreviewDialog(
        bytes: bytes,
        width: uiImage.width,
        height: uiImage.height,
      );
      if (!confirmed) {
        unawaited(file.delete());
        return false;
      }
      final int? allowance = _prepareSpeakIntervalAllowance();
      if (allowance == null) {
        unawaited(file.delete());
        return false;
      }
      _viewModel.sendImageMessage(
        file.path,
        fileName,
        uiImage.width,
        uiImage.height,
        imageType: 'png',
      );
      if (allowance > 0) {
        _startSpeakIntervalCountdown(allowance);
      }
      return true;
    } catch (_) {
      ChatToast.toast(S.of(context).chatMessageNonsupport);
      return false;
    }
  }

  Future<bool> _sendClipboardImageFile(File file) async {
    try {
      final fileToSend = await _prepareCompressedImageForSend(file);
      final bytes = await fileToSend.readAsBytes();
      final uiImage = await _decodeUiImage(bytes);
      final confirmed = await _showDesktopPastePreviewDialog(
        bytes: bytes,
        width: uiImage.width,
        height: uiImage.height,
      );
      if (!confirmed) {
        return false;
      }
      final fileName = _fileNameFromPath(fileToSend.path);
      final imageType = _imageExtensionFromPath(fileToSend.path);
      final int? allowance = _prepareSpeakIntervalAllowance();
      if (allowance == null) {
        return false;
      }
      _viewModel.sendImageMessage(
        fileToSend.path,
        fileName,
        uiImage.width,
        uiImage.height,
        imageType: imageType,
      );
      if (allowance > 0) {
        _startSpeakIntervalCountdown(allowance);
      }
      return true;
    } catch (_) {
      ChatToast.toast(S.of(context).chatMessageNonsupport);
      return false;
    }
  }

  Widget _wrapDesktopSendShortcut(BuildContext dialogContext, Widget child) {
    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              Navigator.of(dialogContext).pop(true);
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: child,
        ),
      ),
    );
  }

  Future<bool> _showDesktopPastePreviewDialog({
    required Uint8List bytes,
    required int width,
    required int height,
  }) async {
    if (!mounted) {
      return false;
    }
    final title = _buildDesktopPasteDialogTitle();
    final theme = Theme.of(context);
    final cancelText = S.of(context).messageCancel;
    final sendText = S.of(context).chatMessageSendAction;
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            final viewSize = MediaQuery.sizeOf(dialogContext);
            final horizontalInset =
                min(160.0, max(16.0, viewSize.width * 0.12));
            final verticalInset = min(120.0, max(12.0, viewSize.height * 0.06));
            final dialogMaxHeight =
                max(220.0, viewSize.height - verticalInset * 2);
            return _wrapDesktopSendShortcut(
              dialogContext,
              Dialog(
                insetPadding: EdgeInsets.symmetric(
                  horizontal: horizontalInset,
                  vertical: verticalInset,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 460,
                    maxHeight: dialogMaxHeight,
                  ),
                  child: LayoutBuilder(builder: (context, constraints) {
                    final imageMaxHeight =
                        min(360.0, max(120.0, constraints.maxHeight - 190));
                    return SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF111927),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  splashRadius: 18,
                                  icon: const Icon(
                                    Icons.close,
                                    size: 18,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(false),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              constraints: BoxConstraints(
                                minHeight: 120,
                                maxHeight: imageMaxHeight,
                              ),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F6FA),
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: const Color(0xFFE5E7EB)),
                              ),
                              child: Center(
                                child: AspectRatio(
                                  aspectRatio:
                                      _normalizedImageRatio(width, height),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.memory(
                                      bytes,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(false),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                    ),
                                    child: Text(cancelText),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(true),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: theme.primaryColor,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                    ),
                                    child: Text(sendText),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            );
          },
        ) ??
        false;
  }

  Future<bool> _showDesktopVideoSendConfirmDialog({
    required String fileName,
  }) async {
    if (!mounted) {
      return false;
    }
    final title = _buildDesktopPasteDialogTitle();
    final theme = Theme.of(context);
    final cancelText = S.of(context).messageCancel;
    final sendText = S.of(context).chatMessageSendAction;
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            final viewSize = MediaQuery.sizeOf(dialogContext);
            final horizontalInset =
                min(160.0, max(16.0, viewSize.width * 0.12));
            final verticalInset = min(120.0, max(12.0, viewSize.height * 0.06));
            final dialogMaxHeight =
                max(220.0, viewSize.height - verticalInset * 2);
            return _wrapDesktopSendShortcut(
              dialogContext,
              Dialog(
                insetPadding: EdgeInsets.symmetric(
                  horizontal: horizontalInset,
                  vertical: verticalInset,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 460,
                    maxHeight: dialogMaxHeight,
                  ),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF111927),
                                  ),
                                ),
                              ),
                              IconButton(
                                splashRadius: 18,
                                icon: const Icon(
                                  Icons.close,
                                  size: 18,
                                  color: Color(0xFF9CA3AF),
                                ),
                                onPressed: () =>
                                    Navigator.of(dialogContext).pop(false),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F6FA),
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFFE5E7EB)),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.videocam_outlined,
                                  size: 20,
                                  color: theme.primaryColor,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    fileName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF111927),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(false),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                  child: Text(cancelText),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton(
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(true),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: theme.primaryColor,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                  child: Text(sendText),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ) ??
        false;
  }

  Future<bool> _showDesktopAudioSendConfirmDialog({
    required String filePath,
    required String fileName,
    required int durationMs,
  }) async {
    if (!mounted) {
      return false;
    }
    final title = _buildDesktopPasteDialogTitle();
    final theme = Theme.of(context);
    final cancelText = S.of(context).messageCancel;
    final sendText = S.of(context).chatMessageSendAction;
    final player = AudioPlayer();
    var isPlaying = false;
    var position = Duration.zero;
    var totalDuration = Duration(milliseconds: max(durationMs, 0));
    StreamSubscription<PlayerState>? stateSub;
    StreamSubscription<Duration>? positionSub;
    StreamSubscription<Duration>? durationSub;
    StateSetter? dialogSetState;

    try {
      return await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) {
              void refreshDialog() {
                final setState = dialogSetState;
                if (setState == null || !dialogContext.mounted) {
                  return;
                }
                setState(() {});
              }

              stateSub ??= player.onPlayerStateChanged.listen((state) {
                isPlaying = state == PlayerState.playing;
                refreshDialog();
              });
              positionSub ??= player.onPositionChanged.listen((nextPosition) {
                position = nextPosition;
                refreshDialog();
              });
              durationSub ??= player.onDurationChanged.listen((nextDuration) {
                if (nextDuration > Duration.zero) {
                  totalDuration = nextDuration;
                }
                refreshDialog();
              });

              return _wrapDesktopSendShortcut(
                dialogContext,
                StatefulBuilder(
                  builder: (context, setState) {
                    dialogSetState = setState;
                    final viewSize = MediaQuery.sizeOf(dialogContext);
                    final horizontalInset =
                        min(160.0, max(16.0, viewSize.width * 0.12));
                    final verticalInset =
                        min(120.0, max(12.0, viewSize.height * 0.06));
                    final dialogMaxHeight =
                        max(220.0, viewSize.height - verticalInset * 2);
                    final canPreview = totalDuration > Duration.zero;
                    final maxMs = max(1, totalDuration.inMilliseconds);
                    final clampedPositionMs =
                        min(position.inMilliseconds, maxMs);

                    return Dialog(
                      insetPadding: EdgeInsets.symmetric(
                        horizontal: horizontalInset,
                        vertical: verticalInset,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: 460,
                          maxHeight: dialogMaxHeight,
                        ),
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        title,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF111927),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      splashRadius: 18,
                                      icon: const Icon(
                                        Icons.close,
                                        size: 18,
                                        color: Color(0xFF9CA3AF),
                                      ),
                                      onPressed: () =>
                                          Navigator.of(dialogContext)
                                              .pop(false),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F6FA),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFFE5E7EB)),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.graphic_eq,
                                        size: 20,
                                        color: theme.primaryColor,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          fileName,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            color: Color(0xFF111927),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: const Color(0xFFE5E7EB)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          IconButton(
                                            onPressed: !canPreview
                                                ? null
                                                : () async {
                                                    if (isPlaying) {
                                                      await player.pause();
                                                      return;
                                                    }
                                                    try {
                                                      if (position >
                                                              Duration.zero &&
                                                          position <
                                                              totalDuration) {
                                                        await player.resume();
                                                      } else {
                                                        await player.play(
                                                          DeviceFileSource(
                                                              filePath),
                                                        );
                                                      }
                                                    } catch (_) {
                                                      await player.play(
                                                        DeviceFileSource(
                                                            filePath),
                                                      );
                                                    }
                                                  },
                                            icon: Icon(
                                              isPlaying
                                                  ? Icons.pause_circle_filled
                                                  : Icons.play_circle_fill,
                                              size: 30,
                                              color: canPreview
                                                  ? theme.primaryColor
                                                  : const Color(0xFFB6BCC8),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              '${_formatDuration(position)} / ${_formatDuration(totalDuration)}',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xFF4B5563),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          minHeight: 6,
                                          value: clampedPositionMs / maxMs,
                                          backgroundColor:
                                              const Color(0xFFE5E7EB),
                                          color: theme.primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () =>
                                            Navigator.of(dialogContext)
                                                .pop(false),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                        ),
                                        child: Text(cancelText),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: () =>
                                            Navigator.of(dialogContext)
                                                .pop(true),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: theme.primaryColor,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                        ),
                                        child: Text(sendText),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ) ??
          false;
    } finally {
      await player.stop();
      await stateSub?.cancel();
      await positionSub?.cancel();
      await durationSub?.cancel();
      await player.dispose();
    }
  }

  String _formatDuration(Duration value) {
    final totalSeconds = max(0, value.inSeconds);
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final hh = hours.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }
    return '$mm:$ss';
  }

  String _buildDesktopPasteDialogTitle() {
    final prefix = S.of(context).messageForwardTo;
    final chatName = _viewModel.chatTitle.trim();
    if (chatName.isEmpty) {
      return prefix;
    }
    return '$prefix $chatName';
  }

  double _normalizedImageRatio(int width, int height) {
    if (width <= 0 || height <= 0) {
      return 1;
    }
    final ratio = width / height;
    return ratio.clamp(0.6, 1.6).toDouble();
  }

  bool _isImageFilePath(String path) {
    final lower = path.toLowerCase();
    const suffixes = ['.png', '.jpg', '.jpeg', '.bmp', '.gif', '.webp'];
    return suffixes.any((suffix) => lower.endsWith(suffix));
  }

  String _imageExtensionFromPath(String path) {
    final lower = path.toLowerCase();
    final dotIndex = lower.lastIndexOf('.');
    if (dotIndex >= 0 && dotIndex < lower.length - 1) {
      return lower.substring(dotIndex + 1);
    }
    return 'png';
  }

  String _fileNameFromPath(String path) {
    final normalized = path.replaceAll('\\', '/');
    final segments = normalized.split('/');
    if (segments.isNotEmpty && segments.last.isNotEmpty) {
      return segments.last;
    }
    final ext = _imageExtensionFromPath(path);
    return 'image_${DateTime.now().millisecondsSinceEpoch}.$ext';
  }

  bool _shouldForceJpegForCompatibility(String path) {
    final lower = path.toLowerCase();
    const forceJpegSuffixes = [
      '.webp',
      '.heic',
      '.heif',
      '.avif',
      '.tif',
      '.tiff',
    ];
    return forceJpegSuffixes.any((suffix) => lower.endsWith(suffix));
  }

  Future<File> _prepareCompressedImageForSend(File sourceFile) async {
    final originalBytes = await sourceFile.length();
    final sourceBytes = await sourceFile.readAsBytes();
    final originalImage = img.decodeImage(sourceBytes);
    final forceCompatibilityTranscode =
        _shouldForceJpegForCompatibility(sourceFile.path);
    final compressedPath = await _compressImageToJpeg(
      sourceFile.path,
      minWidth: originalImage?.width,
      minHeight: originalImage?.height,
    );
    if (compressedPath == null || compressedPath.isEmpty) {
      print(
          '[ImageCompress] before=${_formatFileSize(originalBytes)}, after=${_formatFileSize(originalBytes)} use=source (compress failed)');
      return sourceFile;
    }
    final compressedFile = File(compressedPath);
    if (!compressedFile.existsSync()) {
      print(
          '[ImageCompress] before=${_formatFileSize(originalBytes)}, after=${_formatFileSize(originalBytes)} use=source (compressed file missing)');
      return sourceFile;
    }
    if (forceCompatibilityTranscode) {
      final compressedBytes = await compressedFile.length();
      print(
          '[ImageCompress] before=${_formatFileSize(originalBytes)}, after=${_formatFileSize(compressedBytes)} use=compressed (compat transcode)');
      return compressedFile;
    }
    final compressedBytes = await compressedFile.length();
    if (compressedBytes < originalBytes) {
      print(
          '[ImageCompress] before=${_formatFileSize(originalBytes)}, after=${_formatFileSize(compressedBytes)} use=compressed');
      return compressedFile;
    }
    print(
        '[ImageCompress] before=${_formatFileSize(originalBytes)}, after=${_formatFileSize(compressedBytes)} use=source (compressed not smaller)');
    try {
      await compressedFile.delete();
    } catch (_) {}
    return sourceFile;
  }

  String _formatFileSize(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(2)}MB(${bytes}B)';
  }

  Future<String?> _compressImageToJpeg(
    String sourcePath, {
    int? minWidth,
    int? minHeight,
  }) async {
    try {
      if (Platform.isWindows) {
        return _compressImageToJpegOnWindows(sourcePath);
      }
      final tempDir = await getTemporaryDirectory();
      final fileName = _fileNameFromPath(sourcePath);
      final dotIndex = fileName.lastIndexOf('.');
      final baseName =
          dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
      final targetPath =
          '${tempDir.path}/${baseName}_${DateTime.now().microsecondsSinceEpoch}.jpg';
      final result = await FlutterImageCompress.compressAndGetFile(
        sourcePath,
        targetPath,
        minWidth: minWidth ?? 0,
        minHeight: minHeight ?? 0,
        format: CompressFormat.jpeg,
        quality: 80,
        keepExif: true,
      );
      return result?.path;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _compressImageToJpegOnWindows(String sourcePath) async {
    try {
      final sourceBytes = await File(sourcePath).readAsBytes();
      final decoded = img.decodeImage(sourceBytes);
      if (decoded == null) {
        return null;
      }
      final oriented = img.bakeOrientation(decoded);
      final encoded = img.encodeJpg(oriented, quality: 80);
      final tempDir = await getTemporaryDirectory();
      final fileName = _fileNameFromPath(sourcePath);
      final dotIndex = fileName.lastIndexOf('.');
      final baseName =
          dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
      final targetPath =
          '${tempDir.path}/${baseName}_${DateTime.now().microsecondsSinceEpoch}.jpg';
      final targetFile = File(targetPath);
      await targetFile.writeAsBytes(encoded, flush: true);
      return targetFile.path;
    } catch (_) {
      return null;
    }
  }

  // ignore: unused_element
  Future<void> _onDesktopFileActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) async {
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    final _ = messageSender;
    _focusNode.unfocus();
    if (!_acquireDesktopMediaPicker()) {
      return;
    }
    try {
      final FilePickerResult? result =
          await FilePicker.platform.pickFiles(allowMultiple: false);
      if (result == null || result.files.isEmpty) {
        return;
      }
      final overSize = ChatKitClient.instance.chatUIConfig.maxFileSize ?? 200;
      for (final file in result.files) {
        final path = file.path;
        if (path == null) {
          continue;
        }
        int size = file.size;
        if (size <= 0) {
          size = await File(path).length();
        }
        if (size > overSize * 1024 * 1024) {
          ChatToast.toast(
              S.of(context).chatMessageFileSizeOverLimit("$overSize"));
          continue;
        }
        final int? allowance = _prepareSpeakIntervalAllowance();
        if (allowance == null) {
          return;
        }
        _viewModel.sendFileMessage(path, file.name);
        if (allowance > 0) {
          _startSpeakIntervalCountdown(allowance);
          return;
        }
      }
    } finally {
      _releaseDesktopMediaPicker();
    }
  }

  Future<void> _onDesktopImageActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) async {
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    final _ = messageSender;
    _focusNode.unfocus();
    if (!_acquireDesktopMediaPicker()) {
      return;
    }
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.image,
      );
      if (result == null || result.files.isEmpty) {
        return;
      }
      for (final file in result.files) {
        final path = file.path;
        if (path == null) {
          continue;
        }
        final imageFile = File(path);
        if (!imageFile.existsSync()) {
          continue;
        }
        try {
          final fileToSend = await _prepareCompressedImageForSend(imageFile);
          final bytes = await fileToSend.readAsBytes();
          final uiImage = await _decodeUiImage(bytes);
          final extIndex = fileToSend.path.lastIndexOf('.');
          final imageType = extIndex > -1
              ? fileToSend.path.substring(extIndex + 1).toLowerCase()
              : null;
          final int? allowance = _prepareSpeakIntervalAllowance();
          if (allowance == null) {
            return;
          }
          _viewModel.sendImageMessage(
            fileToSend.path,
            _fileNameFromPath(fileToSend.path),
            uiImage.width,
            uiImage.height,
            imageType: imageType,
          );
          if (allowance > 0) {
            _startSpeakIntervalCountdown(allowance);
            return;
          }
        } catch (_) {
          ChatToast.toast(S.of(context).chatMessageNonsupport);
        }
      }
    } finally {
      _releaseDesktopMediaPicker();
    }
  }

  Future<void> _onDesktopVideoActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) async {
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    final _ = messageSender;
    _focusNode.unfocus();
    if (!_acquireDesktopMediaPicker()) {
      return;
    }
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
        type: FileType.video,
      );
      if (result == null || result.files.isEmpty) {
        return;
      }
      final file = result.files.first;
      final path = file.path;
      if (path == null) {
        return;
      }
      final videoFile = File(path);
      if (!videoFile.existsSync()) {
        return;
      }
      final overSize = ChatKitClient.instance.chatUIConfig.maxVideoSize ?? 200;
      final fileSize = await videoFile.length();
      if (fileSize > overSize * 1024 * 1024) {
        ChatToast.toast(
            S.of(context).chatMessageFileSizeOverLimit("$overSize"));
        return;
      }
      final controller = VideoPlayerController.file(videoFile);
      try {
        await controller.initialize();
        final duration = controller.value.duration;
        final size = controller.value.size;
        final int? allowance = _prepareSpeakIntervalAllowance();
        if (allowance == null) {
          return;
        }
        _viewModel.sendVideoMessage(
          path,
          file.name,
          duration.inMilliseconds,
          size.width.isFinite ? size.width.toInt() : 0,
          size.height.isFinite ? size.height.toInt() : 0,
        );
        if (allowance > 0) {
          _startSpeakIntervalCountdown(allowance);
        }
      } catch (_) {
        ChatToast.toast(S.of(context).chatMessageNonsupport);
      } finally {
        await controller.dispose();
      }
    } finally {
      _releaseDesktopMediaPicker();
    }
  }

  Future<void> _onDesktopAudioActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) async {
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    final _ = messageSender;
    _focusNode.unfocus();
    if (!_acquireDesktopMediaPicker()) {
      return;
    }
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
        type: FileType.custom,
        allowedExtensions: const ['wav', 'amr', 'aac'],
      );
      if (result == null || result.files.isEmpty) {
        return;
      }
      final file = result.files.first;
      final path = file.path;
      if (path == null || !_isAudioFilePath(path)) {
        ChatToast.toast(S.of(context).chatMessageNonsupport);
        return;
      }
      final audioFile = File(path);
      if (!audioFile.existsSync()) {
        ChatToast.toast(S.of(context).chatMessageNonsupport);
        return;
      }
      final overSize = ChatKitClient.instance.chatUIConfig.maxFileSize ?? 200;
      int fileSize = file.size;
      if (fileSize <= 0) {
        fileSize = await audioFile.length();
      }
      if (fileSize > overSize * 1024 * 1024) {
        ChatToast.toast(
            S.of(context).chatMessageFileSizeOverLimit("$overSize"));
        return;
      }
      final int? durationMs = await _readAudioDurationInMilliseconds(audioFile);
      if (durationMs == null || durationMs <= 0) {
        ChatToast.toast(S.of(context).chatMessageNonsupport);
        return;
      }
      if (durationMs <= 1000) {
        ChatToast.toast(S.of(context).chatSpeakTooShort);
        return;
      }
      final int? allowance = _prepareSpeakIntervalAllowance();
      if (allowance == null) {
        return;
      }
      _viewModel.sendAudioMessage(path, file.name, durationMs);
      if (allowance > 0) {
        _startSpeakIntervalCountdown(allowance);
      }
    } finally {
      _releaseDesktopMediaPicker();
    }
  }

  /// Handle drag-and-drop files on desktop
  Future<void> _handleDesktopDropFiles(List<XFile> files) async {
    debugPrint('[chat-dnd] onDrop files=${files.length}');
    Alog.d(
      tag: 'ChatKit',
      moduleName: 'bottom input',
      content: 'desktop drop files count: ${files.length}',
    );
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    if (mute) {
      ChatToast.toast(S.of(context).chatTeamAllMute);
      return;
    }

    for (final xFile in files) {
      final file = File(xFile.path);
      if (!file.existsSync()) {
        continue;
      }

      // Check if it's an image
      if (_isImageFilePath(xFile.path)) {
        try {
          final sent = await _sendClipboardImageFile(file);
          if (sent && _speakIntervalRemain > 0) {
            return;
          }
        } catch (_) {
          ChatToast.toast(S.of(context).chatMessageNonsupport);
        }
      } else if (_isVideoFilePath(xFile.path)) {
        // Handle video files
        try {
          final overSize =
              ChatKitClient.instance.chatUIConfig.maxVideoSize ?? 200;
          final fileSize = await file.length();
          if (fileSize > overSize * 1024 * 1024) {
            ChatToast.toast(
                S.of(context).chatMessageFileSizeOverLimit("$overSize"));
            continue;
          }
          final fileName = _fileNameFromPath(xFile.path);
          final confirmed = await _showDesktopVideoSendConfirmDialog(
            fileName: fileName,
          );
          if (!confirmed) {
            continue;
          }
          final controller = VideoPlayerController.file(file);
          try {
            await controller.initialize();
            final duration = controller.value.duration;
            final size = controller.value.size;
            final int? allowance = _prepareSpeakIntervalAllowance();
            if (allowance == null) {
              return;
            }
            _viewModel.sendVideoMessage(
              xFile.path,
              fileName,
              duration.inMilliseconds,
              size.width.isFinite ? size.width.toInt() : 0,
              size.height.isFinite ? size.height.toInt() : 0,
            );
            if (allowance > 0) {
              _startSpeakIntervalCountdown(allowance);
              return;
            }
          } catch (_) {
            ChatToast.toast(S.of(context).chatMessageNonsupport);
          } finally {
            await controller.dispose();
          }
        } catch (_) {
          ChatToast.toast(S.of(context).chatMessageNonsupport);
        }
      } else if (_isAudioFilePath(xFile.path)) {
        try {
          final overSize =
              ChatKitClient.instance.chatUIConfig.maxFileSize ?? 200;
          final fileSize = await file.length();
          if (fileSize > overSize * 1024 * 1024) {
            ChatToast.toast(
                S.of(context).chatMessageFileSizeOverLimit("$overSize"));
            continue;
          }
          final durationMs = await _runWithDesktopBlockingLoading(
              () => _readAudioDurationInMilliseconds(file));
          if (durationMs == null || durationMs <= 0) {
            ChatToast.toast(S.of(context).chatMessageNonsupport);
            continue;
          }
          if (durationMs <= 1000) {
            ChatToast.toast(S.of(context).chatSpeakTooShort);
            continue;
          }
          final fileName = _fileNameFromPath(xFile.path);
          final confirmed = await _showDesktopAudioSendConfirmDialog(
            filePath: xFile.path,
            fileName: fileName,
            durationMs: durationMs,
          );
          if (!confirmed) {
            continue;
          }
          final int? allowance = _prepareSpeakIntervalAllowance();
          if (allowance == null) {
            return;
          }
          _viewModel.sendAudioMessage(xFile.path, fileName, durationMs);
          if (allowance > 0) {
            _startSpeakIntervalCountdown(allowance);
            return;
          }
        } catch (_) {
          ChatToast.toast(S.of(context).chatMessageNonsupport);
        }
      }
    }
  }

  bool _isVideoFilePath(String path) {
    final lower = path.toLowerCase();
    const suffixes = ['.mp4', '.mov', '.avi', '.mkv', '.flv', '.wmv', '.webm'];
    return suffixes.any((suffix) => lower.endsWith(suffix));
  }

  bool _isAudioFilePath(String path) {
    final lower = path.toLowerCase();
    const suffixes = ['.wav', '.amr', '.aac'];
    return suffixes.any((suffix) => lower.endsWith(suffix));
  }

  Future<int?> _readAudioDurationInMilliseconds(File audioFile) async {
    final controller = VideoPlayerController.file(audioFile);
    try {
      await controller.initialize().timeout(const Duration(seconds: 8));
      final duration = controller.value.duration;
      if (duration <= Duration.zero) {
        return null;
      }
      return duration.inMilliseconds;
    } catch (_) {
      return null;
    } finally {
      await controller.dispose();
    }
  }

  Future<T> _runWithDesktopBlockingLoading<T>(Future<T> Function() task) async {
    if (!mounted || !_isDesktopPlatform) {
      return task();
    }
    OverlayEntry? loadingEntry;
    Timer? delayTimer;
    final overlayState = Overlay.of(context, rootOverlay: true);

    delayTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted || loadingEntry != null) {
        return;
      }
      loadingEntry = OverlayEntry(
        builder: (context) {
          return Positioned.fill(
            child: Material(
              color: const Color(0x33000000),
              child: Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(strokeWidth: 2.6),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        S.of(context).commonLoading,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF4B5563),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
      overlayState.insert(loadingEntry!);
    });

    try {
      return await task();
    } finally {
      delayTimer.cancel();
      loadingEntry?.remove();
    }
  }

  void _showDesktopEmojiPanel() {
    final overlayState = Overlay.of(context);
    _removeDesktopEmojiPanel(withSetState: false);

    final overlayEntry = OverlayEntry(builder: (overlayContext) {
      return Positioned.fill(
        child: Stack(
          children: [
            CompositedTransformFollower(
              link: _desktopEmojiLink,
              showWhenUnlinked: false,
              offset: _kDesktopEmojiPanelOffset,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: _kDesktopEmojiPanelWidth,
                  height: _kDesktopEmojiPanelHeight,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F000000),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: KeyedSubtree(
                      key: _desktopEmojiPanelKey,
                      child: _buildEmojiPanel(
                          showSendButton: false, compact: true),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });

    overlayState.insert(overlayEntry);
    _desktopEmojiOverlay = overlayEntry;
    _attachDesktopEmojiPointerRoute();
    if (mounted) {
      setState(() {
        _desktopEmojiVisible = true;
      });
    } else {
      _desktopEmojiVisible = true;
    }
  }

  void _removeDesktopEmojiPanel({bool withSetState = true}) {
    if (_desktopEmojiOverlay != null) {
      _desktopEmojiOverlay!.remove();
      _desktopEmojiOverlay = null;
    }
    _detachDesktopEmojiPointerRoute();
    if (_desktopEmojiVisible) {
      if (mounted && withSetState) {
        setState(() {
          _desktopEmojiVisible = false;
        });
      } else {
        _desktopEmojiVisible = false;
      }
    }
  }

  Future<dynamic>? _showMentionMemberPicker(int triggerIndex) {
    if (_aitManager == null) {
      return null;
    }
    return _aitManager!.newSelectMember(context);
  }

  void _finishDesktopMentionSelection([dynamic result]) {
    _desktopMentionOverlay?.remove();
    _desktopMentionOverlay = null;
    final completer = _desktopMentionCompleter;
    _desktopMentionCompleter = null;
    _desktopMentionTriggerIndex = null;
    _desktopMentionFilter = '';
    _desktopMentionCaretOffset = Offset.zero;
    _desktopMentionPanelHeight =
        _kDesktopMentionHeaderHeight + _kDesktopMentionRowHeight;
    if (completer != null && !completer.isCompleted) {
      completer.complete(result);
    }
    if (result != null && mounted && !_focusNode.hasFocus) {
      _focusNode.requestFocus();
    }
  }

  void _updateDesktopMentionOverlayState() {
    if (_desktopMentionOverlay == null || _desktopMentionTriggerIndex == null) {
      return;
    }
    final selection = inputController.selection;
    if (!selection.isValid) {
      _finishDesktopMentionSelection();
      return;
    }
    final caretIndex = selection.baseOffset;
    final text = inputController.text;
    final triggerIndex = _desktopMentionTriggerIndex!;
    if (caretIndex <= triggerIndex ||
        triggerIndex >= text.length ||
        text[triggerIndex] != '@') {
      _finishDesktopMentionSelection();
      return;
    }
    final endIndex = min(caretIndex, text.length);
    final keyword =
        text.substring(triggerIndex + 1, endIndex).replaceAll('\r', '');
    if (keyword.contains(' ') ||
        keyword.contains('\n') ||
        keyword.contains('\t')) {
      _finishDesktopMentionSelection();
      return;
    }
    _desktopMentionFilter = keyword;
    final caretOffset = _calculateDesktopMentionCaretOffset();
    if (caretOffset != null) {
      _desktopMentionCaretOffset = caretOffset;
    }
    _desktopMentionOverlay?.markNeedsBuild();
  }

  Offset? _calculateDesktopMentionCaretOffset() {
    if (!_isDesktopPlatform) {
      return null;
    }
    final context = _desktopInputContainerKey.currentContext;
    if (context == null) {
      return null;
    }
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) {
      return null;
    }
    final selection = inputController.selection;
    if (!selection.isValid) {
      return null;
    }
    final caretIndex =
        selection.baseOffset.clamp(0, inputController.text.length);
    final direction = Directionality.of(context);
    final painter = TextPainter(
      text: TextSpan(
        text: inputController.text.substring(0, caretIndex),
        style: const TextStyle(color: CommonColors.color_333333, fontSize: 14),
      ),
      textDirection: direction,
      maxLines: _isExpanded ? 10 : 6,
    );
    final maxWidth = renderBox.size.width - 32;
    if (maxWidth <= 0) {
      return Offset.zero;
    }
    painter.layout(maxWidth: maxWidth);
    final caretOffset =
        painter.getOffsetForCaret(TextPosition(offset: caretIndex), Rect.zero);
    final caretHeight = painter.preferredLineHeight;
    double dx = caretOffset.dx + 16;
    double dy = caretOffset.dy + 12 + caretHeight;
    final panelWidth = _kDesktopMentionPanelWidth;
    final containerWidth = renderBox.size.width;
    if (dx + panelWidth > containerWidth) {
      dx = max(0, containerWidth - panelWidth);
    }
    if (dx < 0) {
      dx = 0;
    }
    return Offset(dx, dy);
  }

  void applyQuickReply(List<String> contents) {
    final List<String> nonEmptyContents =
        contents.where((value) => value.trim().isNotEmpty).toList();
    if (nonEmptyContents.isEmpty) {
      return;
    }
    if (nonEmptyContents.length > 1) {
      ChatToast.toast(S.of(context).chatQuickReplyMultiSendTip);
      return;
    }
    final String value = nonEmptyContents.first;
    if (value.startsWith(kQuickReplyImagePrefix)) {
      ChatToast.toast(S.of(context).chatQuickReplyImageAutofillUnsupported);
      return;
    }
    inputController
      ..text = value
      ..selection = TextSelection.collapsed(offset: value.length);
    inputText = value;
    _handleAitText();
    _translatePanel.currentState?.onInputTextChange();
    if (!mute) {
      _focusNode.requestFocus();
    }
  }

  Future<bool> sendQuickReply(List<String> contents) async {
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return false;
    }
    if (mute) {
      ChatToast.toast(S.of(context).chatTeamAllMute);
      return false;
    }
    final List<String> orderedContents =
        contents.where((value) => value.trim().isNotEmpty).toList();
    if (orderedContents.isEmpty) {
      return false;
    }
    bool sent = false;
    for (final raw in orderedContents) {
      if (raw.startsWith(kQuickReplyImagePrefix)) {
        final String path = raw.substring(kQuickReplyImagePrefix.length).trim();
        if (path.isEmpty) {
          ChatToast.toast(S.of(context).chatQuickReplyImageInvalidPath);
          continue;
        }
        final file = File(path);
        if (!file.existsSync()) {
          ChatToast.toast(S.of(context).chatQuickReplyImageMissing);
          continue;
        }
        try {
          final fileToSend = await _prepareCompressedImageForSend(file);
          final bytes = await fileToSend.readAsBytes();
          final uiImage = await _decodeUiImage(bytes);
          final int extIndex = fileToSend.path.lastIndexOf('.');
          final String? imageType = extIndex > -1
              ? fileToSend.path.substring(extIndex + 1).toLowerCase()
              : null;
          final String fileName = _fileNameFromPath(fileToSend.path);
          final int? allowance = _prepareSpeakIntervalAllowance();
          if (allowance == null) {
            break;
          }
          _viewModel.sendImageMessage(
            fileToSend.path,
            fileName,
            uiImage.width,
            uiImage.height,
            imageType: imageType,
          );
          sent = true;
          if (allowance > 0) {
            _startSpeakIntervalCountdown(allowance);
            break;
          }
        } catch (_) {
          ChatToast.toast(S.of(context).chatQuickReplyImageSendFailed);
        }
        continue;
      }
      final String text = raw;
      inputController
        ..text = text
        ..selection = TextSelection.collapsed(offset: text.length);
      inputText = text;
      _handleAitText();
      _translatePanel.currentState?.onInputTextChange();
      if (inputController.text.trim().isEmpty) {
        continue;
      }
      _sendTextMessage();
      sent = true;
    }
    return sent;
  }

  void _handleEmojiSelected(String emoji) {
    final text = inputController.text;
    final selection = inputController.selection;
    int cursorPos = selection.baseOffset;
    if (cursorPos < 0) {
      inputController.text = emoji;
    } else {
      inputController.text =
          (cursorPos > 0 ? text.substring(0, cursorPos) : '') +
              emoji +
              (cursorPos < text.length ? text.substring(cursorPos) : '');
    }
    inputText = inputController.text;
    inputController.selection = TextSelection.fromPosition(
        TextPosition(offset: (cursorPos < 0 ? 0 : cursorPos) + emoji.length));

    Future.delayed(const Duration(milliseconds: 20), () {
      if (!mounted) {
        return;
      }
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  void _handleStickerSelected(String path, String name) {
    if (_isTextOnlyRestricted()) {
      _showTextOnlyToast();
      return;
    }
    final int? allowance = _prepareSpeakIntervalAllowance();
    if (allowance == null) {
      return;
    }
    _viewModel.sendStickerMessage(path, name);
    if (allowance > 0) {
      _startSpeakIntervalCountdown(allowance);
    }
  }

  void _handleEmojiDelete() {
    final selection = inputController.selection;
    int cursorPos = selection.baseOffset;
    String originText = inputController.text;

    if (cursorPos < 0) {
      cursorPos = originText.length;
    }
    String text;
    int newCursorPos;

    final emojiStartIndex = _findMatchingBracket(originText, cursorPos);
    if (emojiStartIndex >= 0) {
      text = (emojiStartIndex > 0
              ? originText.substring(0, emojiStartIndex)
              : '') +
          (cursorPos >= originText.length
              ? ''
              : originText.substring(cursorPos));
      newCursorPos = emojiStartIndex;
    } else if (cursorPos > 0) {
      text = originText.substring(0, cursorPos - 1) +
          (cursorPos < originText.length
              ? originText.substring(cursorPos)
              : '');
      newCursorPos = cursorPos - 1;
    } else {
      text = originText;
      newCursorPos = cursorPos;
    }

    inputController.text = text;
    inputController.selection = TextSelection.collapsed(offset: newCursorPos);
    inputText = text;
  }

  void _handleEmojiSend() {
    _sendTextMessage();
    if (_isDesktopPlatform) {
      _removeDesktopEmojiPanel();
    }
  }

  List<ActionItem> _defaultInputActions() {
    return [
      ActionItem(
        type: ActionConstants.record,
        icon: _actionIcon('images/ic_send_voice.svg', ActionConstants.record),
        permissions: [Permission.microphone],
        onTap: _onRecordActionTap,
        deniedTip: S.of(context).microphoneDeniedTips,
      ),

      ActionItem(
          type: ActionConstants.emoji,
          icon: _actionIcon('images/ic_send_emoji.svg', ActionConstants.emoji),
          onTap: _onEmojiActionTap),
      ActionItem(
          type: ActionConstants.image,
          icon: _actionIcon('images/ic_send_image.svg', ActionConstants.image),
          onTap: _onImageActionTap),
      // ActionItem(
      //     type: ActionConstants.file,
      //     icon: 'images/ic_send_file.svg',
      //     onTap: _onFileActionTap),
      ActionItem(
          type: ActionConstants.more,
          icon: _actionIcon('images/ic_more.svg', ActionConstants.more),
          onTap: _onMoreActionTap),
    ];
  }

  List<ActionItem> _getInputActions() {
    final List<ActionItem> inputActions = [];
    if (widget.chatUIConfig?.keepDefaultInputAction == true) {
      inputActions.addAll(_defaultInputActions());
    }
    if (widget.chatUIConfig?.inputActions?.isNotEmpty == true) {
      inputActions.addAll(widget.chatUIConfig!.inputActions!);
    }
    return inputActions;
  }

  double _getPanelHeight() {
    if (_currentType == ActionConstants.record ||
        _currentType == ActionConstants.more) {
      return 220;
    }
    if (_currentType == ActionConstants.emoji) {
      if (_isDesktopPlatform) {
        return 220;
      }

      final screenHeight = MediaQuery.of(context).size.height;
      final radio = 4.327272727272727;
      return screenHeight / radio; // 约 220
    }
    return 0;
  }

  Widget _getPanel() {
    if (_currentType == ActionConstants.record) {
      return RecordPanel(
        onPressedDown: () {
          setState(() {
            _recording = true;
          });
        },
        onEnd: () {
          setState(() {
            _recording = false;
          });
        },
        onCancel: () {
          setState(() {
            _recording = false;
          });
        },
      );
    }
    if (_currentType == ActionConstants.more) {
      return MorePanel(
        moreActions: widget.chatUIConfig?.moreActions,
        keepDefault: widget.chatUIConfig?.keepDefaultMoreAction ?? true,
        conversationId: widget.conversationId,
        conversationType: widget.conversationType,
        onTranslateClick: _onTranslateActionTap,
      );
    }
    if (_currentType == ActionConstants.emoji) {
      return _buildEmojiPanel();
    }
    return Container();
  }

  // 查找匹配的起始 [
  int _findMatchingBracket(String text, int endIndex) {
    if (endIndex > 0 && text[endIndex - 1] == ']') {
      for (int i = endIndex - 1; i >= 0; i--) {
        if (text[i] == '[') {
          String matchStr = text.substring(i, endIndex);
          final emoji = EmojiUtil.instance.emojiMap[matchStr];
          if (emoji != null) {
            return i;
          }
        }
      }
    }
    return -1;
  }

  //将指定用户添加到@列表中
  //[account]  用户id
  //[reAdd]  是否重新添加，如果为true，不管是否已经在列表中，都会添加
  void _addAitMember(String account, {bool reAdd = false}) async {
    if (_viewModel.teamInfo == null) {
      return;
    }
    String name = await getUserNickInTeam(_viewModel.teamInfo!.teamId, account,
        showAlias: false);
    if (!mounted) {
      return;
    }
    //已经在ait列表中，不再添加
    if (!reAdd && _aitManager?.haveBeAit(account) == true) {
      return;
    }
    _aitManager?.addAitWithText(account, '@$name$blank', inputText.length);
    String text = '$inputText@$name$blank';
    inputController.text = text;
    inputController.selection =
        TextSelection.fromPosition(TextPosition(offset: text.length));
    inputText = text;
  }

  void _handleReplyAit(ChatMessage replyMsg) {
    if (_replyMessageTemp?.nimMessage.messageClientId ==
        replyMsg.nimMessage.messageClientId) {
      return;
    }
    _replyMessageTemp = replyMsg;
    if (enableAit()) {
      //如果是数字人消息，@数字人
      if (ChatMessageHelper.isReceivedMessageFromAi(replyMsg.nimMessage)) {
        String accountId = replyMsg.nimMessage.aiConfig!.accountId!;
        _addAitMember(accountId, reAdd: true);
      } else if (replyMsg.fromUser?.accountId != null &&
          replyMsg.fromUser?.accountId !=
              getIt<IMLoginService>().userInfo?.accountId) {
        String account = replyMsg.fromUser!.accountId!;
        _addAitMember(account, reAdd: true);
      }
    }
  }

  void _handleAitText() {
    String value = inputController.text;
    if (!enableAit()) {
      inputText = value;
      return;
    }
    int len = value.length;
    //光标位置
    final int endIndex = inputController.selection.baseOffset;
    if (inputText.length > len && _aitManager?.haveAitMember() == true) {
      // delete
      //删除的长度
      var deleteLen = inputText.length - len;
      // endIndex 可能为 -1（selection 无效），钳制到合法范围 [0, len] 以防 substring crash
      final safeEndIndex = endIndex.clamp(0, len);
      var deletedAit =
          _aitManager?.deleteAitWithText(value, safeEndIndex, deleteLen);
      if (deletedAit != null) {
        //删除前判断长度，解决奔溃问题，
        //复现路径：发送消息@信息在最后，然后撤回，重新编辑，在删除
        if (deletedAit.segments[0].endIndex - deleteLen < value.length) {
          final int start = deletedAit.segments[0].start.clamp(0, value.length);
          final int end = (deletedAit.segments[0].endIndex + 1 - deleteLen)
              .clamp(0, value.length);
          final int safeStart = min(start, end);
          final int safeEnd = max(start, end);
          inputController.text =
              value.substring(0, safeStart) + value.substring(safeEnd);
        } else {
          inputController.text =
              value.substring(0, deletedAit.segments[0].start);
        }
        inputController.selection = TextSelection.fromPosition(
            TextPosition(offset: deletedAit.segments[0].start));
        inputText = inputController.text;
        _updateDesktopMentionOverlayState();
        return;
      }
    } else if (inputText.length < len) {
      bool _isAtSymbol(String text, int index) {
        if (index < 0 || index >= text.length) {
          return false;
        }
        final ch = text[index];
        return ch == '@' || ch == '＠';
      }

      int? triggerIndex;
      if (len == 1 && _isAtSymbol(value, 0)) {
        triggerIndex = 0;
      } else if (endIndex > 0 &&
          endIndex <= value.length &&
          _isAtSymbol(value, endIndex - 1)) {
        triggerIndex = endIndex - 1;
      } else if (endIndex < 0 && len > 0 && _isAtSymbol(value, len - 1)) {
        triggerIndex = len - 1;
      }

      if (triggerIndex != null) {
        final insertPos =
            (endIndex >= 0 && endIndex <= value.length) ? endIndex : len;
        final future = _showMentionMemberPicker(triggerIndex);
        future?.then((aitUser) {
          if (!mounted) {
            return;
          }
          if (aitUser == AitContactsModel.accountAll) {
            final String allStr = Global.aitAllText();
            _aitManager?.addAitWithText(AitContactsModel.accountAll,
                '@${S.of(context).chatTeamAitAll}$blank', triggerIndex!);
            inputController.text =
                '${value.substring(0, insertPos)}$allStr$blank${value.substring(insertPos)}';
            inputController.selection = TextSelection.fromPosition(
                TextPosition(offset: insertPos + allStr.length + 1));
            inputText = inputController.text;
          } else if (aitUser is AitBean) {
            String name = '';
            String accountId = '';
            if (aitUser.aiUser != null) {
              //选中数字人
              name = aitUser.getName();
              accountId = aitUser.getAccountId()!;
            } else {
              //选中正常用户
              final select = aitUser.teamMember!;
              // @列表需要展示用户备注，@结果不需要
              name = select.getName(needAlias: false);
              accountId = select.teamInfo.accountId;
            }
            //add to aitManager
            _aitManager?.addAitWithText(
                accountId, '@$name$blank', triggerIndex!);
            inputController.text =
                '${value.substring(0, insertPos)}$name$blank${value.substring(insertPos)}';
            inputController.selection = TextSelection.fromPosition(
                TextPosition(offset: insertPos + name.length + 1));
            inputText = inputController.text;
          }
        });
        inputText = value;
        _updateDesktopMentionOverlayState();
        return;
      } else if (_aitManager?.haveAitMember() == true) {
        final previousInputText = inputText;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          final latestValue = inputController.text;
          final latestLen = latestValue.length;
          final latestEndIndex = inputController.selection.baseOffset;
          final safeEndIndex = latestEndIndex.clamp(0, latestLen);
          final addLen = max(0, latestLen - previousInputText.length);
          _aitManager?.addTextWithoutAit(latestValue, safeEndIndex, addLen);
          inputText = latestValue;
          _updateDesktopMentionOverlayState();
        });
        return;
      }
    }
    inputText = value;
    _updateDesktopMentionOverlayState();
  }

  Future<void> _sendTextMessage({bool suppressEmptyToast = false}) async {
    if (mute) {
      return;
    }
    if (_isIosMobile && _hasActiveComposingRegion()) {
      return;
    }
    final title = titleController.text.trim();
    var text = inputController.text.trim();
    if (_aitManager?.aitEnd(text) == true) {
      text += blank;
    }
    if (title.isNotEmpty || text.isNotEmpty) {
      final bool isEditingSend = _viewModel.editingMessage != null;
      final int? allowance = _prepareSpeakIntervalAllowance();
      if (allowance == null) {
        return;
      }
      List<String>? pushList;
      if (enableAit()) {
        if (_aitManager?.aitContactsModel != null) {
          pushList = _aitManager!.getPushList();
        }
      }
      final sent = await _viewModel.sendTextMessage(
        text,
        replyMsg: _viewModel.replyMessage?.nimMessage,
        pushList: pushList,
        aitContactsModel: _aitManager?.aitContactsModel,
        title: title,
      );
      if (!sent) {
        return;
      }
      _viewModel.replyMessage = null;
      _replyMessageTemp = null;
      // aitMemberMap.clear();
      inputController.clear();
      titleController.clear();
      inputText = '';
      _clearDesktopDraft(notifyConversationList: false);
      _aitManager?.cleanAit();
      setState(() {
        _isExpanded = false;
      });
      if (allowance > 0) {
        _startSpeakIntervalCountdown(allowance);
      }
      _restoreInputFocusAfterSend();
    } else {
      if (!suppressEmptyToast) {
        ChatToast.toast(S.of(context).chatMessageNotSupportEmptyMessage);
      }
    }
    _scrollToBottom();
  }

  bool get _isIosMobile => !kIsWeb && Platform.isIOS && !_isDesktopPlatform;

  bool _hasActiveComposingRegion() {
    final value = inputController.value;
    final composing = value.composing;
    if (!composing.isValid || composing.isCollapsed) {
      return false;
    }
    return composing.start >= 0 && composing.end <= value.text.length;
  }

  void _restoreInputFocusAfterSend() {
    final int token = ++_sendFocusToken;
    _restoreFocusTimer?.cancel();
    final Duration delay = _isIosMobile
        ? const Duration(milliseconds: 180)
        : const Duration(milliseconds: 100);
    _restoreFocusTimer = Timer(delay, () {
      if (!mounted || token != _sendFocusToken) {
        return;
      }
      if (!_focusNode.hasFocus) {
        _focusNode.requestFocus();
      }
    });
  }

  _onTranslateActionTap(
      BuildContext context, String sessionId, NIMConversationType sessionType,
      {NIMMessageSender? messageSender}) {
    setState(() {
      _isTranslating = true;
    });
  }

  _onTranslateCloseClick() {
    setState(() {
      _isTranslating = false;
    });
  }

  _onTranslateSureClick(String language, Function(bool textEmpty) completion) {
    if (inputController.text.isNotEmpty) {
      NIMAIUser? translateUser = AIUserManager.instance.getAITranslateUser();
      if (translateUser?.accountId != null) {
        _viewModel.translateInputText(inputController.text, language);
      }
      completion(false);
    } else {
      completion(true);
    }
  }

  _onTranslateUseClick(String result) {
    _aitManager?.cleanAit();
    inputText = result;
    inputController.text = result;
  }

  void _insertNewlineAtSelection() {
    final selection = inputController.selection;
    final String original = inputController.text;
    final int start = selection.isValid && selection.start >= 0
        ? selection.start
        : original.length;
    final int end = selection.isValid && selection.end >= 0
        ? selection.end
        : original.length;
    final String updated = original.replaceRange(start, end, '\n');
    inputController.text = updated;
    final int cursor = start + 1;
    inputController.selection = TextSelection.collapsed(offset: cursor);
    inputText = updated;
  }

  KeyEventResult _handleDesktopComposerKeyEvent(
      FocusNode node, KeyEvent event) {
    if (!_isDesktopPlatform || mute) {
      return KeyEventResult.ignored;
    }
    if (event is! KeyDownEvent || event is KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final bool isEnter = event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (!isEnter) {
      return KeyEventResult.ignored;
    }
    if (HardwareKeyboard.instance.isShiftPressed) {
      _insertNewlineAtSelection();
    } else {
      _sendTextMessage(suppressEmptyToast: true);
    }
    return KeyEventResult.handled;
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 16), () {
      if (!mounted) {
        return;
      }
      if (widget.scrollController.positions.isNotEmpty &&
          widget.scrollController.positions.length == 1) {
        widget.scrollController.animateTo(
          widget.scrollController.position.minScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.ease,
        );
      }
    });
  }

  void _ensureCursorSelection() {
    final selection = inputController.selection;
    if (selection.baseOffset >= 0 && selection.extentOffset >= 0) {
      return;
    }
    final offset = inputController.text.length;
    inputController.selection = TextSelection.collapsed(offset: offset);
  }

  void _scheduleInputFocusUpdate(bool hasFocus) {
    if (_inputHasFocus == hasFocus) {
      return;
    }
    _inputHasFocus = hasFocus;
    if (!mounted) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (_inputHasFocus && !_focusNode.hasFocus && !_isIosMobile) {
        _focusNode.requestFocus();
      }
      setState(() {});
    });
  }

  Future<void> _triggerAction(ActionItem action) async {
    _hideMobileAttachmentMenu();
    if (!mounted || mute || !action.enable) {
      return;
    }
    if (action.permissions != null) {
      try {
        final granted = await requestActionPermissions(context, action);
        if (!granted) {
          return;
        }
      } catch (e) {
        return;
      }
    }

    if (!mounted) {
      return;
    }
    _scrollToBottom();
    action.onTap?.call(context, widget.conversationId, widget.conversationType,
        messageSender: (message) {
      final int? allowance = _prepareSpeakIntervalAllowance();
      if (allowance == null) {
        return;
      }
      _viewModel.sendMessage(message);
      if (allowance > 0) {
        _startSpeakIntervalCountdown(allowance);
      }
    });
  }

  void _populateInputFromRevokedInfo(RevokedMessageInfo info) {
    final messageContent = info.reeditMessage?.isNotEmpty == true
        ? Encrypt.shared.decrypt(info.reeditMessage ?? '')
        : '';
    final multiLineMap = info.multiLineMessage;
    String? titleText;
    if (multiLineMap?.isNotEmpty == true) {
      titleText = multiLineMap![ChatMessage.keyMultiLineTitle];
    }

    if (messageContent.isNotEmpty) {
      var needBlank = false;
      if (info.aitContactsModel != null) {
        _aitManager?.forkAit(info.aitContactsModel!);
        if (_aitManager?.aitEnd(messageContent) == true) {
          needBlank = true;
        }
      }
      inputController.text = messageContent + (needBlank ? blank : '');
      inputController.selection = TextSelection.fromPosition(
          TextPosition(offset: messageContent.length));
      inputText = inputController.text;
    }
    if (titleText?.isNotEmpty == true) {
      titleController.text = titleText!;
      titleController.selection =
          TextSelection.fromPosition(TextPosition(offset: titleText.length));
      setState(() {
        _isExpanded = true;
      });
    } else {
      if (!_viewModel.isMultiSelected) _focusNode.requestFocus();
    }
  }

  void _cancelEditingMessage() {
    _viewModel.cancelEditingMessage();
    _viewModel.replyMessage = null;
    _replyMessageTemp = null;
    _aitManager?.cleanAit();
    inputController.clear();
    titleController.clear();
    inputText = '';
    if (mounted) {
      setState(() {
        _isExpanded = false;
      });
    }
    _focusNode.requestFocus();
    _updateSendButtonVisibility();
    _scheduleInputStateRebuild();
  }

  Widget _buildEditingMessageBanner() {
    final editingMessage = _viewModel.editingMessage;
    if (editingMessage == null) {
      return const SizedBox.shrink();
    }
    final originalContent = ChatMessageHelper.getMessageBrief(
      editingMessage.nimMessage,
    );
    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 11, right: 7),
      child: Row(
        children: [
          InkWell(
            onTap: _cancelEditingMessage,
            child: const Icon(
              Icons.close_rounded,
              color: CommonColors.color_999999,
              size: 14,
            ),
          ),
          const VerticalDivider(
            thickness: 1,
            indent: 11,
            endIndent: 11,
            color: Color(0xffd8eae4),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.of(context).chatMessageEditTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xff555555),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  originalContent,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xff929299),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  onViewModelChange() {
    if (!mounted) {
      return;
    }
    if (_viewModel.reeditMessage != null) {
      _aitManager?.cleanAit();
      _populateInputFromRevokedInfo(_viewModel.reeditMessage!);
      _viewModel.reeditMessage = null;
    }
    final editPayload = _viewModel.consumeEditInputPayload();
    if (editPayload != null) {
      _aitManager?.cleanAit();
      _populateInputFromRevokedInfo(editPayload);
    }
    if (_viewModel.replyMessage != null) {
      _handleReplyAit(_viewModel.replyMessage!);
      if (!_viewModel.isMultiSelected) {
        _focusNode.requestFocus();
      }
    } else {
      _replyMessageTemp = null;
    }
  }

  StreamSubscription? _inputActionSub;

  String _buildDraftSignature(
      String conversationId, String title, String text) {
    return '$conversationId|$title|$text';
  }

  Future<void> _loadDesktopDraft() async {
    if (!_isDesktopPlatform) {
      return;
    }
    final draft =
        await ChatDraftStore.instance.loadDraft(widget.conversationId);
    if (!mounted || draft == null || draft.isEmpty) {
      return;
    }
    if (inputController.text.isNotEmpty || titleController.text.isNotEmpty) {
      return;
    }
    inputController.text = draft.text;
    titleController.text = draft.title;
    inputText = inputController.text;
    if (draft.title.trim().isNotEmpty) {
      setState(() {
        _isExpanded = true;
      });
    }
    _desktopDraftSignature = _buildDraftSignature(
      widget.conversationId,
      draft.title,
      draft.text,
    );
    _updateSendButtonVisibility();
  }

  Future<void> _persistDesktopDraft(String conversationId,
      {bool notifyConversationList = true}) async {
    if (!_isDesktopPlatform || conversationId.isEmpty) {
      return;
    }
    final text = inputController.text;
    final title = titleController.text;
    final nextSignature = _buildDraftSignature(conversationId, title, text);
    if (_desktopDraftSignature == nextSignature) {
      return;
    }
    _desktopDraftSignature = nextSignature;
    await ChatDraftStore.instance.saveDraft(
      conversationId,
      text: text,
      title: title,
    );
    if (notifyConversationList) {
      Global.conversationViewModel?.notifyConversationPreviewChanged();
    }
  }

  void _clearDesktopDraft({bool notifyConversationList = true}) {
    if (!_isDesktopPlatform) {
      return;
    }
    _desktopDraftSignature =
        _buildDraftSignature(widget.conversationId, '', '');
    unawaited(ChatDraftStore.instance.clearDraft(widget.conversationId));
    if (notifyConversationList) {
      Global.conversationViewModel?.notifyConversationPreviewChanged();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    inputController = TextEditingController();
    titleController = TextEditingController();
    _sendButtonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _viewModel = context.read<ChatViewModel>();
    _inputActionSub = _viewModel.inputActionStream.listen((event) {
      if (!mounted) {
        return;
      }
      if (event['action'] == 'at') {
        final data = event['data'];
        if (data is Map) {
          final accId = data['accId'];
          if (accId != null) {
            addMention(accId);
            _focusNode.requestFocus();
          }
        }
      }
    });
    inputController.addListener(() {
      if (_viewModel.conversationType == NIMConversationType.p2p) {
        _viewModel.sendInputNotification(inputController.text.isNotEmpty);
      } else if (inputText == inputController.text &&
          _aitManager?.haveAitMember() == true) {
        //处理移动光标的问题
        var index = inputController.selection.baseOffset;
        var indexMoved = _aitManager?.resetAitCursor(index);
        if (indexMoved != null && indexMoved != index) {
          Alog.d(
              tag: 'ChatKit',
              moduleName: 'bottom input',
              content:
                  'inputController.selection.baseOffset:$index, indexMoved:$indexMoved');
          if (indexMoved > inputController.text.length) {
            indexMoved = inputController.text.length;
          }
          inputController.selection =
              TextSelection.fromPosition(TextPosition(offset: indexMoved));
        }
      }
      //处理剪切的case
      if (inputController.text.isEmpty &&
          _aitManager?.haveAitMember() == true) {
        _aitManager?.cleanAit();
      }
      _updateSendButtonVisibility();
      _updateDesktopMentionOverlayState();
      _scheduleInputStateRebuild();
    });
    titleController.addListener(() {
      if (_viewModel.conversationType == NIMConversationType.p2p) {
        _viewModel.sendInputNotification(titleController.text.isNotEmpty);
      }
      _scheduleInputStateRebuild();
    });
    _scrollController = ScrollController();
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      final hasFocus = _focusNode.hasFocus;
      if (hasFocus) {
        _hideMobileAttachmentMenu();
        _ensureCursorSelection();
      }
      _scheduleInputFocusUpdate(hasFocus);
    });
    _viewModel.addListener(onViewModelChange);
    if (enableAit()) {
      _viewModel.sessionId.then((sessionId) {
        if (!mounted) {
          return;
        }
        _aitManager = AitManager(sessionId);
      });
      _currentConversationId = widget.conversationId;
    }
    if (_isDesktopPlatform) {
      unawaited(_initDesktopMessageTimeCache());
      RawKeyboard.instance.addListener(_handleRawKeyEvent);
      _rawKeyboardListenerAttached = true;
      unawaited(_loadDesktopDraft());
    }
    _notifySpeakIntervalStateChange();
  }

  //是否支持@功能
  bool enableAit() {
    if (!IMKitClient.enableAit) {
      return false;
    }
    if (widget.conversationType == NIMConversationType.team) {
      return true;
    }
    final accountId =
        ChatKitUtils.getConversationTargetId(widget.conversationId);
    if (AIUserManager.instance.isAIUser(accountId)) {
      return false;
    }
    if (AIUserManager.instance.getAIChatUserList().isNotEmpty) {
      return true;
    }
    return false;
  }

  @override
  void didUpdateWidget(BottomInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conversationId != widget.conversationId) {
      unawaited(_persistDesktopDraft(oldWidget.conversationId));
      _finishDesktopMentionSelection();
      _removeDesktopEmojiPanel(withSetState: false);

      if (enableAit()) {
        _aitManager?.dispose();
        _viewModel.sessionId.then((sessionId) {
          if (mounted) {
            _aitManager = AitManager(sessionId);
          }
        });
        _currentConversationId = widget.conversationId;
      } else {
        _aitManager?.dispose();
        _aitManager = null;
        _currentConversationId = null;
      }
      _desktopDraftSignature = '';
      inputController.clear();
      titleController.clear();
      inputText = '';
      if (_isDesktopPlatform) {
        unawaited(_loadDesktopDraft());
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) {
      return;
    }
    if (state == AppLifecycleState.resumed) {
      if (_focusNode.hasFocus) {
        showKeyboard();
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_persistDesktopDraft(widget.conversationId));
    }
    super.didChangeAppLifecycleState(state);
  }

  @override
  void dispose() {
    unawaited(_persistDesktopDraft(widget.conversationId,
        notifyConversationList: false));
    _inputActionSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _removeDesktopEmojiPanel(withSetState: false);
    _finishDesktopMentionSelection();
    _hideMobileAttachmentMenu(notifyState: false);
    _focusNode.dispose();
    _viewModel.removeListener(onViewModelChange);
    _aitManager?.dispose();
    if (_desktopMessageTimeListenerAttached) {
      OtherSettingsStore.showEachMessageTimeNotifier
          .removeListener(_onDesktopMessageTimePreferenceChanged);
      _desktopMessageTimeListenerAttached = false;
    }
    if (_rawKeyboardListenerAttached) {
      RawKeyboard.instance.removeListener(_handleRawKeyEvent);
      _rawKeyboardListenerAttached = false;
    }
    _detachDesktopEmojiPointerRoute();
    _sendButtonController.dispose();
    _speakIntervalTimer?.cancel();
    _restoreFocusTimer?.cancel();
    widget.onSpeakIntervalStateChange?.call(0);
    super.dispose();
  }

  void _attachDesktopEmojiPointerRoute() {
    if (_desktopEmojiPointerRouteAttached) {
      return;
    }
    GestureBinding.instance.pointerRouter
        .addGlobalRoute(_handleGlobalPointerEvent);
    _desktopEmojiPointerRouteAttached = true;
  }

  void _detachDesktopEmojiPointerRoute() {
    if (!_desktopEmojiPointerRouteAttached) {
      return;
    }
    GestureBinding.instance.pointerRouter
        .removeGlobalRoute(_handleGlobalPointerEvent);
    _desktopEmojiPointerRouteAttached = false;
  }

  bool _acquireDesktopMediaPicker() {
    if (_desktopMediaPickerActive) {
      return false;
    }
    _desktopMediaPickerActive = true;
    return true;
  }

  void _releaseDesktopMediaPicker() {
    _desktopMediaPickerActive = false;
  }

  void _handleGlobalPointerEvent(PointerEvent event) {
    if (event is! PointerDownEvent) {
      return;
    }
    if (_isPointerInside(_desktopEmojiPanelKey, event.position) ||
        _isPointerInside(_desktopEmojiButtonKey, event.position)) {
      return;
    }
    _removeDesktopEmojiPanel();
  }

  bool _isPointerInside(GlobalKey key, Offset globalPosition) {
    final RenderBox? renderBox =
        key.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) {
      return false;
    }
    final Offset offset = renderBox.localToGlobal(Offset.zero);
    final Rect rect = offset & renderBox.size;
    return rect.contains(globalPosition);
  }

  @override
  void didChangeMetrics() {
    if (!mounted) {
      return;
    }
    final view = View.maybeOf(context);
    if (view == null) {
      return;
    }
    final bottomInset = view.viewInsets.bottom;
    final newValue = bottomInset > 0.0;
    if (newValue != _keyboardShow) {
      setState(() {
        _keyboardShow = newValue;
        if (_keyboardShow) {
          _currentType = ActionConstants.input;
        }
      });
      _scrollToBottom();
    }
  }

  /// 是否有焦点
  bool haveFocus() {
    return _focusNode.hasFocus;
  }

  bool _isShowTitle() {
    return IMKitClient.enableRichTextMessage &&
        !mute &&
        (_isExpanded || titleController.text.trim().isNotEmpty);
  }

  bool isSending = false;

  void _autoSend() async {
    if (isSending) {
      return;
    }
    if (!Platform.isAndroid) {
      return;
    }
    isSending = true;
    for (int i = 0; i < 50; i++) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) {
        return;
      }
      inputController.text = '自动发送消息 $i';
      _sendTextMessage();
    }
  }

  @override
  Widget build(BuildContext context) {
    mute = context.watch<ChatViewModel>().mute;
    _handleMuteStateTransition(mute);
    bool showTitle = _isShowTitle();
    if (_isExpanded) {
      _currentType = ActionConstants.input;
    }
    final bool isDesktop = defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
    String? hint;
    if (mute) {
      hint = S.of(context).chatTeamAllMute;
    } else if (isDesktop) {
      hint = S.of(context).chatMessageDesktopHint;
    } else if (widget.conversationType != NIMConversationType.team) {
      hint = widget.hint;
    }
    if (context.read<ChatViewModel>().isMultiSelected) {
      _focusNode.unfocus();
    }
    final inputActions = _getInputActions();
    ActionItem? voiceAction;
    ActionItem? emojiAction;
    ActionItem? moreAction;
    ActionItem? imageAction;
    for (final action in inputActions) {
      if (voiceAction == null && action.type == ActionConstants.record) {
        voiceAction = action;
      } else if (emojiAction == null && action.type == ActionConstants.emoji) {
        emojiAction = action;
      } else if (moreAction == null && action.type == ActionConstants.more) {
        moreAction = action;
      } else if (imageAction == null && action.type == ActionConstants.image) {
        imageAction = action;
      }
    }
    final ActionItem? voiceActionItem = voiceAction;
    final ActionItem? emojiActionItem = emojiAction;
    final ActionItem? moreActionItem = moreAction;
    final ActionItem? imageActionItem = imageAction;
    final bool hasManualLineBreak = inputController.text.contains('\n');
    final forceNewlineAction = !isDesktop && (_isExpanded || _inputHasFocus);
    final bool allowMultiline =
        isDesktop || _isExpanded || _inputHasFocus || hasManualLineBreak;
    final bool shouldAutoGrow = !isDesktop &&
        !showTitle &&
        (_isExpanded || _inputHasFocus || hasManualLineBreak);
    final bool useFixedHeight =
        !isDesktop && !showTitle && !_isExpanded && !shouldAutoGrow;
    final double? inputHeight = useFixedHeight ? _kMobileInputMinHeight : null;
    final bool useExpandedField = !isDesktop && _isExpanded;
    final int defaultMaxLines;
    if (isDesktop) {
      defaultMaxLines = _isExpanded ? 10 : (allowMultiline ? 6 : 1);
    } else if (showTitle) {
      defaultMaxLines = 2;
    } else if (_isExpanded) {
      defaultMaxLines = 8;
    } else {
      defaultMaxLines = allowMultiline ? 6 : 1;
    }
    final int? computedMaxLines = useExpandedField ? null : defaultMaxLines;
    final int? computedMinLines = useExpandedField ? null : 1;
    return Container(
      width: MediaQuery.of(context).size.width,
      color: isDesktop ? Colors.white : const Color(0xffeff1f3),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            if (isDesktop)
              const Divider(
                height: 1,
                thickness: 1,
                color: Color(0xffe5e6eb),
              ),
            _isTranslating
                ? AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    // height: 77,
                    child: TranslatePanel(
                      key: _translatePanel,
                      onTranslateCloseClick: _onTranslateCloseClick,
                      onTranslateSureClick: _onTranslateSureClick,
                      onTranslateUseClick: _onTranslateUseClick,
                    ),
                  )
                : Container(),
            _viewModel.editingMessage != null
                ? _buildEditingMessageBanner()
                : _viewModel.replyMessage != null && !_isExpanded
                    ? Container(
                        height: 36,
                        padding: const EdgeInsets.only(left: 11, right: 7),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () {
                                context.read<ChatViewModel>().replyMessage =
                                    null;
                                _replyMessageTemp = null;
                              },
                              child: const Icon(
                                Icons.close_rounded,
                                color: CommonColors.color_999999,
                                size: 14,
                              ),
                            ),
                            const VerticalDivider(
                              thickness: 1,
                              indent: 11,
                              endIndent: 11,
                              color: Color(0xffd8eae4),
                            ),
                            Expanded(
                              child: FutureBuilder<String>(
                                future:
                                    ChatMessageHelper.getReplayMessageTextById(
                                        context,
                                        _viewModel.replyMessage!.nimMessage
                                            .messageClientId!,
                                        _viewModel.conversationId),
                                builder: (context, snapshot) {
                                  return Text(
                                    S.of(context).chatMessageReplySomeone(
                                        snapshot.data ?? ''),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12, color: Color(0xff929299)),
                                  );
                                },
                              ),
                            )
                          ],
                        ),
                      )
                    : Container(),
            _recording
                ? const SizedBox(
                    height: 54,
                  )
                : Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 0 : 8,
                        vertical: isDesktop ? 0 : 4),
                    child: Column(
                      children: [
                        Builder(builder: (context) {
                          final bool canSend = !mute &&
                              (inputController.text.trim().isNotEmpty ||
                                  titleController.text.trim().isNotEmpty);
                          if (isDesktop) {
                            final desktopActions =
                                _buildDesktopToolbarActions(emojiActionItem);
                            final List<Widget> desktopChildren = [];
                            if (desktopActions.isNotEmpty) {
                              final Widget? toggleButton =
                                  _buildDesktopQuickReplyEdgeToggleButton();
                              desktopChildren.add(Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    for (int i = 0;
                                        i < desktopActions.length;
                                        i++) ...[
                                      if (i != 0) const SizedBox(width: 8),
                                      _buildDesktopToolbarButton(
                                          desktopActions[i]),
                                    ],
                                    if (toggleButton != null) ...[
                                      const Spacer(),
                                      toggleButton,
                                    ],
                                  ],
                                ),
                              ));
                            }

                            Widget desktopField = ExtendedTextField(
                              controller: inputController,
                              scrollController: _scrollController,
                              specialTextSpanBuilder:
                                  NeSpecialTextSpanBuilder(),
                              focusNode: _focusNode,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                hintText: hint,
                                hintStyle: const TextStyle(
                                    color: Color(0xffb3b7bc), fontSize: 14),
                                enabled: !mute,
                              ),
                              style: const TextStyle(
                                  color: CommonColors.color_333333,
                                  fontSize: 14),
                              textAlignVertical: TextAlignVertical.top,
                              textInputAction: TextInputAction.newline,
                              keyboardType: TextInputType.multiline,
                              minLines: 3,
                              maxLines: _isExpanded ? 10 : 6,
                              onChanged: (value) {
                                _handleAitText();
                                _translatePanel.currentState
                                    ?.onInputTextChange();
                              },
                              enabled: !mute,
                            );
                            desktopField = Focus(
                                onKeyEvent: _handleDesktopComposerKeyEvent,
                                child: Shortcuts(
                                  shortcuts: <LogicalKeySet, Intent>{
                                    LogicalKeySet(LogicalKeyboardKey.enter):
                                        const _SendMessageIntent(),
                                    LogicalKeySet(LogicalKeyboardKey.shiftLeft,
                                            LogicalKeyboardKey.enter):
                                        const _InsertNewlineIntent(),
                                    LogicalKeySet(LogicalKeyboardKey.shiftRight,
                                            LogicalKeyboardKey.enter):
                                        const _InsertNewlineIntent(),
                                    LogicalKeySet(LogicalKeyboardKey.shift,
                                            LogicalKeyboardKey.insert):
                                        const PasteTextIntent(
                                            SelectionChangedCause.keyboard),
                                  },
                                  child: Actions(
                                    actions: <Type, Action<Intent>>{
                                      _SendMessageIntent:
                                          CallbackAction<_SendMessageIntent>(
                                        onInvoke: (intent) {
                                          _sendTextMessage(
                                              suppressEmptyToast: true);
                                          return null;
                                        },
                                      ),
                                      _InsertNewlineIntent:
                                          CallbackAction<_InsertNewlineIntent>(
                                        onInvoke: (intent) {
                                          _insertNewlineAtSelection();
                                          return null;
                                        },
                                      ),
                                    },
                                    child: desktopField,
                                  ),
                                ));
                            final Widget desktopFieldContent = desktopField;
                            desktopField = ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 120),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: _desktopDraggingFiles
                                      ? Border.all(
                                          color: Theme.of(context).primaryColor,
                                          width: 2,
                                        )
                                      : null,
                                  color: _desktopDraggingFiles
                                      ? Theme.of(context)
                                          .primaryColor
                                          .withOpacity(0.05)
                                      : null,
                                ),
                                child: desktopFieldContent,
                              ),
                            );

                            desktopChildren.add(Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: CompositedTransformTarget(
                                    link: _desktopMentionLink,
                                    child: Container(
                                      key: _desktopInputContainerKey,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 12),
                                      child: desktopField,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Padding(
                                  padding: const EdgeInsets.only(
                                      right: 16, bottom: 16),
                                  child: _buildDesktopSendButton(canSend),
                                ),
                              ],
                            ));

                            return DropTarget(
                              onDragEntered: (detail) {
                                debugPrint('[chat-dnd] onDragEntered');
                                if (!mounted) return;
                                setState(() {
                                  _desktopDraggingFiles = true;
                                });
                              },
                              onDragExited: (detail) {
                                debugPrint('[chat-dnd] onDragExited');
                                if (!mounted) return;
                                setState(() {
                                  _desktopDraggingFiles = false;
                                });
                              },
                              onDragDone: (detail) {
                                debugPrint(
                                    '[chat-dnd] onDragDone files=${detail.files.length}');
                                if (mounted) {
                                  setState(() {
                                    _desktopDraggingFiles = false;
                                  });
                                }
                                unawaited(
                                    _handleDesktopDropFiles(detail.files));
                              },
                              child: Container(
                                color: Colors.white,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: desktopChildren,
                                ),
                              ),
                            );
                          }

                          return _buildMobileComposer(
                            hint: hint,
                            inputHeight: inputHeight,
                            useExpandedField: useExpandedField,
                            useFixedHeight: useFixedHeight,
                            computedMinLines: computedMinLines,
                            computedMaxLines: computedMaxLines,
                            forceNewlineAction: forceNewlineAction,
                            emojiAction: emojiActionItem,
                            moreAction: moreActionItem,
                            imageAction: imageActionItem,
                            voiceAction: voiceActionItem,
                          );
                        }),
                        if (_isExpanded) ...[
                          Container(
                            height: 1,
                            color: '#ECECEC'.toColor(),
                          ),
                          Container(
                            color: Colors.white,
                            child: Align(
                                alignment: Alignment.centerRight,
                                child: IconButton(
                                  onPressed: () {
                                    if (!mute) {
                                      _sendTextMessage();
                                    }
                                  },
                                  icon: CommonSvgPicture.asset(
                                    'images/ic_chat_send.svg',
                                    package: kPackage,
                                    width: 30,
                                    height: 30,
                                  ),
                                )),
                          ),
                        ]
                      ],
                    ),
                  ),
            if (_recording)
              SizedBox(
                height: 47,
                child: Text(
                  S.of(context).chatMessageVoiceIn,
                  style: const TextStyle(
                      fontSize: 12, color: CommonColors.color_999999),
                ),
              ),
            // if (!_isExpanded && !_recording)
            //   Row(
            //     children: _getInputActions()
            //         .map((action) => Expanded(
            //                 child: InputTextAction(
            //               action: action,
            //               enable: !mute,
            //               onTap: () {
            //                 _scrollToBottom();
            //                 if (action.enable && action.onTap != null) {
            //                   action.onTap!(context, widget.conversationId,
            //                       widget.conversationType,
            //                       messageSender: (message) {
            //                     _viewModel.sendMessage(message);
            //                   });
            //                 }
            //               },
            //             )))
            //         .toList(),
            //   ),
            if (!mute)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: _getPanelHeight(),
                child: _getPanel(),
              )
          ],
        ),
      ),
    );
  }
}

bool get _isDesktopPlatform =>
    defaultTargetPlatform == TargetPlatform.macOS ||
    defaultTargetPlatform == TargetPlatform.windows ||
    defaultTargetPlatform == TargetPlatform.linux;

class _SendMessageIntent extends Intent {
  const _SendMessageIntent();
}

class _InsertNewlineIntent extends Intent {
  const _InsertNewlineIntent();
}

class _DesktopAitSuspension extends ISuspensionBean {
  _DesktopAitSuspension(
      {this.bean, required this.tagIndex, required this.type});

  final AitBean? bean;
  final _DesktopAitItemType type;
  String tagIndex;

  @override
  String getSuspensionTag() => tagIndex;
}

enum _DesktopAitItemType { all, admin, memberHeader, member }

class _DesktopAitTile extends StatelessWidget {
  const _DesktopAitTile({Key? key, required this.bean, required this.onTap})
      : super(key: key);

  final AitBean bean;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final roleLabel = _roleLabel(context, bean.teamMember?.teamInfo.memberRole);
    final enterpriseAccount = _enterpriseFromBean(bean);
    final avatarName = bean.getAvatarName();
    return ListTile(
      dense: true,
      onTap: onTap,
      leading: CustomAvatar(
        avatar: bean.getAvatar(),
        name: avatarName,
        height: 32,
        width: 32,
        bgCode: CustomAvatarColor.avatarColor(content: avatarName),
      ),
      title: Row(
        children: [
          Text(
            bean.getName(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (enterpriseAccount != null)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Text(
                '@${enterpriseAccount.enterprise}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xfff29b4d),
                ),
              ),
            ),
          const Spacer(),
          if (roleLabel != null)
            Container(
              margin: const EdgeInsets.only(left: 6),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0x14337EFF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                roleLabel,
                style: const TextStyle(
                  fontSize: 11,
                  color: CommonColors.color_337eff,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String? _roleLabel(BuildContext context, NIMTeamMemberRole? role) {
  if (role == NIMTeamMemberRole.memberRoleOwner) {
    return S.of(context).chatRoleOwner;
  }
  if (role == NIMTeamMemberRole.memberRoleManager) {
    return S.of(context).chatRoleManager;
  }
  return null;
}

EnterpriseAccount? _enterpriseFromBean(AitBean bean) {
  final email = bean.teamMember?.userInfo?.email;
  if (email == null || email.isEmpty) {
    return null;
  }
  try {
    final decoded = jsonDecode(email);
    if (decoded is Map<String, dynamic>) {
      return EnterpriseAccount.fromJson(decoded);
    }
  } catch (_) {
    return null;
  }
  return null;
}
