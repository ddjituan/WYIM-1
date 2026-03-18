// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:convert';

import 'package:common/common.dart';
import 'package:common/enterprise_account.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/svg.dart';

import 'package:intl/intl.dart';
import 'package:netease_common_ui/base/base_state.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/no_network_tip.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/router/imkit_router.dart';
import 'package:nim_chatkit/router/imkit_router_constants.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/chat_message.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/services/team/team_provider.dart';
import 'package:nim_chatkit/message/merge_message.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/helper/merge_message_helper.dart';
import 'package:nim_chatkit_ui/router/chat_route_names.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/chat_kit_message_list.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_item.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/pop_menu/chat_kit_pop_actions.dart';
import 'package:nim_chatkit_ui/view/page/chat_setting_page.dart';
import 'package:nim_chatkit_ui/view_model/chat_view_model.dart';
import 'package:nim_conversationkit_ui/view_model/conversation_view_model.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:provider/provider.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

import '../../chat_kit_client.dart';
import '../../helper/chat_message_helper.dart';
import '../../helper/chat_navigation_cache.dart';
import '../../helper/team_announce_popup_helper.dart';
import '../../l10n/S.dart';
import '../../media/audio_player.dart';
import '../input/bottom_input_field.dart';
import '../input/emoji_panel.dart';
import '../input/quick_reply/desktop_quick_reply_editor.dart';
import '../input/quick_reply/desktop_quick_reply_management.dart';
import '../input/quick_reply/desktop_quick_reply_panel.dart';
import '../input/quick_reply/quick_reply_store.dart';
import 'chat_pin_page.dart';
import 'package:nim_teamkit_ui/view/pages/team_kit_member_profile_page.dart';

class ChatPage extends StatefulWidget {
  final String conversationId;

  final NIMConversationType conversationType;

  final NIMMessage? anchor;

  final PopMenuAction? customPopActions;

  final bool Function(ChatMessage message)? onMessageItemClick;

  final bool Function(ChatMessage message)? onMessageItemLongClick;

  final bool Function(String? userID, {bool isSelf})? onTapAvatar;

  final ChatUIConfig? chatUIConfig;

  final ChatKitMessageBuilder? messageBuilder;

  ChatPage(
      {Key? key,
      required this.conversationId,
      required this.conversationType,
      this.anchor,
      this.customPopActions,
      this.onTapAvatar,
      this.chatUIConfig,
      this.messageBuilder,
      this.onMessageItemClick,
      this.onMessageItemLongClick})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => ChatPageState();
}

class BottomOption extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback? onTap;
  final bool enable;

  const BottomOption({
    Key? key,
    required this.icon,
    required this.label,
    this.onTap,
    this.enable = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enable ? onTap : null,
      child: Column(
        children: [
          SvgPicture.asset(
            icon,
            package: kPackage,
            width: 48,
            height: 48,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              decoration: TextDecoration.none,
              fontSize: 14,
              color: '#666666'.toColor(),
            ),
          ),
        ],
      ),
    );
  }
}

class ChatPageState extends BaseState<ChatPage> with RouteAware {
  late AutoScrollController autoController;
  final GlobalKey<dynamic> _inputField = GlobalKey();

  //合并转发限制的消息数
  static const int mergedMessageLimit = 100;

  //逐条转发限制的消息数
  static const int forwardMessageLimit = 10;
  static const double _desktopQuickReplyPanelWidth = 260;
  static const int _fastScrollThreshold = 30;

  Timer? _typingTimer;

  int _remainTime = 5;

  StreamSubscription? _teamDismissSub;

  ChatUIConfig? chatUIConfig;

  bool _showAnnouncePopup = false;
  String? _announceContent;
  int? _announceTimestamp;
  String? _announceTeamId;
  String? _announceSignature;
  bool _checkingAnnouncePopup = false;
  bool _showScrollToBottomButton = false;
  bool _showDesktopQuickReplyPanel = false;
  List<QuickReplyEntry> _quickReplyEntries = const <QuickReplyEntry>[];
  bool _quickRepliesLoaded = false;
  int? _initialUnreadFromNavigation;
  int _pendingNewMessageCount = 0;
  int _speakIntervalRemain = 0;
  bool _showLoginInfoBanner = true;
  int _scrollResetVersion = 0;

  // Pin message preview
<<<<<<< HEAD
  NIMMessage? _currentPinnedMessage;
  bool _loadingPinnedMessage = false;
  StreamSubscription<NIMMessagePinNotification>? _pinSubscription;
=======
  List<NIMMessagePin> _pinnedMessages = const <NIMMessagePin>[];
  NIMMessage? _currentPinnedMessage;
  int _currentPinnedIndex = 0;
  bool _loadingPinnedMessage = false;
  StreamSubscription<NIMMessagePinNotification>? _pinSubscription;
  List<int> _lastVisibleIndices = const <int>[];
>>>>>>> 511dcb4 (置顶/消息过滤/群成员点击)
  ChatViewModel? _cachedViewModel;

  void _setTyping(BuildContext context) {
    _typingTimer?.cancel();
    _remainTime = 5;
    _typingTimer = Timer.periodic(Duration(milliseconds: 1000), (timer) {
      if (_remainTime <= 0) {
        _remainTime = 5;
        _typingTimer?.cancel();
        context.read<ChatViewModel>().resetTyping();
      } else {
        _remainTime--;
      }
    });
  }

  void _defaultAvatarTap(BuildContext tapContext, String? userId,
      {bool isSelf = false}) async {
    if (isSelf) {
      gotoMineInfoPage(tapContext);
    } else {
      if (widget.conversationType == NIMConversationType.p2p) {
        _openContactDetailFromP2P(userId!);
      } else if (widget.conversationType == NIMConversationType.team) {
        if (userId == null) {
          return;
        }
        final teamId =
            ChatKitUtils.getConversationTargetId(widget.conversationId);
        final teamResult = await NimCore.instance.teamService
            .getTeamMemberListByIds(teamId, NIMTeamType.typeNormal, [userId]);
        final isInTeam = teamResult.data?.firstOrNull?.inTeam ?? false;
        if (!isInTeam) {
          final isInContact =
              await NimCore.instance.friendService.getFriendByIds([userId]);
          if (isInContact.data == null || isInContact.data!.isEmpty) {
            ChatToast.toast(S.of(context).chatUserNotInTeam);
            return;
          }
          NavigationHelper.pushNamed(
              tapContext, RouterConstants.PATH_USER_INFO_PAGE,
              arguments: {'accId': userId});
          return;
        }
        ChatViewModel? chatViewModel;
        try {
          chatViewModel = tapContext.read<ChatViewModel>();
        } catch (_) {
          chatViewModel = null;
        }
        final restrictMemberInfo = chatViewModel?.memberInfoRestricted ?? false;
        if (restrictMemberInfo) {
          final currentAccount = getIt<IMLoginService>().userInfo?.accountId;
          final isSelfAccount =
              currentAccount != null && currentAccount == userId;
          if (!isSelfAccount) {
            return;
          }
        }
        final teamInfo = chatViewModel?.teamInfo;
        final isGroupTeam = teamInfo != null
            ? getIt<TeamProvider>().isGroupTeam(teamInfo)
            : false;
        NavigationHelper.pushPage(
          tapContext,
          (_) => TeamKitMemberProfilePage(
            teamId: teamId,
            accountId: userId,
            isGroupTeam: isGroupTeam,
          ),
        );
      } else {
        NavigationHelper.pushNamed(
            tapContext, RouterConstants.PATH_USER_INFO_PAGE,
            arguments: {'accId': userId});
      }
    }
  }

  void _openContactDetailFromP2P(String userId) {
    if (IMKitRouter.instance.enableGoRouter) {
      if (NavigationHelper.isDesktop) {
        NavigationHelper.pushNamed(
          context,
          RouterConstants.PATH_USER_INFO_PAGE,
          arguments: {'accId': userId, 'fromP2PChat': true},
        );
      } else {
        context.pushNamed(
          RouterConstants.PATH_USER_INFO_PAGE,
          extra: {'accId': userId, 'fromP2PChat': true},
        );
      }
      return;
    }

    NavigationHelper.pushNamed(
      context,
      RouterConstants.PATH_USER_INFO_PAGE,
      arguments: {'accId': userId, 'fromP2PChat': true},
    );
  }

  bool _defaultAvatarLongPress(String? userID, {bool isSelf = false}) {
    if (!isSelf) {
      final dynamic inputState = _inputField.currentState;
      if (inputState != null && userID != null) {
        inputState.addMention(userID);
        return true;
      }
    }
    return false;
  }

  List<String> _parseSensitiveWords(String? raw) {
    final source = raw?.trim();
    if (source == null || source.isEmpty) {
      return const [];
    }
    return source
        .split(RegExp(r'[\r\n]+'))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
  }

  bool _containsForbiddenWord(String? target, List<String> candidates) {
    if (target == null || target.isEmpty || candidates.isEmpty) {
      return false;
    }
    final normalizedTarget = target.toLowerCase();
    for (final word in candidates) {
      final candidate = word.toLowerCase();
      if (candidate.isNotEmpty && normalizedTarget.contains(candidate)) {
        return true;
      }
    }
    return false;
  }

  String? _resolveMuteNotice(ChatViewModel viewModel) {
    if (widget.conversationType != NIMConversationType.team) {
      return null;
    }
    final team = viewModel.teamInfo;
    if (team == null) {
      return null;
    }

    final sensitiveWords = _parseSensitiveWords(team.intro);
    final role = viewModel.myTeamRole;
    final bool isPrivileged = role == NIMTeamMemberRole.memberRoleOwner ||
        role == NIMTeamMemberRole.memberRoleManager;

    if (sensitiveWords.isNotEmpty && !isPrivileged) {
      final userNick = getIt<IMLoginService>().userInfo?.name;
      final teamNick = viewModel.myTeamNick;
      if (_containsForbiddenWord(userNick, sensitiveWords) ||
          _containsForbiddenWord(teamNick, sensitiveWords)) {
        return S.of(context).chatMuteNicknameForbiddenUser;
      }
      if (_containsForbiddenWord(team.name, sensitiveWords)) {
        return S.of(context).chatMuteNicknameForbiddenTeam;
      }
    }

    final mode = team.chatBannedMode;
    final bool groupMuted = viewModel.mute &&
        (mode == NIMTeamChatBannedMode.chatBannedModeBannedAll ||
            mode == NIMTeamChatBannedMode.chatBannedModeBannedNormal);
    if (groupMuted) {
      return S.of(context).chatMuteAllEnabled;
    }

    if (viewModel.mute) {
      return S.of(context).chatMuteYouAreMuted;
    }

    return null;
  }

  Widget _buildMutePlaceholder(String message) {
    return Container(
      color: const Color(0xffeff1f3),
      child: SafeArea(
        top: false,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Text(
            message,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF909399),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openChatSettings(BuildContext context) async {
    if (widget.conversationType == NIMConversationType.p2p) {
      final contact = context.read<ChatViewModel>().contactInfo;
      if (contact != null) {
        await NavigationHelper.pushPage(
          context,
          (context) => ChatSettingPage(contact, widget.conversationId),
        );
      }
    } else if (widget.conversationType == NIMConversationType.team) {
      final sessionId = await getSessionId(widget.conversationId);
      final result = await NavigationHelper.pushNamed(
          context, RouterConstants.PATH_TEAM_SETTING_PAGE,
          arguments: {'teamId': sessionId});
      if (result == true && mounted) {
        Navigator.pop(context);
      }
    }
  }

  void _openSecuritySettings(BuildContext context) {
    if (IMKitRouter.instance.enableGoRouter) {
      if (NavigationHelper.isDesktop) {
        NavigationHelper.pushNamed(context, ChatRouteNames.securitySettings);
      } else {
        context.pushNamed(ChatRouteNames.securitySettings);
      }
    } else {
      NavigationHelper.pushNamed(context, ChatRouteNames.securitySettings);
    }
  }

  void _openDeviceManagement(BuildContext context) {
    if (IMKitRouter.instance.enableGoRouter) {
      if (NavigationHelper.isDesktop) {
        NavigationHelper.pushNamed(context, ChatRouteNames.deviceManagement);
      } else {
        context.pushNamed(ChatRouteNames.deviceManagement);
      }
    } else {
      NavigationHelper.pushNamed(context, ChatRouteNames.deviceManagement);
    }
  }

  Widget _buildActionAvatar(ChatViewModel viewModel) {
    final bool isP2P = widget.conversationType == NIMConversationType.p2p;
    final String targetId =
        ChatKitUtils.getConversationTargetId(widget.conversationId);

    String displayName = viewModel.chatTitle;
    String colorSeed = targetId;
    String? avatarUrl;

    if (isP2P) {
      final contact = viewModel.contactInfo;
      avatarUrl = contact?.user.avatar;
      displayName = contact?.getName() ?? displayName;
      colorSeed = contact?.user.accountId ?? colorSeed;
    } else if (widget.conversationType == NIMConversationType.team) {
      avatarUrl = viewModel.teamInfo?.avatar;
      displayName = viewModel.teamInfo?.name ?? displayName;
      colorSeed = viewModel.teamInfo?.teamId ?? colorSeed;
    }

    bool isNormalAccount =
        getIt<IMLoginService>().userInfo?.gender == CustomUserType.normal;

    return ChangeNotifierProvider.value(
      value: Global.conversationViewModel!,
      child: Builder(builder: (context) {
        final bool isOnline = context.select<ConversationViewModel, bool>((vm) {
          for (final info in vm.conversationList) {
            if (info.conversation.conversationId == widget.conversationId &&
                info.conversation.type == widget.conversationType) {
              return info.isOnline;
            }
          }
          return false;
        });
        final bool showOnlineIndicator = isOnline && !isNormalAccount;
        return Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          child: Container(
            height: 36,
            color: Colors.transparent,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                CustomAvatar(
                  avatar: avatarUrl,
                  name: displayName,
                  width: 36,
                  height: 36,
                  radius: 18,
                  bgCode: CustomAvatarColor.avatarColor(content: colorSeed),
                ),
                if (showOnlineIndicator)
                  Positioned(
                    right: -1,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: '#84ED85'.toColor(),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      }),
    );
  }

  void _handleActionAvatarTap(BuildContext context) {
    if (widget.conversationType == NIMConversationType.p2p) {
      final targetId =
          ChatKitUtils.getConversationTargetId(widget.conversationId);
      if (widget.onTapAvatar != null &&
          widget.onTapAvatar!(targetId, isSelf: false)) {
        return;
      }

      final onTapAvatar = chatUIConfig?.messageClickListener?.onTapAvatar;
      if (onTapAvatar != null && onTapAvatar(targetId, isSelf: false)) {
        return;
      }

      _defaultAvatarTap(context, targetId, isSelf: false);
      return;
    }

    _openChatSettings(context);
  }

  void _maybeScheduleAnnouncePopup(ChatViewModel viewModel) {
    if (widget.conversationType != NIMConversationType.team) {
      if (_showAnnouncePopup) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) {
            return;
          }
          setState(() {
            _showAnnouncePopup = false;
          });
        });
      }
      return;
    }
    final team = viewModel.teamInfo;
    if (team == null) {
      return;
    }
    final signature =
        '${team.teamId}_${team.announcement ?? ''}_${team.serverExtension ?? ''}';
    if (_announceSignature == signature) {
      return;
    }
    _announceSignature = signature;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _evaluateAnnouncePopup(team);
    });
  }

  Future<void> _evaluateAnnouncePopup(NIMTeam team) async {
    if (_checkingAnnouncePopup) {
      return;
    }
    _checkingAnnouncePopup = true;
    try {
      final extension = team.serverExtension;
      final popupEnabled = TeamAnnouncePopupHelper.isPopupEnabled(extension);
      final announcement = team.announcement?.trim();
      final serverTimestamp =
          TeamAnnouncePopupHelper.serverTimestamp(extension);

      if (!popupEnabled || announcement == null || announcement.isEmpty) {
        if (_showAnnouncePopup && mounted) {
          setState(() {
            _showAnnouncePopup = false;
          });
        }
        return;
      }

      if (serverTimestamp == null || serverTimestamp <= 0) {
        if (_showAnnouncePopup && mounted) {
          setState(() {
            _showAnnouncePopup = false;
          });
        }
        return;
      }

      final cachedTimestamp =
          await TeamAnnouncePopupHelper.getCachedTimestamp(team.teamId);

      if (!mounted) {
        return;
      }

      if (serverTimestamp > cachedTimestamp) {
        setState(() {
          _showAnnouncePopup = true;
          _announceContent = announcement;
          _announceTimestamp = serverTimestamp;
          _announceTeamId = team.teamId;
        });
      } else if (_showAnnouncePopup) {
        setState(() {
          _showAnnouncePopup = false;
        });
      }
    } finally {
      _checkingAnnouncePopup = false;
    }
  }

  Future<void> _dismissAnnouncePopup({bool persist = true}) async {
    final teamId = _announceTeamId;
    final timestamp = _announceTimestamp;
    if (persist && teamId != null && timestamp != null) {
      await TeamAnnouncePopupHelper.cacheTimestamp(teamId, timestamp);
    }
    if (!mounted) {
      return;
    }
    if (_showAnnouncePopup) {
      setState(() {
        _showAnnouncePopup = false;
      });
    }
  }

  Widget? _buildLoginInfoBanner(ChatViewModel viewModel) {
    if (!_showLoginInfoBanner) return null;
    if (widget.conversationType != NIMConversationType.p2p) return null;
    if (getIt<IMLoginService>().userInfo?.gender != CustomUserType.admin)
      return null;

    final user = viewModel.contactInfo?.user;
    if (user == null) return null;

    final birthday = int.tryParse(user.birthday ?? '0') ?? 0;
    if (birthday == 0) return null;

    String? location;
    try {
      final rawSign = user.sign;
      if (rawSign != null && rawSign.isNotEmpty) {
        final decodedBytes = base64.decode(rawSign);
        final decodedJson = utf8.decode(decodedBytes);
        final Map<String, dynamic> signMap = jsonDecode(decodedJson);
        final ip = signMap['ip'];
        final loc = signMap['loc'];
        if (ip is String && ip.isNotEmpty) {
          location = ip;
        }
        if (loc is String && loc.isNotEmpty) {
          location = location == null ? loc : "$location-$loc";
        }
      }
    } catch (_) {
      location = null;
    }

    if (location == null) return null;

    return Container(
      width: double.infinity,
      color: const Color(0xFFFEE3E3),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              S.of(context).chatLastLoginInfo(location),
              style: const TextStyle(color: Colors.red, fontSize: 14),
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                _showLoginInfoBanner = false;
              });
            },
            child: const Icon(Icons.close, color: Colors.grey, size: 20),
          )
        ],
      ),
    );
  }

  Widget _buildAnnouncePopup() {
    final content = _announceContent ?? '';
    const double announceFontSize = 13;
    const double announceLineHeight = 1.4;
    const int announceMaxLines = 10;
    final double maxContentHeight =
        announceFontSize * announceLineHeight * announceMaxLines;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [
        BoxShadow(
          color: Colors.black12,
          blurRadius: 4,
          offset: Offset(0, 2),
        )
      ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                S.of(context).chatAnnouncementTitle,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF333333),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => _dismissAnnouncePopup(persist: false),
                child: const Icon(
                  Icons.close,
                  size: 18,
                  color: Color(0xFF999999),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxContentHeight),
            child: Scrollbar(
              thumbVisibility: true,
              child: SingleChildScrollView(
                primary: true,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        content,
                        style: const TextStyle(
                          fontSize: announceFontSize,
                          height: announceLineHeight,
                          color: Color(0xFF4C4C4C),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _dismissAnnouncePopup,
              child: Text(S.of(context).chatAnnouncementIKnow),
            ),
          ),
        ],
      ),
    );
  }

  ///设置正在聊天的账号
  void _setChattingAccount() {
    ChatMessageRepo.setChattingAccount(
        null, widget.conversationType, widget.conversationId);
  }

  Future<String> getSessionId(String conversationId) async {
    return (await NimCore.instance.conversationIdUtil
            .conversationTargetId(conversationId))
        .data!;
  }

  ///清除正在聊天的账号
  void _clearChattingAccount() async {
    ChatMessageRepo.clearChattingAccountWithId(
        null, widget.conversationType, widget.conversationId);
  }

  bool hasShowTeamDismissDialog = false;
  static const double _scrollOffsetThreshold = 120;

  @override
  void initState() {
    super.initState();
    _initialUnreadFromNavigation =
        ChatNavigationCache.takePendingInitialUnread();
    chatUIConfig = widget.chatUIConfig ?? ChatKitClient.instance.chatUIConfig;
    autoController = AutoScrollController(
      viewportBoundaryGetter: () =>
          Rect.fromLTRB(0, 0, 0, MediaQuery.of(context).padding.bottom),
      axis: Axis.vertical,
    );
    autoController.addListener(_handleScrollChange);
    ChatKitClient.instance.registerRevokedMessage();
    if (widget.conversationType == NIMConversationType.team) {
      _teamDismissSub =
          NimCore.instance.messageService.onReceiveMessages.listen((event) {
        for (var msg in event) {
          if (_isTeamDisMessageNotify(msg)) {
            _showTeamDismissDialog();
            break;
          } else if (_isTeamKickedMessageNotify(msg)) {
            _showTeamKickedDialog();
            break;
          }
        }
      });
    }
    _setChattingAccount();
    Future.delayed(Duration.zero, () {
      IMKitRouter.instance.routeObserver
          .subscribe(this, ModalRoute.of(context)!);
    });
    if (NavigationHelper.isDesktop) {
      _initQuickReplyPreferences();
    }
    if (IMKitClient.enablePin) {
      _loadPinnedMessagePreview();
      _pinSubscription = NimCore
          .instance.messageService.onMessagePinNotification
          .listen((event) {
        _loadPinnedMessagePreview();
      });
    }
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _preloadStickers();
      }
    });
  }

  void _preloadStickers() {
    for (final pack in EmojiPanel.stickerPacks) {
      // Preload cover
      AssetLottie(
        pack.cover,
        package: kPackage,
        decoder: LottieComposition.decodeGZip,
      ).load();

      // Preload stickers
      for (var i = 1; i <= pack.count; i++) {
        final path = '${pack.path}/$i.tgs';
        AssetLottie(
          path,
          package: kPackage,
          decoder: LottieComposition.decodeGZip,
        ).load();
      }
    }
  }

  bool _isTeamDisMessageNotify(NIMMessage msg) {
    if (msg.conversationId == widget.conversationId &&
        msg.messageType == NIMMessageType.notification) {
      NIMMessageNotificationAttachment attachment =
          msg.attachment as NIMMessageNotificationAttachment;
      if (attachment.type == NIMMessageNotificationType.teamDismiss &&
          msg.senderId != getIt<IMLoginService>().userInfo?.accountId) {
        return true;
      }
    }
    return false;
  }

  ///是否是被踢出群的通知
  bool _isTeamKickedMessageNotify(NIMMessage msg) {
    if (msg.conversationId == widget.conversationId &&
        msg.messageType == NIMMessageType.notification) {
      NIMMessageNotificationAttachment attachment =
          msg.attachment as NIMMessageNotificationAttachment;
      if (attachment.type == NIMMessageNotificationType.teamKick) {
        if (attachment.targetIds
                ?.contains(getIt<IMLoginService>().userInfo?.accountId) ==
            true) {
          return true;
        }
      }
    }
    return false;
  }

  void _showTeamDismissDialog() {
    showCommonDialog(
            context: GlobalKey().currentContext ?? context,
            title: S.of().chatTeamBeRemovedTitle,
            content: S.of().chatTeamBeRemovedContent,
            showNavigate: false)
        .then((value) {
      if (value == true) {
        _onTeamDismissOrKicked();
      }
    });
  }

  ///显示被踢的确认弹框
  void _showTeamKickedDialog() {
    showCommonDialog(
            context: GlobalKey().currentContext ?? context,
            title: S.of().chatTeamBeRemovedTitle,
            content: S.of().chatTeamHaveBeenKick,
            showNavigate: false)
        .then((value) {
      if (value == true) {
        _onTeamDismissOrKicked();
      }
    });
  }

  ///踢出群后的处理逻辑
  void _onTeamDismissOrKicked() {
    if (widget.chatUIConfig?.onTeamDismissOrLeave?.call() == true) {
      return;
    }
    Navigator.popUntil(context, ModalRoute.withName('/'));
  }

  @override
  void onAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
    }
    super.onAppLifecycleState(state);
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    ChatAudioPlayer.instance.release();
    _teamDismissSub?.cancel();
    _clearChattingAccount();
    autoController.removeListener(_handleScrollChange);
    IMKitRouter.instance.routeObserver.unsubscribe(this);
    _pinSubscription?.cancel();
    super.dispose();
  }

  @override
  void didPopNext() {
    if (NIMChatCache.instance.currentChatSession?.conversationId !=
            widget.conversationId ||
        NIMChatCache.instance.currentChatSession?.conversationType !=
            widget.conversationType) {
      _setChattingAccount();
    }
    super.didPopNext();
  }

  void _mergedForward(BuildContext context) {
    //判断网络
    if (!checkNetwork()) {
      return;
    }
    var selectedMessages = context.read<ChatViewModel>().selectedMessages;
    //判断选择消息的数量
    if (selectedMessages.length > mergedMessageLimit) {
      ChatToast.toast(S
          .of(context)
          .chatMessageMergedForwardLimitOut(mergedMessageLimit.toString()));
      return;
    }
    //判断不能合并转发的
    // 1. 消息深度超过最大深度
    // 2. 消息发送失败
    // 3. 消息正在发送
    var cannotMergeMessage = selectedMessages.where((e) {
      if (MergeMessageHelper.getMergedMessageDepth(e) >=
          MergedMessage.defaultMaxDepth) {
        return true;
      }
      return e.sendingState == NIMMessageSendingState.failed ||
          e.messageType == NIMMessageType.call ||
          e.sendingState == NIMMessageSendingState.sending;
    }).toList();
    if (cannotMergeMessage.isNotEmpty) {
      showCommonDialog(
              context: context,
              content: S.of(context).chatMessageHaveCannotForwardMessages)
          .then((value) {
        if (value == true) {
          context
              .read<ChatViewModel>()
              .removeSelectedMessages(cannotMergeMessage);
        }
      });
      return;
    }
    if (context.read<ChatViewModel>().selectedMessages.isEmpty) {
      return;
    }

    // 处理合并转发
    var sessionName = context.read<ChatViewModel>().chatTitle;
    ChatMessageHelper.showForwardSelector(context, (conversationId,
        {String? postScript, bool? isLastUser}) {
      context.read<ChatViewModel>().mergedMessageForward(conversationId,
          postScript: postScript,
          errorToast: S.of(context).chatMessageMergeMessageError,
          exitMultiMode: isLastUser == true);
    }, sessionName: sessionName, type: ForwardType.merge);
  }

  void _forwardOneByOne(BuildContext context) {
    //判断网络
    if (!checkNetwork()) {
      return;
    }
    var selectedMessages = context.read<ChatViewModel>().selectedMessages;
    if (selectedMessages.length > forwardMessageLimit) {
      ChatToast.toast(S
          .of(context)
          .chatMessageForwardOneByOneLimitOut(forwardMessageLimit.toString()));
      return;
    }

    //判断有不能转发的消息
    // 1. 消息发送失败
    // 2. 消息正在发送
    // 3. 消息是语音消息
    var cannotMergeMessage = selectedMessages.where((e) {
      return e.sendingState == NIMMessageSendingState.failed ||
          e.sendingState == NIMMessageSendingState.sending ||
          e.messageType == NIMMessageType.call ||
          e.messageType == NIMMessageType.audio;
    }).toList();
    if (cannotMergeMessage.isNotEmpty) {
      showCommonDialog(
              context: context,
              content: S.of(context).chatMessageHaveCannotForwardMessages)
          .then((value) {
        if (value == true) {
          context
              .read<ChatViewModel>()
              .removeSelectedMessages(cannotMergeMessage);
        }
      });
      return;
    }
    if (context.read<ChatViewModel>().selectedMessages.isEmpty) {
      return;
    }
    var sessionName = context.read<ChatViewModel>().chatTitle;
    ChatMessageHelper.showForwardSelector(context, (conversationId,
        {String? postScript, bool? isLastUser}) {
      context.read<ChatViewModel>().forwardMessageOneByOne(conversationId,
          postScript: postScript, exitMultiMode: isLastUser == true);
    }, sessionName: sessionName, type: ForwardType.oneByOne);
  }

  void _deleteMessageOneByOne(BuildContext context) {
    //提前判断网络
    if (!checkNetwork()) {
      return;
    }
    showCommonDialog(
            context: context,
            title: S.of().chatMessageActionDelete,
            content: S.of().chatMessageDeleteConfirm)
        .then((value) => {
              if (value ?? false)
                context.read<ChatViewModel>().deleteMessageOneByOne()
            });
  }

  void _handleScrollChange() {
    if (!mounted || !autoController.hasClients) {
      return;
    }
    final double offset = autoController.offset;
    final bool shouldShow = offset > _scrollOffsetThreshold;
    if (shouldShow != _showScrollToBottomButton) {
      setState(() {
        _showScrollToBottomButton = shouldShow;
      });
    }
  }

  Future<void> _loadAllNewerMessages(ChatViewModel viewModel) async {
    if (!viewModel.hasMoreNewerMessages) {
      return;
    }

    var attempts = 0;
    while (mounted && viewModel.hasMoreNewerMessages && attempts < 20) {
      if (!viewModel.isLoading) {
        viewModel.fetchMoreMessage(NIMQueryDirection.asc);
      }

      await Future.delayed(const Duration(milliseconds: 50));

      var waitSpins = 0;
      while (mounted && viewModel.isLoading && waitSpins < 40) {
        await Future.delayed(const Duration(milliseconds: 50));
        waitSpins++;
      }

      attempts++;
    }
  }

  Future<void> _scrollToLatest(BuildContext ctx) async {
    if (!autoController.hasClients) {
      return;
    }

    final viewModel = ctx.read<ChatViewModel>();

    final bool shouldFastScroll =
        _pendingNewMessageCount > _fastScrollThreshold ||
            (viewModel.hasMoreNewerMessages &&
                viewModel.messageList.length > _fastScrollThreshold);

    if (shouldFastScroll) {
      setState(() {
        _pendingNewMessageCount = 0;
        _showScrollToBottomButton = false;
        _scrollResetVersion++;
      });
      await viewModel.fastJumpToLatest();
      if (!mounted || !autoController.hasClients) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && autoController.hasClients) {
          autoController.jumpTo(0);
        }
      });
      return;
    }

    await viewModel.loadAllNewerUntilEnd();

    if (!mounted || !autoController.hasClients) {
      return;
    }

    await autoController.animateTo(0,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  void _handlePendingNewMessageCountChanged(int count) {
    if (!mounted || _pendingNewMessageCount == count) {
      return;
    }
    setState(() {
      _pendingNewMessageCount = count;
    });
  }

  void _handleSpeakIntervalStateChange(int remainSeconds) {
    if (!mounted || _speakIntervalRemain == remainSeconds) {
      return;
    }
    setState(() {
      _speakIntervalRemain = remainSeconds;
    });
  }

  Widget _buildScrollToBottomButton(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            Icons.arrow_downward,
            color: primary,
          ),
        ),
        if (_pendingNewMessageCount > 0)
          Positioned(
            top: -6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Text(
                _pendingNewMessageCount > 99
                    ? '99+'
                    : _pendingNewMessageCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _loadPinnedMessagePreview() async {
    if (_loadingPinnedMessage || !IMKitClient.enablePin) {
      return;
    }
    _loadingPinnedMessage = true;
    try {
      final result = await NimCore.instance.messageService
          .getPinnedMessageList(conversationId: widget.conversationId);
      if (!mounted) {
        return;
      }

      if (!result.isSuccess || result.data?.isEmpty != false) {
        setState(() {
<<<<<<< HEAD
          _currentPinnedMessage = null;
        });
=======
          _pinnedMessages = const <NIMMessagePin>[];
          _currentPinnedMessage = null;
          _currentPinnedIndex = 0;
        });
        _scheduleVisibleIndicesRefresh();
>>>>>>> 511dcb4 (置顶/消息过滤/群成员点击)
        return;
      }

      final sorted = [...result.data!]..sort((a, b) {
          final left =
              a.messageRefer?.createTime ?? a.createTime ?? a.updateTime ?? 0;
          final right =
              b.messageRefer?.createTime ?? b.createTime ?? b.updateTime ?? 0;
<<<<<<< HEAD
          return right.compareTo(left); // 按消息时间降序，最新优先
        });

      NIMMessage? latestPinnedMessage;
      final latestRefer = sorted.first.messageRefer;
      if (latestRefer != null) {
        final msgRes = await NimCore.instance.messageService
            .getMessageListByRefers(messageRefers: [latestRefer]);
        if (msgRes.isSuccess && msgRes.data?.isNotEmpty == true) {
          latestPinnedMessage = msgRes.data!.first;
        }
      }

      setState(() {
        _currentPinnedMessage = latestPinnedMessage;
      });
=======
          return left.compareTo(right); // 按消息时间升序
        });

      setState(() {
        _pinnedMessages = sorted;
        _currentPinnedIndex = 0;
      });
      _scheduleVisibleIndicesRefresh();
>>>>>>> 511dcb4 (置顶/消息过滤/群成员点击)
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
<<<<<<< HEAD
        _currentPinnedMessage = null;
      });
=======
        _pinnedMessages = const <NIMMessagePin>[];
        _currentPinnedMessage = null;
        _currentPinnedIndex = 0;
      });
      _scheduleVisibleIndicesRefresh();
>>>>>>> 511dcb4 (置顶/消息过滤/群成员点击)
    } finally {
      _loadingPinnedMessage = false;
    }
  }

<<<<<<< HEAD
=======
  void _scheduleVisibleIndicesRefresh({ChatViewModel? viewModel}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _handleVisibleIndicesChanged(_lastVisibleIndices,
            viewModel: viewModel ?? _cachedViewModel);
      }
    });
  }

>>>>>>> 511dcb4 (置顶/消息过滤/群成员点击)
  int _findMessageIndex(List<ChatMessage> messages, NIMMessage target) {
    final clientId = target.messageClientId;
    if (clientId?.isNotEmpty == true) {
      final index = messages.indexWhere(
          (element) => element.nimMessage.messageClientId == clientId);
      if (index >= 0) {
        return index;
      }
    }

    final serverId = target.messageServerId;
    if (serverId != null && serverId.isNotEmpty && serverId != '0') {
      final index = messages.indexWhere(
          (element) => element.nimMessage.messageServerId == serverId);
      if (index >= 0) {
        return index;
      }
    }

    return messages.indexWhere((element) {
      final message = element.nimMessage;
      return message.createTime == target.createTime &&
          message.senderId == target.senderId;
    });
  }

  int? _findMessageIndexByRefer(
      NIMMessageRefer? refer, List<ChatMessage> messages) {
    if (refer == null) {
      return null;
    }

    if (refer.messageClientId?.isNotEmpty == true) {
      final idx = messages.indexWhere((element) =>
          element.nimMessage.messageClientId == refer.messageClientId);
      if (idx >= 0) {
        return idx;
      }
    }

    if (refer.messageServerId?.isNotEmpty == true) {
      final idx = messages.indexWhere((element) =>
          element.nimMessage.messageServerId == refer.messageServerId);
      if (idx >= 0) {
        return idx;
      }
    }

    final targetCreateTime = refer.createTime;
    final targetSenderId = refer.senderId;
    if (targetCreateTime != null && targetSenderId != null) {
      final idx = messages.indexWhere((element) {
        final message = element.nimMessage;
        return message.createTime == targetCreateTime &&
            message.senderId == targetSenderId;
      });
      if (idx >= 0) {
        return idx;
      }
    }

    return null;
  }

  Future<void> _scrollToPinnedMessage(NIMMessage message,
      {ChatViewModel? viewModel}) async {
    final vm = viewModel ?? _cachedViewModel;
    if (vm == null) {
      return;
    }

    Future<bool> tryScroll() async {
      final messages = vm.messageList;
      final index = _findMessageIndex(messages, message);
      if (index < 0) {
        return false;
      }
      try {
        await autoController.scrollToIndex(index,
            preferPosition: AutoScrollPosition.middle);
        await autoController.highlight(index);
      } catch (_) {}
      return true;
    }

    if (await tryScroll()) {
      return;
    }

    await vm.loadMessageWithAnchor(message);

    for (var attempt = 0; attempt < 20; attempt++) {
      await Future.delayed(const Duration(milliseconds: 80));
      if (!mounted) {
        return;
      }
      if (await tryScroll()) {
        return;
      }
    }
  }

<<<<<<< HEAD
=======
  void _handleVisibleIndicesChanged(List<int> indices,
      {ChatViewModel? viewModel}) {
    if (!mounted) {
      return;
    }
    _lastVisibleIndices = indices;

    final vm = viewModel ?? _cachedViewModel;
    if (vm == null) {
      return;
    }
    final messages = vm.messageList;

    if (_pinnedMessages.isEmpty || messages.isEmpty) {
      if (_currentPinnedMessage != null) {
        setState(() {
          _currentPinnedMessage = null;
        });
      }
      return;
    }

    final int visibleMax = indices.isEmpty
        ? -1
        : indices.reduce((value, element) => value > element ? value : element);

    int? targetPinnedListIndex;
    int? targetMessageIndex;
    for (var i = 0; i < _pinnedMessages.length; i++) {
      final pin = _pinnedMessages[i];
      final idx = _findMessageIndexByRefer(pin.messageRefer, messages);
      if (idx == null) {
        continue;
      }
      if (idx > visibleMax) {
        if (targetMessageIndex == null || idx < targetMessageIndex) {
          targetMessageIndex = idx;
          targetPinnedListIndex = i;
        }
      }
    }

    if (targetPinnedListIndex == null || targetMessageIndex == null) {
      // 没有找到“视窗上方”的置顶，也不清空；初次加载则选择列表里第一个可见的置顶
      if (_currentPinnedMessage == null) {
        for (var i = 0; i < _pinnedMessages.length; i++) {
          final pin = _pinnedMessages[i];
          final idx = _findMessageIndexByRefer(pin.messageRefer, messages);
          if (idx != null) {
            setState(() {
              _currentPinnedMessage = messages[idx].nimMessage;
              _currentPinnedIndex = i;
            });
            break;
          }
        }
      }
      return;
    }

    final selectedMessage = messages[targetMessageIndex].nimMessage;
    if (_currentPinnedMessage != selectedMessage ||
        _currentPinnedIndex != targetPinnedListIndex) {
      setState(() {
        _currentPinnedMessage = selectedMessage;
        _currentPinnedIndex = targetPinnedListIndex!;
      });
    }
  }

>>>>>>> 511dcb4 (置顶/消息过滤/群成员点击)
  Future<void> _handlePinnedMessageTap() async {
    final message = _currentPinnedMessage;
    if (message == null) {
      return;
    }

    await _scrollToPinnedMessage(message, viewModel: _cachedViewModel);
  }

  Future<void> _openPinnedListPage() async {
    final vm = _cachedViewModel;
    if (vm == null) {
      return;
    }
    await NavigationHelper.pushPage(
      context,
      (_) => ChatPinPage(
        conversationId: widget.conversationId,
        conversationType: widget.conversationType,
        chatTitle: vm.chatTitle,
        chatUIConfig: chatUIConfig,
        messageBuilder: widget.messageBuilder,
      ),
    );
  }

  Widget? _buildPinnedMessageBanner() {
    final message = _currentPinnedMessage;
    if (message == null) {
      return null;
    }

    final brief = ChatMessageHelper.getMessageBrief(message);
<<<<<<< HEAD
=======
    final pinCount = _pinnedMessages.length;
>>>>>>> 511dcb4 (置顶/消息过滤/群成员点击)

    Widget _buildPinIndicator() {
      const double indicatorWidth = 4;
      const double indicatorHeight = 32;
<<<<<<< HEAD

      return Container(
        width: indicatorWidth,
        height: indicatorHeight,
        decoration: BoxDecoration(
          color: const Color(0xFF1677FF),
          borderRadius: BorderRadius.circular(indicatorWidth / 2),
=======
      const double segmentSpacing = 3;

      if (pinCount <= 0) {
        return const SizedBox(width: indicatorWidth);
      }

      final int segments = (pinCount == 1 || pinCount >= 5) ? 1 : pinCount;
      final double totalSpacing = segmentSpacing * (segments - 1);
      final double segmentHeight =
          segments > 0 ? (indicatorHeight - totalSpacing) / segments : 0;
      final int currentSegmentIndex =
          segments == 0 ? 0 : (_currentPinnedIndex % segments);

      Color _segmentColor(int index) {
        return index == currentSegmentIndex
            ? const Color(0xFF1677FF)
            : const Color(0xFFE5E6EB);
      }

      if (segments == 1) {
        return Container(
          width: indicatorWidth,
          height: indicatorHeight,
          decoration: BoxDecoration(
            color: _segmentColor(0),
            borderRadius: BorderRadius.circular(indicatorWidth / 2),
          ),
        );
      }

      return SizedBox(
        width: indicatorWidth,
        height: indicatorHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(segments, (index) {
            final bool isLast = index == segments - 1;
            return Container(
              width: indicatorWidth,
              height: segmentHeight,
              margin: EdgeInsets.only(bottom: isLast ? 0 : segmentSpacing),
              decoration: BoxDecoration(
                color: _segmentColor(index),
                borderRadius: BorderRadius.circular(indicatorWidth / 2),
              ),
            );
          }),
>>>>>>> 511dcb4 (置顶/消息过滤/群成员点击)
        ),
      );
    }

    return Material(
      color: Colors.white,
      elevation: 0,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: _handlePinnedMessageTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          width: double.infinity,
          height: 68,
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
            border: Border.all(color: const Color(0xFFE5E6EB)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildPinIndicator(),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      S.of(context).chatPinnedMessageTitle,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1677FF),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      brief,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF4C4C4C),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _openPinnedListPage,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(Icons.format_list_bulleted_outlined,
                    size: 20, color: Color(0xFFB3B7BC)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _initQuickReplyPreferences() async {
    await _ensureQuickRepliesLoaded();
    final visible = await DesktopQuickReplyStore.instance.loadPanelVisible();
    if (!mounted) {
      return;
    }
    setState(() {
      _showDesktopQuickReplyPanel = visible;
    });
  }

  Future<void> _ensureQuickRepliesLoaded() async {
    if (_quickRepliesLoaded) {
      return;
    }
    final entries = await DesktopQuickReplyStore.instance.loadEntries();
    if (!mounted) {
      return;
    }
    setState(() {
      _quickReplyEntries = entries;
      _quickRepliesLoaded = true;
    });
  }

  Future<void> _updateQuickReplies(List<QuickReplyEntry> next) async {
    if (!mounted) {
      return;
    }
    setState(() {
      _quickReplyEntries = next;
      _quickRepliesLoaded = true;
    });
    await DesktopQuickReplyStore.instance.saveEntries(next);
  }

  void _handleQuickReplyVisibilityChange(bool visible) {
    if (!NavigationHelper.isDesktop) {
      return;
    }
    if (visible) {
      _ensureQuickRepliesLoaded();
    }
    if (mounted) {
      setState(() {
        _showDesktopQuickReplyPanel = visible;
      });
    }
    DesktopQuickReplyStore.instance.savePanelVisible(visible);
  }

  Future<void> _handleQuickReplyAdd() async {
    await _ensureQuickRepliesLoaded();
    final QuickReplyEntry? result = await showDesktopQuickReplyEditor(context);
    if (result == null) {
      return;
    }
    await _updateQuickReplies([..._quickReplyEntries, result]);
  }

  Future<void> _handleQuickReplyEdit(QuickReplyEntry entry) async {
    await _ensureQuickRepliesLoaded();
    final QuickReplyEntry? result =
        await showDesktopQuickReplyEditor(context, entry: entry);
    if (result == null) {
      return;
    }
    final next =
        _quickReplyEntries.map((e) => e.id == result.id ? result : e).toList();
    await _updateQuickReplies(next);
  }

  Future<void> _handleQuickReplyDelete(QuickReplyEntry entry) async {
    if (!await _confirmDeleteQuickReply(entry)) {
      return;
    }
    final next =
        _quickReplyEntries.where((element) => element.id != entry.id).toList();
    await _updateQuickReplies(next);
  }

  void _applyQuickReplyEntry(QuickReplyEntry entry) {
    final state = _inputField.currentState;
    if (state is BottomInputFieldState) {
      state.applyQuickReply(entry.contents);
    }
  }

  void _sendQuickReplyEntry(QuickReplyEntry entry) {
    final state = _inputField.currentState;
    if (state is BottomInputFieldState) {
      unawaited(state.sendQuickReply(entry.contents));
    }
  }

  Future<void> _openQuickReplyManagement() async {
    await _ensureQuickRepliesLoaded();
    await showDesktopQuickReplyManagementDialog(context);
    final entries = await DesktopQuickReplyStore.instance.loadEntries();
    if (!mounted) {
      return;
    }
    setState(() {
      _quickReplyEntries = entries;
      _quickRepliesLoaded = true;
    });
  }

  Future<bool> _confirmDeleteQuickReply(QuickReplyEntry entry) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(S.of(context).quickReplyDeleteTitle),
            content:
                Text(S.of(context).quickReplyDeleteConfirm(entry.title ?? '')),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(S.of(context).messageCancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(S.of(context).chatMessageActionDelete),
              ),
            ],
          ),
        ) ??
        false;
    return confirmed;
  }

  Widget _buildSystemAccountFooter(BuildContext context) {
    return Container(
      color: const Color(0xffeff1f3),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.black,
                    textStyle: const TextStyle(fontSize: 15),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => _openSecuritySettings(context),
                  child: Text(S.of(context).chatSystemSecuritySettings),
                ),
              ),
              Container(
                width: 1,
                margin: const EdgeInsets.symmetric(vertical: 12),
                color: const Color(0xffd8eae4),
              ),
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.black,
                    textStyle: const TextStyle(fontSize: 15),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => _openDeviceManagement(context),
                  child: Text(S.of(context).chatSystemOnlineDevices),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String offlineText(String? birthday) {
    final time = int.tryParse(birthday ?? '0') ?? 0;
    if (time == 0) {
      return S.of(context).chatUserOffline;
    }
    final dateFormtter = DateFormat("yyyy-MM-dd HH:mm");
    final dateTime = DateTime.fromMillisecondsSinceEpoch(time * 1000);
    final formatted = dateFormtter.format(dateTime);
    return S.of(context).chatUserLastOnline(formatted);
  }

  @override
  Widget build(BuildContext context) {
    if (NIMChatCache.instance.currentChatSession?.conversationId !=
            widget.conversationId ||
        NIMChatCache.instance.currentChatSession?.conversationType !=
            widget.conversationType) {
      _setChattingAccount();
    }

    return ChangeNotifierProvider.value(
      value: Global.conversationViewModel!,
      child: ChangeNotifierProvider(
          create: (context) =>
              ChatViewModel(widget.conversationId, widget.conversationType),
          builder: (context, wg) {
            final chatViewModel = context.watch<ChatViewModel>();
            _cachedViewModel = chatViewModel;
            final Widget? loginInfoBanner =
                _buildLoginInfoBanner(chatViewModel);
            final Widget? pinnedBanner = _buildPinnedMessageBanner();
            String title;
            String inputHint = chatViewModel.chatTitle;
            if (chatViewModel.isTyping) {
              _setTyping(context);
              title = S.of(context).chatIsTyping;
            } else {
              title = inputHint;
            }
            bool haveSelectedMessage =
                chatViewModel.selectedMessages.isNotEmpty;
            final String? muteNotice = _resolveMuteNotice(chatViewModel);
            final bool speakIntervalLimited = _speakIntervalRemain > 0;
            final String? inputBlockNotice = muteNotice ??
                (speakIntervalLimited
                    ? S
                        .of(context)
                        .chatSpeakIntervalCountdown(_speakIntervalRemain)
                    : null);

            _maybeScheduleAnnouncePopup(chatViewModel);

            final bool isP2PConversation =
                widget.conversationType == NIMConversationType.p2p;
            final bool isDesktopLayout = NavigationHelper.isDesktop;
            final bool isSystemAccount = isP2PConversation &&
                chatViewModel.contactInfo?.user.gender == CustomUserType.system;
            final bool showEarIcon = !chatViewModel.voiceFromSpeaker;
            final Widget earIconWidget = SvgPicture.asset(
              "images/ic_ear.svg",
              package: kPackage,
              width: 18,
              height: 18,
            );

            String? statusLabel;
            Color? statusColor;
            if (isP2PConversation) {
              final bool isOnline =
                  context.select<ConversationViewModel, bool>((vm) {
                for (final info in vm.conversationList) {
                  if (info.conversation.conversationId ==
                          widget.conversationId &&
                      info.conversation.type == widget.conversationType) {
                    return info.isOnline;
                  }
                }
                return false;
              });
              statusLabel = (isOnline
                      ? S.of(context).chatUserOnline
                      : offlineText(chatViewModel.contactInfo?.user.birthday))
                  .replaceAll('[', '')
                  .replaceAll(']', '');
              bool isNormalAccount =
                  (getIt<IMLoginService>().userInfo?.gender ??
                          CustomUserType.normal) ==
                      CustomUserType.normal;
              if (isNormalAccount) {
                statusLabel = '';
              }
              if ((chatViewModel.contactInfo?.user.gender ??
                      CustomUserType.system) ==
                  CustomUserType.system) {
                statusLabel = null;
              }
              statusColor = isOnline
                  ? Theme.of(context).primaryColor
                  : const Color(0xFF999999);

              final enterpriseAccount = EnterpriseAccount.fromJson(jsonDecode(
                  chatViewModel.contactInfo?.user.email.or('{}') ?? '{}'));
              if (enterpriseAccount != null) {
                statusLabel = '@${enterpriseAccount.enterprise}';
                statusColor = const Color(0xFFF59A23);
              }
            }

            final TextStyle titleTextStyle = const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: CommonColors.color_333333,
            );

            final TextStyle statusTextStyle = (Theme.of(context)
                        .textTheme
                        .bodySmall ??
                    const TextStyle(fontSize: 12))
                .copyWith(color: statusColor ?? Theme.of(context).primaryColor);

            final bool showSystemBadge = isSystemAccount;
            final Widget titleLabel = showSystemBadge
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFE6605C),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SvgPicture.asset(
                        'images/admin.svg',
                        package: 'nim_chatkit_ui',
                        width: 20,
                        height: 20,
                      ),
                    ],
                  )
                : Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  );

            final List<Widget> titleColumnChildren = <Widget>[
              titleLabel,
            ];

            if (statusLabel != null) {
              titleColumnChildren.add(const SizedBox(height: 4));
              titleColumnChildren.add(Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    statusLabel,
                    style: statusTextStyle,
                  ),
                  if (showEarIcon) ...[
                    const SizedBox(width: 8),
                    earIconWidget,
                  ],
                ],
              ));
            } else if (showEarIcon) {
              titleColumnChildren.add(const SizedBox(height: 4));
              titleColumnChildren.add(earIconWidget);
            }

            final Widget appBarTitle = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: titleColumnChildren,
            );

            // 检查群组有效性
            if (widget.conversationType == NIMConversationType.team &&
                chatViewModel.teamInfo != null &&
                chatViewModel.teamInfo!.isValidTeam == false &&
                !hasShowTeamDismissDialog) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _showTeamDismissDialog();
              });
              hasShowTeamDismissDialog = true;
            }
            return PopScope(
                child: Scaffold(
                    backgroundColor: Colors.white,
                    appBar: AppBar(
                      backgroundColor: Colors.white,
                      surfaceTintColor: Colors.white,
                      elevation: 1,
                      centerTitle: true,
                      title: appBarTitle,
                      actions: [
                        if (chatViewModel.isMultiSelected)
                          TextButton(
                            onPressed: () {
                              context.read<ChatViewModel>().isMultiSelected =
                                  false;
                            },
                            child: Text(
                              S.of(context).messageCancel,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 16,
                                color: '#333333'.toColor(),
                              ),
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _handleActionAvatarTap(context),
                              child: _buildActionAvatar(chatViewModel),
                            ),
                          ),
                      ],
                    ),
                    body: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!hasNetWork) NoNetWorkTip(),
                            if (loginInfoBanner != null) loginInfoBanner,
                            if (_showAnnouncePopup)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _buildAnnouncePopup(),
                              ),
                            if (pinnedBanner != null) pinnedBanner,
                            Expanded(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Stack(
                                      children: [
                                        GestureDetector(
                                          onTap: () {
                                            if (!context
                                                .read<ChatViewModel>()
                                                .isMultiSelected) {
                                              final dynamic inputState =
                                                  _inputField.currentState;
                                              inputState?.hideAllPanel();
                                            }
                                          },
                                          child: ChatKitMessageList(
                                            scrollController: autoController,
                                            resetVersion: _scrollResetVersion,
                                            initialUnreadOverride:
                                                _initialUnreadFromNavigation,
                                            onPendingNewMessageCountChanged:
                                                _handlePendingNewMessageCountChanged,
                                            popMenuAction:
                                                widget.customPopActions ??
                                                    chatUIConfig
                                                        ?.messageClickListener
                                                        ?.customPopActions,
                                            anchor: widget.anchor,
                                            messageBuilder: widget
                                                    .messageBuilder ??
                                                chatUIConfig?.messageBuilder,
                                            onVisibleIndicesChanged: (indices) =>
                                                _handleVisibleIndicesChanged(
                                                    indices,
                                                    viewModel: chatViewModel),
                                            onTapAvatar: (String? userId,
                                                {bool isSelf = false}) {
                                              if (context
                                                  .read<ChatViewModel>()
                                                  .isMultiSelected) {
                                                return true;
                                              }
                                              if (widget.onTapAvatar != null &&
                                                  widget.onTapAvatar!(userId,
                                                      isSelf: isSelf)) {
                                                return true;
                                              }
                                              if (chatUIConfig
                                                          ?.messageClickListener
                                                          ?.onTapAvatar !=
                                                      null &&
                                                  chatUIConfig!
                                                          .messageClickListener!
                                                          .onTapAvatar!(userId,
                                                      isSelf: isSelf)) {
                                                return true;
                                              }
                                              _defaultAvatarTap(context, userId,
                                                  isSelf: isSelf);
                                              return true;
                                            },
                                            onAvatarLongPress: (userId,
                                                {isSelf = false}) {
                                              if (context
                                                  .read<ChatViewModel>()
                                                  .isMultiSelected) {
                                                return true;
                                              }
                                              if (chatUIConfig
                                                          ?.messageClickListener
                                                          ?.onLongPressAvatar !=
                                                      null &&
                                                  chatUIConfig!
                                                          .messageClickListener!
                                                          .onLongPressAvatar!(
                                                      userId,
                                                      isSelf: isSelf)) {
                                                return true;
                                              }
                                              return _defaultAvatarLongPress(
                                                  userId,
                                                  isSelf: isSelf);
                                            },
                                            chatUIConfig: chatUIConfig,
                                            teamInfo: chatViewModel.teamInfo,
                                            onMessageItemClick:
                                                widget.onMessageItemClick ??
                                                    chatUIConfig
                                                        ?.messageClickListener
                                                        ?.onMessageItemClick,
                                            onMessageItemLongClick: widget
                                                    .onMessageItemLongClick ??
                                                chatUIConfig
                                                    ?.messageClickListener
                                                    ?.onMessageItemLongClick,
                                          ),
                                        ),
                                        Positioned(
                                          right: 16,
                                          bottom: 16,
                                          child: IgnorePointer(
                                            ignoring:
                                                !_showScrollToBottomButton,
                                            child: AnimatedOpacity(
                                              opacity: _showScrollToBottomButton
                                                  ? 1
                                                  : 0,
                                              duration: const Duration(
                                                  milliseconds: 200),
                                              child: GestureDetector(
                                                onTap: () =>
                                                    _scrollToLatest(context),
                                                child:
                                                    _buildScrollToBottomButton(
                                                        context),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isDesktopLayout)
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      curve: Curves.easeInOut,
                                      width: _showDesktopQuickReplyPanel
                                          ? _desktopQuickReplyPanelWidth
                                          : 0,
                                      child: _showDesktopQuickReplyPanel
                                          ? DesktopQuickReplyPanel(
                                              entries: _quickReplyEntries,
                                              onAdd: () {
                                                _handleQuickReplyAdd();
                                              },
                                              onEdit: (entry) {
                                                _handleQuickReplyEdit(entry);
                                              },
                                              onDelete: (entry) {
                                                _handleQuickReplyDelete(entry);
                                              },
                                              onApply: _applyQuickReplyEntry,
                                              onSend: _sendQuickReplyEntry,
                                              onToggleVisibility: () {
                                                _handleQuickReplyVisibilityChange(
                                                    false);
                                              },
                                              onManage:
                                                  _openQuickReplyManagement,
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                ],
                              ),
                            ),
                            if (chatViewModel.isMultiSelected)
                              Container(
                                color: '#EFF1F3'.toColor(),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    BottomOption(
                                      icon: haveSelectedMessage
                                          ? 'images/ic_chat_merge_forward.svg'
                                          : 'images/ic_chat_merge_forward_disable.svg',
                                      label:
                                          S.of(context).chatMessageMergeForward,
                                      onTap: () {
                                        _mergedForward(context);
                                      },
                                      enable: haveSelectedMessage,
                                    ),
                                    BottomOption(
                                      icon: haveSelectedMessage
                                          ? 'images/ic_chat_item_forward.svg'
                                          : 'images/ic_chat_item_forward_disable.svg',
                                      label:
                                          S.of(context).chatMessageItemsForward,
                                      onTap: () {
                                        _forwardOneByOne(context);
                                      },
                                      enable: haveSelectedMessage,
                                    ),
                                    BottomOption(
                                      icon: haveSelectedMessage
                                          ? 'images/ic_chat_delete_round.svg'
                                          : 'images/ic_chat_delete_round_disable.svg',
                                      label:
                                          S.of(context).chatMessageActionDelete,
                                      onTap: () {
                                        _deleteMessageOneByOne(context);
                                      },
                                      enable: haveSelectedMessage,
                                    ),
                                  ],
                                ),
                              ),
                            Visibility(
                                visible: !chatViewModel.isMultiSelected &&
                                    inputBlockNotice == null &&
                                    !isSystemAccount,
                                maintainState: true,
                                maintainAnimation: true,
                                maintainSize: false,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: BottomInputField(
                                        scrollController: autoController,
                                        conversationType:
                                            widget.conversationType,
                                        conversationId: widget.conversationId,
                                        chatUIConfig: chatUIConfig,
                                        desktopQuickReplyVisible:
                                            _showDesktopQuickReplyPanel,
                                        onDesktopQuickReplyVisibilityChange:
                                            _handleQuickReplyVisibilityChange,
                                        onSpeakIntervalStateChange:
                                            _handleSpeakIntervalStateChange,
                                        key: _inputField,
                                      ),
                                    ),
                                    if (isDesktopLayout)
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        curve: Curves.easeInOut,
                                        width: _showDesktopQuickReplyPanel
                                            ? _desktopQuickReplyPanelWidth
                                            : 0,
                                      ),
                                  ],
                                )),
                            if (!chatViewModel.isMultiSelected &&
                                inputBlockNotice == null &&
                                isSystemAccount)
                              _buildSystemAccountFooter(context),
                            if (!chatViewModel.isMultiSelected &&
                                inputBlockNotice != null)
                              _buildMutePlaceholder(inputBlockNotice),
                          ],
                        ),
                      ],
                    )),
                canPop: chatViewModel.isMultiSelected != true,
                onPopInvokedWithResult: (bool didPop, result) async {
                  if (context.read<ChatViewModel>().isMultiSelected) {
                    context.read<ChatViewModel>().isMultiSelected = false;
                  }
                });
          }),
    );
  }
}
