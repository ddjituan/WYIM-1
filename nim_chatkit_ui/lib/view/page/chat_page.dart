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
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_chatkit_ui/helper/display_name_extensions.dart';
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
import '../../helper/chat_message_user_helper.dart';
import '../../helper/chat_navigation_cache.dart';
import '../../helper/team_profile_cloud_refresh.dart';
import '../../helper/team_announce_popup_helper.dart';
import '../../l10n/S.dart';
import '../../media/audio_player.dart';
import '../input/bottom_input_field.dart';
import '../input/emoji_panel.dart';
import '../lucky_bag/lucky_bag_corner_entry.dart';
import '../lucky_bag/lucky_bag_corner_intro.dart';
import '../lucky_bag/lucky_bag_detail_dialog.dart';
import '../lucky_bag/lucky_bag_draw_result_dialog.dart';
import '../lucky_bag/lucky_bag_join_sheet.dart';
import '../lucky_bag/lucky_bag_team_watcher.dart';
import '../input/quick_reply/desktop_quick_reply_editor.dart';
import '../input/quick_reply/desktop_quick_reply_management.dart';
import '../input/quick_reply/desktop_quick_reply_panel.dart';
import '../input/quick_reply/quick_reply_store.dart';
import 'chat_pin_page.dart';
import 'package:nim_teamkit_ui/view/pages/team_kit_member_profile_page.dart';
import 'package:nim_teamkit_ui/utils/team_extension_utils.dart';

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
  final VoidCallback? onQuitTeam;
  final Function(String)? onDeleteConversation;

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
      this.onMessageItemLongClick,
      this.onQuitTeam,
      this.onDeleteConversation})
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
          CommonSvgPicture.asset(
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
  final GlobalKey<ChatKitMessageListState> _messageListKey =
      GlobalKey<ChatKitMessageListState>();

  //合并转发限制的消息数
  static const int mergedMessageLimit = 100;

  //逐条转发限制的消息数
  static const int forwardMessageLimit = 10;
  static const double _desktopQuickReplyPanelWidth = 170;
  static const int _fastScrollThreshold = 30;

  Timer? _typingTimer;

  // 桌面端标题/状态可选中支持
  final FocusNode _statusFocusNode = FocusNode(debugLabel: 'chat_status_focus');
  final GlobalKey _statusSelectableKey = GlobalKey();

  int _remainTime = 5;

  StreamSubscription? _teamDismissSub;

  LuckyBagTeamWatcher? _luckyBagWatcher;
  LuckyBagInfo? _luckyBagInfo;
  String _lastLuckyBagPrizeName = '';
  final Set<String> _joinedLuckyBagIds = <String>{};
  final Set<String> _shownLuckyBagResultIds = <String>{};
  final Set<String> _luckyBagIntroPlayedIds = <String>{};
  bool _luckyBagCornerVisible = false;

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
  int _unreadRebaseVersion = 0;

  // Pin message preview
  NIMMessage? _currentPinnedMessage;
  String? _currentPinnedPreviewText;
  StreamSubscription<NIMMessagePinNotification>? _pinSubscription;
  int _pinnedPreviewSyncGeneration = 0;
  ChatViewModel? _cachedViewModel;
  String? _consumedNavigationAnchorKey;
  bool _navigationAnchorLocating = false;
  String? _navigationAnchorRetryKey;
  DateTime? _navigationAnchorRetryStartedAt;

  void _info(String msg) {
    LogUtils.instance.i('ChatPage', msg);
  }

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
        if (!teamResult.isSuccess) {
          ChatToast.toast(S.of(context).teamGetMemberInfoError);
          return;
        }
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
          final targetRole = teamResult.data?.firstOrNull?.memberRole;
          final canOpenProfile = canOpenRestrictedTeamMemberProfileByRole(
            restrictForNormalMembers: true,
            currentRole: chatViewModel?.myTeamRole,
            targetRole: targetRole,
            targetAccountId: userId,
            currentAccountId: currentAccount,
          );
          if (!isSelfAccount && !canOpenProfile) {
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

  String? _resolveMuteNotice(ChatViewModel viewModel) {
    if (widget.conversationType != NIMConversationType.team) {
      return null;
    }
    final team = viewModel.teamInfo;
    if (team == null) {
      return null;
    }

    final sensitiveNotice = viewModel.sensitiveNicknameBlockMessage();
    if (sensitiveNotice != null) {
      return sensitiveNotice;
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

  String _resolveP2PChatTitle(ChatViewModel viewModel) {
    final contact = viewModel.contactInfo;
    if (contact != null) {
      return contact.getVisibleName();
    }
    final targetId =
        ChatKitUtils.getConversationTargetId(widget.conversationId);
    final title = viewModel.chatTitle.trim();
    if (title.isNotEmpty && title != targetId) {
      return title;
    }
    return DisplayNameHelper.maskAccount(targetId);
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
      displayName = _resolveP2PChatTitle(viewModel);
      colorSeed = contact?.user.accountId ?? colorSeed;
    } else if (widget.conversationType == NIMConversationType.team) {
      avatarUrl = viewModel.teamInfo?.avatar;
      displayName = viewModel.teamInfo?.name ?? displayName;
      colorSeed = viewModel.teamInfo?.teamId ?? colorSeed;
    }

    bool isNormalAccount =
        (getIt<IMLoginService>().userInfo?.gender ?? CustomUserType.normal) ==
            CustomUserType.normal;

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
    _info('announce schedule team:${team.teamId}');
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
        _info(
            'announce skip popupEnabled=$popupEnabled hasContent:${announcement?.isNotEmpty == true}');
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
        _info('announce show team:${team.teamId} ts:$serverTimestamp');
      } else if (_showAnnouncePopup) {
        setState(() {
          _showAnnouncePopup = false;
        });
        _info('announce cached, hide team:${team.teamId}');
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

    final location = UserProfileFields.loginLocationOf(user);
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [
        BoxShadow(
          color: Colors.black12,
          blurRadius: 4,
          offset: Offset(0, 2),
        )
      ]),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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

  Future<void> _loadLuckyBagJoinedCache() async {
    final accountId = IMKitClient.account();
    if (accountId == null || accountId.isEmpty) {
      return;
    }
    final joinedIds =
        await LuckyBagJoinedStore.instance.loadJoinedIds(accountId);
    final resultShownIds =
        await LuckyBagJoinedStore.instance.loadResultShownIds(accountId);
    if (!mounted) {
      return;
    }
    setState(() {
      _joinedLuckyBagIds
        ..clear()
        ..addAll(joinedIds);
      _shownLuckyBagResultIds
        ..clear()
        ..addAll(resultShownIds);
    });
  }

  Future<void> _markLuckyBagJoined(String luckyBagId) async {
    final accountId = IMKitClient.account();
    if (accountId == null || accountId.isEmpty || luckyBagId.isEmpty) {
      return;
    }
    await LuckyBagJoinedStore.instance.markJoined(accountId, luckyBagId);
    if (!mounted) {
      return;
    }
    setState(() => _joinedLuckyBagIds.add(luckyBagId));
  }

  Future<void> _markLuckyBagResultShown(String luckyBagId) async {
    final accountId = IMKitClient.account();
    if (accountId == null || accountId.isEmpty || luckyBagId.isEmpty) {
      return;
    }
    await LuckyBagJoinedStore.instance.markResultShown(accountId, luckyBagId);
    if (!mounted) {
      return;
    }
    setState(() => _shownLuckyBagResultIds.add(luckyBagId));
  }

  Future<void> _syncHistoricalLuckyBagResult(String teamId) async {
    final accountId = IMKitClient.account();
    if (accountId == null || accountId.isEmpty) {
      return;
    }
    final team = NIMChatCache.instance.teamInfo;
    if (team == null || team.teamId != teamId) {
      return;
    }
    final result = await LuckyBagResult.resolveFromIntro(team.intro);
    if (result == null) {
      return;
    }
    await _markLuckyBagResultShown(result.id);
  }

  void _applyLuckyBagInfoUpdate(LuckyBagInfo? next) {
    if (!mounted) {
      return;
    }
    if (_luckyBagInfo?.tradeNo == next?.tradeNo &&
        _luckyBagInfo?.startTs == next?.startTs &&
        _luckyBagInfo?.endTs == next?.endTs &&
        _luckyBagInfo?.state == next?.state &&
        _luckyBagInfo?.joinCode == next?.joinCode &&
        _luckyBagInfo?.prizeName == next?.prizeName &&
        _luckyBagInfo?.winnerCount == next?.winnerCount) {
      return;
    }
    setState(() {
      _luckyBagInfo = next;
      _syncLuckyBagCornerVisibility(next);
    });
    if (next != null) {
      _lastLuckyBagPrizeName = next.prizeName;
    }
  }

  void _scheduleLuckyBagInfoUpdate(LuckyBagInfo? next) {
    // 不用 addPostFrameCallback：页面静止时可能长时间不调度帧，福袋 UI 会卡住。
    Future.microtask(() => _applyLuckyBagInfoUpdate(next));
  }

  Future<void> _presentLuckyBagDrawResult({
    required LuckyBagResult result,
    required String teamId,
  }) async {
    if (!mounted) {
      return;
    }
    final accountId = IMKitClient.account() ?? '';
    if (accountId.isEmpty) {
      return;
    }
    if (_shownLuckyBagResultIds.contains(result.id) ||
        await LuckyBagJoinedStore.instance.hasResultShown(
          accountId,
          result.id,
        )) {
      await _markLuckyBagResultShown(result.id);
      return;
    }
    final joined = _joinedLuckyBagIds.contains(result.id) ||
        await LuckyBagJoinedStore.instance.hasJoined(
          accountId,
          result.id,
        );
    if (!joined) {
      await _markLuckyBagResultShown(result.id);
      return;
    }
    await _markLuckyBagResultShown(result.id);
    if (!mounted) {
      return;
    }
    final prizeName = _luckyBagInfo?.tradeNo == result.tradeNo
        ? _luckyBagInfo!.prizeName
        : _lastLuckyBagPrizeName;
    setState(() {
      if (_luckyBagInfo?.tradeNo == result.tradeNo) {
        _luckyBagInfo = null;
      }
      _syncLuckyBagCornerVisibility(_luckyBagInfo);
    });
    final won = result.winners.contains(accountId);
    await showLuckyBagDrawResultDialog(
      context,
      accountId: accountId,
      won: won,
      result: result,
      teamId: teamId,
      prizeName: prizeName,
    );
  }

  void _startLuckyBagWatcher() {
    final teamId = ChatKitUtils.getConversationTargetId(widget.conversationId);
    if (teamId.isEmpty) {
      return;
    }
    unawaited(_loadLuckyBagJoinedCache());
    unawaited(_syncHistoricalLuckyBagResult(teamId));
    _luckyBagWatcher?.stop();
    _luckyBagWatcher = LuckyBagTeamWatcher(
      teamId: teamId,
      onInfoChanged: (info) {
        if (!mounted) {
          return;
        }
        final next = (info == null || !info.shouldDisplay) ? null : info;
        _scheduleLuckyBagInfoUpdate(next);
      },
      onResult: (result) {
        if (!mounted) {
          return;
        }
        if (_shownLuckyBagResultIds.contains(result.id)) {
          return;
        }
        unawaited(
          _presentLuckyBagDrawResult(result: result, teamId: teamId),
        );
      },
    )..start(initialTeam: NIMChatCache.instance.teamInfo);

    final initial = _luckyBagWatcher?.currentInfo;
    if (initial != null && initial.shouldDisplay) {
      _luckyBagInfo = initial;
      _syncLuckyBagCornerVisibility(initial);
    }
  }

  void _syncLuckyBagCornerVisibility(LuckyBagInfo? info) {
    if (info == null || !info.shouldDisplay) {
      _luckyBagCornerVisible = false;
      return;
    }
    _luckyBagCornerVisible = _luckyBagIntroPlayedIds.contains(info.tradeNo);
  }

  void _onLuckyBagIntroComplete() {
    if (!mounted) {
      return;
    }
    final info = _luckyBagInfo;
    if (info == null || !info.shouldDisplay) {
      return;
    }
    setState(() {
      _luckyBagIntroPlayedIds.add(info.tradeNo);
      _luckyBagCornerVisible = true;
    });
  }

  Widget? _buildLuckyBagIntro() {
    final info = _luckyBagInfo;
    if (info == null || !info.shouldDisplay || _luckyBagCornerVisible) {
      return null;
    }
    if (widget.conversationType != NIMConversationType.team &&
        widget.conversationType != NIMConversationType.superTeam) {
      return null;
    }
    return LuckyBagCornerIntro(
      key: ValueKey(info.tradeNo),
      onComplete: _onLuckyBagIntroComplete,
    );
  }

  Future<void> _participateLuckyBag(
    BuildContext pageContext,
    ChatViewModel chatViewModel,
    LuckyBagInfo info,
  ) async {
    final joinCode = info.joinCode.trim();
    final code = await LuckyBagApiService.joinLuckyBag(info.tradeNo);
    if (!mounted) {
      return;
    }
    ChatToast.toast(LuckyBagApiService.joinMessageForCode(code));
    if (code != LuckyBagApiService.success) {
      return;
    }
    await _markLuckyBagJoined(info.tradeNo);
    if (!mounted) {
      return;
    }
    Navigator.of(pageContext).pop();
    if (joinCode.isNotEmpty) {
      chatViewModel.sendTextMessage(joinCode);
    }
  }

  void _openLuckyBagDetail(BuildContext pageContext) {
    final info = _luckyBagInfo;
    if (info == null || !info.shouldDisplay) {
      return;
    }
    final joined = _joinedLuckyBagIds.contains(info.tradeNo);
    if (joined || info.isDrawn || !info.canJoin) {
      unawaited(showLuckyBagDetailDialog(pageContext, info: info));
      return;
    }
    final chatViewModel = pageContext.read<ChatViewModel>();
    unawaited(
      showLuckyBagJoinSheet(
        pageContext,
        info: info,
        teamId: widget.conversationId,
        teamType: widget.conversationType == NIMConversationType.superTeam
            ? NIMTeamType.typeSuper
            : NIMTeamType.typeNormal,
        onJoin: () => _participateLuckyBag(pageContext, chatViewModel, info),
      ),
    );
  }

  Widget? _buildLuckyBagCornerEntry(BuildContext pageContext) {
    final info = _luckyBagInfo;
    if (info == null || !info.shouldDisplay || !_luckyBagCornerVisible) {
      return null;
    }
    if (widget.conversationType != NIMConversationType.team &&
        widget.conversationType != NIMConversationType.superTeam) {
      return null;
    }
    return LuckyBagCornerEntry(
      info: info,
      onTap: () => _openLuckyBagDetail(pageContext),
    );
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
    _info(
        'initState start cid:${widget.conversationId} type:${widget.conversationType}');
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
      _startLuckyBagWatcher();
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
      unawaited(_syncPinnedPreviewForEntry());
      _pinSubscription = NimCore
          .instance.messageService.onMessagePinNotification
          .listen((event) {
        unawaited(_syncPinnedPreviewFromExtensionAndRemote());
      });
    }
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _preloadStickers();
      }
    });
    _info('initState end');
  }

  void _preloadStickers() {
    _info('preloadStickers start');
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
    _info('preloadStickers done');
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
      if (value == true && mounted) {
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
      if (value == true && mounted) {
        _onTeamDismissOrKicked();
      }
    });
  }

  ///踢出群后的处理逻辑
  void _onTeamDismissOrKicked() {
    if (!mounted) {
      return;
    }
    if (widget.chatUIConfig?.onTeamDismissOrLeave?.call() == true) {
      return;
    }
    Navigator.popUntil(context, ModalRoute.withName('/'));
  }

  @override
  void onAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      if (IMKitClient.enablePin) {
        unawaited(_refreshPinnedPreviewIfLongOffline());
      }
    }
    super.onAppLifecycleState(state);
  }

  @override
  void dispose() {
    _info('dispose cid:${widget.conversationId}');
    _typingTimer?.cancel();
    ChatAudioPlayer.instance.release();
    _teamDismissSub?.cancel();
    _luckyBagWatcher?.stop();
    _luckyBagWatcher = null;
    _statusFocusNode.dispose();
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
    // 3. 话单消息不可转发
    var cannotMergeMessage = selectedMessages.where((e) {
      return e.sendingState == NIMMessageSendingState.failed ||
          e.sendingState == NIMMessageSendingState.sending ||
          e.messageType == NIMMessageType.call;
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
    setState(() {
      _pendingNewMessageCount = 0;
      _showScrollToBottomButton = false;
      _scrollResetVersion++;
    });

    final bool shouldFastScroll =
        _pendingNewMessageCount > _fastScrollThreshold ||
            (viewModel.hasMoreNewerMessages &&
                viewModel.messageList.length > _fastScrollThreshold);

    if (shouldFastScroll) {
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

  bool _isTeamConversation() {
    return widget.conversationType == NIMConversationType.team ||
        widget.conversationType == NIMConversationType.superTeam;
  }

  bool _isPinnedSyncCurrent(int generation) {
    return mounted && generation == _pinnedPreviewSyncGeneration;
  }

  void _clearPinnedPreview() {
    if (!mounted) {
      return;
    }
    if (_currentPinnedMessage == null &&
        (_currentPinnedPreviewText == null ||
            _currentPinnedPreviewText!.isEmpty)) {
      return;
    }
    setState(() {
      _currentPinnedMessage = null;
      _currentPinnedPreviewText = null;
    });
  }

  /// 长时间离线后，本地群资料和本地 Pin 列表都会停在下线时的快照。
  /// 只有这次打开距离上次超过阈值时，才用云端 serverExtension 里的 topMessage。
  Future<void> _syncPinnedPreviewForEntry() async {
    final preferCloud = await _shouldRefreshTeamFromCloud();
    if (!mounted) {
      return;
    }
    await _syncPinnedPreviewFromExtensionAndRemote(
      preferCloudTeamExtension: preferCloud,
    );
  }

  Future<void> _refreshPinnedPreviewIfLongOffline() async {
    final preferCloud = await _shouldRefreshTeamFromCloud();
    if (!mounted || !preferCloud) {
      return;
    }
    await _syncPinnedPreviewFromExtensionAndRemote(
      preferCloudTeamExtension: true,
    );
  }

  Future<bool> _shouldRefreshTeamFromCloud() async {
    if (!_isTeamConversation()) {
      return false;
    }
    final teamId = ChatKitUtils.getConversationTargetId(widget.conversationId);
    if (teamId.isEmpty) {
      return false;
    }
    final teamType = widget.conversationType == NIMConversationType.superTeam
        ? NIMTeamType.typeSuper
        : NIMTeamType.typeNormal;
    return TeamProfileCloudRefresh.instance.needsRefresh(
      teamId: teamId,
      teamType: teamType,
    );
  }

  Future<void> _syncPinnedPreviewFromExtensionAndRemote({
    bool preferCloudTeamExtension = false,
  }) async {
    final generation = ++_pinnedPreviewSyncGeneration;
    final cloudTeam = preferCloudTeamExtension && _isTeamConversation()
        ? await _fetchTeamFromCloud()
        : null;
    if (!_isPinnedSyncCurrent(generation)) {
      return;
    }

    if (cloudTeam != null) {
      unawaited(TeamProfileCloudRefresh.instance.markRefreshed(
        teamId: cloudTeam.teamId,
        teamType: cloudTeam.teamType,
      ));
      final extensionState = await _loadPinnedMessagePreviewFromTeamExtension(
        generation: generation,
        extensionOverride: cloudTeam.serverExtension,
        extensionOverrideProvided: true,
      );
      if (!_isPinnedSyncCurrent(generation)) {
        return;
      }
      _info(
          'pinned preview use cloud team updateTime:${cloudTeam.updateTime} removed:${extensionState.removed} clientId:${extensionState.clientId}');
      return;
    }

    final extensionState = await _loadPinnedMessagePreviewFromTeamExtension(
      generation: generation,
    );

    final remoteState = await _queryLatestPinnedFromRemote();
    if (!remoteState.queried || !_isPinnedSyncCurrent(generation)) {
      return;
    }

    if (_isSamePinnedState(extensionState, remoteState)) {
      return;
    }

    _applyPinnedPreviewFromRemote(remoteState);
    await _syncTeamTopMessageExtensionFromRemote(remoteState);
  }

  Future<NIMTeam?> _fetchTeamFromCloud() async {
    final teamId = ChatKitUtils.getConversationTargetId(widget.conversationId);
    if (teamId.isEmpty) {
      return null;
    }
    final teamType = widget.conversationType == NIMConversationType.superTeam
        ? NIMTeamType.typeSuper
        : NIMTeamType.typeNormal;
    try {
      final result = await NimCore.instance.teamService.getTeamInfoFromCloud(
        teamId: teamId,
        teamType: teamType,
      );
      if (result.isSuccess && result.data != null) {
        return result.data;
      }
      _info('getTeamInfoFromCloud failed code:${result.code} teamId:$teamId');
    } catch (e) {
      _info('getTeamInfoFromCloud error teamId:$teamId $e');
    }
    return null;
  }

  Future<_PinnedExtensionState> _loadPinnedMessagePreviewFromTeamExtension({
    required int generation,
    String? extensionOverride,
    bool extensionOverrideProvided = false,
  }) async {
    String? extension = extensionOverride;
    final pendingExtension =
        ChatNavigationCache.takePendingPinnedServerExtension(
      conversationId: widget.conversationId,
      conversationType: widget.conversationType,
    );
    if (!extensionOverrideProvided) {
      String? fallbackExtension;
      if (_isTeamConversation()) {
        fallbackExtension = _cachedViewModel?.teamInfo?.serverExtension ??
            NIMChatCache.instance.teamInfo?.serverExtension;
      }
      extension = (pendingExtension?.isNotEmpty == true)
          ? pendingExtension
          : fallbackExtension;
    }
    if (extension?.isNotEmpty != true) {
      if (extensionOverrideProvided && _isPinnedSyncCurrent(generation)) {
        _clearPinnedPreview();
      }
      return const _PinnedExtensionState.none();
    }

    try {
      final decoded = jsonDecode(extension!);
      if (decoded is! Map) {
        if (extensionOverrideProvided && _isPinnedSyncCurrent(generation)) {
          _clearPinnedPreview();
        }
        return const _PinnedExtensionState.none();
      }
      final map = Map<String, dynamic>.from(decoded);
      final dynamic topInfo =
          map[kTeamTopMessageKey] ?? map[kTeamTopMessageAltKey];
      if (topInfo is! Map) {
        if (extensionOverrideProvided && _isPinnedSyncCurrent(generation)) {
          _clearPinnedPreview();
        }
        return const _PinnedExtensionState.none();
      }
      final topMap = Map<String, dynamic>.from(topInfo);
      final state = _PinnedExtensionState.fromTopMap(topMap);
      final operation = topMap['operation'];
      if (operation is num && operation.toInt() == 1) {
        if (_isPinnedSyncCurrent(generation)) {
          _clearPinnedPreview();
        }
        return state;
      }
      final previewContent = topMap['previewContent']?.toString();
      if (previewContent?.isNotEmpty == true &&
          _isPinnedSyncCurrent(generation)) {
        setState(() {
          _currentPinnedMessage = null;
          _currentPinnedPreviewText = previewContent;
        });
      }
      final messageClientId = topMap['idClient']?.toString();
      if (messageClientId == null || messageClientId.isEmpty) {
        return state;
      }

      final rawTime = topMap['time'];
      int createTime = 0;
      if (rawTime is int) {
        createTime = rawTime;
      } else if (rawTime is num) {
        createTime = rawTime.toInt();
      } else if (rawTime is String) {
        createTime = int.tryParse(rawTime) ?? 0;
      }
      if (createTime > 0 && createTime < 100000000000) {
        createTime = createTime * 1000;
      }

      final refer = NIMMessageRefer(
        senderId: topMap['from']?.toString(),
        receiverId: topMap['receiverId']?.toString(),
        messageClientId: messageClientId,
        messageServerId: topMap['idServer']?.toString(),
        conversationId: topMap['to']?.toString() ?? widget.conversationId,
        conversationType: widget.conversationType,
        createTime: createTime,
      );
      final msgRes = await NimCore.instance.messageService
          .getMessageListByRefers(messageRefers: [refer]);
      if (!_isPinnedSyncCurrent(generation)) {
        return state;
      }
      if (msgRes.isSuccess && msgRes.data?.isNotEmpty == true) {
        setState(() {
          _currentPinnedMessage = msgRes.data!.first;
          _currentPinnedPreviewText =
              ChatMessageHelper.getMessageBrief(msgRes.data!.first);
        });
      }
      return state;
    } catch (_) {
      return const _PinnedExtensionState.none();
    }
  }

  Future<_PinnedRemoteState> _queryLatestPinnedFromRemote() async {
    if (!IMKitClient.enablePin) {
      return const _PinnedRemoteState.notQueried();
    }
    try {
      final result = await NimCore.instance.messageService
          .getPinnedMessageList(conversationId: widget.conversationId);
      if (!result.isSuccess) {
        return const _PinnedRemoteState.notQueried();
      }
      if (result.data?.isEmpty != false) {
        return const _PinnedRemoteState.queried();
      }
      final sorted = [...result.data!]..sort((a, b) {
          final left =
              a.messageRefer?.createTime ?? a.createTime ?? a.updateTime ?? 0;
          final right =
              b.messageRefer?.createTime ?? b.createTime ?? b.updateTime ?? 0;
          return right.compareTo(left);
        });
      final latestRefer = sorted.first.messageRefer;
      if (latestRefer == null) {
        return const _PinnedRemoteState.queried();
      }
      NIMMessage? latestPinnedMessage;
      final msgRes = await NimCore.instance.messageService
          .getMessageListByRefers(messageRefers: [latestRefer]);
      if (msgRes.isSuccess && msgRes.data?.isNotEmpty == true) {
        latestPinnedMessage = msgRes.data!.first;
      }
      return _PinnedRemoteState.queried(
        message: latestPinnedMessage,
        refer: latestRefer,
      );
    } catch (_) {
      return const _PinnedRemoteState.notQueried();
    }
  }

  bool _isSamePinnedState(
      _PinnedExtensionState extensionState, _PinnedRemoteState remoteState) {
    final extHasPin = extensionState.hasTopInfo && !extensionState.removed;
    final remoteHasPin =
        remoteState.message != null || remoteState.refer != null;

    if (!extHasPin && !remoteHasPin) {
      return true;
    }
    if (extHasPin != remoteHasPin) {
      return false;
    }

    final remoteMessage = remoteState.message;
    if (remoteMessage != null) {
      if (extensionState.clientId?.isNotEmpty == true &&
          remoteMessage.messageClientId?.isNotEmpty == true) {
        return extensionState.clientId == remoteMessage.messageClientId;
      }
      if (extensionState.serverId?.isNotEmpty == true &&
          remoteMessage.messageServerId?.isNotEmpty == true &&
          remoteMessage.messageServerId != '-1' &&
          remoteMessage.messageServerId != '0') {
        return extensionState.serverId == remoteMessage.messageServerId;
      }
      return extensionState.createTime == remoteMessage.createTime &&
          extensionState.senderId == remoteMessage.senderId;
    }

    final refer = remoteState.refer;
    if (refer == null) {
      return false;
    }
    if (extensionState.clientId?.isNotEmpty == true &&
        refer.messageClientId?.isNotEmpty == true) {
      return extensionState.clientId == refer.messageClientId;
    }
    if (extensionState.serverId?.isNotEmpty == true &&
        refer.messageServerId?.isNotEmpty == true &&
        refer.messageServerId != '-1' &&
        refer.messageServerId != '0') {
      return extensionState.serverId == refer.messageServerId;
    }
    return extensionState.createTime == refer.createTime &&
        extensionState.senderId == refer.senderId;
  }

  void _applyPinnedPreviewFromRemote(_PinnedRemoteState remoteState) {
    if (!mounted) {
      return;
    }
    final latestPinnedMessage = remoteState.message;
    setState(() {
      _currentPinnedMessage = latestPinnedMessage;
      _currentPinnedPreviewText = latestPinnedMessage == null
          ? null
          : ChatMessageHelper.getMessageBrief(latestPinnedMessage);
    });
  }

  Future<void> _syncTeamTopMessageExtensionFromRemote(
      _PinnedRemoteState remoteState) async {
    if (widget.conversationType != NIMConversationType.team &&
        widget.conversationType != NIMConversationType.superTeam) {
      return;
    }
    final teamId = ChatKitUtils.getConversationTargetId(widget.conversationId);
    if (teamId.isEmpty) {
      return;
    }
    final teamType = widget.conversationType == NIMConversationType.superTeam
        ? NIMTeamType.typeSuper
        : NIMTeamType.typeNormal;
    final latestTeam = await TeamRepo.getTeamInfo(teamId, teamType);
    final extensionText = latestTeam?.serverExtension ??
        _cachedViewModel?.teamInfo?.serverExtension;
    final message = remoteState.message;
    final refer = remoteState.refer;
    final operation = message == null && refer == null ? 1 : 0;
    final previewContent = operation == 0 && message != null
        ? ChatMessageHelper.getMessageBrief(message)
        : '';
    final payload = buildTeamTopMessagePayload(
      idClient: message?.messageClientId ?? refer?.messageClientId,
      from: message?.senderId ?? refer?.senderId,
      receiverId: message?.receiverId ?? refer?.receiverId,
      to: message?.conversationId ??
          refer?.conversationId ??
          widget.conversationId,
      idServer: message?.messageServerId ?? refer?.messageServerId,
      time: message?.createTime ?? refer?.createTime ?? 0,
      operation: operation,
      previewContent: previewContent,
    );
    final merged = tryMergeTeamTopMessageIntoExtension(
      extensionText,
      payload: payload,
    );
    if (merged == null) {
      return;
    }
    await TeamRepo.updateTeamExtension(teamId, teamType, merged);
  }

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

    final byTimeAndSender = messages.indexWhere((element) {
      final message = element.nimMessage;
      return message.createTime == target.createTime &&
          message.senderId == target.senderId;
    });
    if (byTimeAndSender >= 0) {
      return byTimeAndSender;
    }

    final targetCreateTime = target.createTime;
    if (targetCreateTime != null) {
      final byCreateTimeOnly = messages.indexWhere(
          (element) => element.nimMessage.createTime == targetCreateTime);
      if (byCreateTimeOnly >= 0) {
        return byCreateTimeOnly;
      }
    }

    return -1;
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

  Future<bool> _scrollToPinnedMessage(NIMMessage message,
      {ChatViewModel? viewModel}) async {
    final vm = viewModel ?? _cachedViewModel;
    if (vm == null) {
      return false;
    }

    Future<bool> tryScroll() async {
      final messages = vm.messageList;
      final index = _findMessageIndex(messages, message);
      if (index < 0) {
        return false;
      }
      final listState = _messageListKey.currentState;
      if (listState == null || !autoController.hasClients) {
        return false;
      }
      try {
        await listState.jumpToMessageIndex(index);
      } catch (_) {}
      return true;
    }

    if (await tryScroll()) {
      return true;
    }

    await vm.loadMessageWithAnchor(message);
    if (!mounted) {
      return false;
    }

    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) {
      return false;
    }
    if (await tryScroll()) {
      return true;
    }

    final completer = Completer<bool>();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        if (!completer.isCompleted) {
          completer.complete(false);
        }
        return;
      }
      final located = await tryScroll();
      if (!completer.isCompleted) {
        completer.complete(located);
      }
    });
    return completer.future;
  }

  String? _anchorIdentity(NIMMessage? message) {
    if (message == null) {
      return null;
    }

    final clientId = message.messageClientId;
    if (clientId?.isNotEmpty == true) {
      return 'c:$clientId';
    }

    final serverId = message.messageServerId;
    if (serverId?.isNotEmpty == true && serverId != '0' && serverId != '-1') {
      return 's:$serverId';
    }

    final createTime = message.createTime;
    final senderId = message.senderId;
    if (createTime != null && senderId?.isNotEmpty == true) {
      return 't:$createTime:$senderId';
    }

    if (createTime != null) {
      return 't:$createTime';
    }

    return null;
  }

  void _maybeLocateNavigationAnchor(ChatViewModel viewModel) {
    const locateTimeout = Duration(seconds: 8);
    const retryDelay = Duration(milliseconds: 220);

    final anchor = widget.anchor;
    final anchorKey = _anchorIdentity(anchor);
    if (anchor == null || anchorKey == null) {
      return;
    }
    if (_navigationAnchorRetryKey != anchorKey) {
      _navigationAnchorRetryKey = anchorKey;
      _navigationAnchorRetryStartedAt = null;
    }
    if (_consumedNavigationAnchorKey == anchorKey ||
        _navigationAnchorLocating) {
      return;
    }

    final now = DateTime.now();
    _navigationAnchorRetryStartedAt ??= now;
    final startedAt = _navigationAnchorRetryStartedAt!;
    if (now.difference(startedAt) > locateTimeout) {
      return;
    }

    final bool listReady =
        _messageListKey.currentState != null && autoController.hasClients;
    if (!listReady) {
      Future.delayed(retryDelay, () {
        if (!mounted) {
          return;
        }
        _maybeLocateNavigationAnchor(viewModel);
      });
      return;
    }

    _navigationAnchorLocating = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _navigationAnchorLocating = false;
        return;
      }
      final located =
          await _scrollToPinnedMessage(anchor, viewModel: viewModel);
      _navigationAnchorLocating = false;
      if (!mounted) {
        return;
      }
      if (located) {
        _consumedNavigationAnchorKey = anchorKey;
        _navigationAnchorRetryStartedAt = null;
        return;
      }
      Future.delayed(retryDelay, () {
        if (!mounted) {
          return;
        }
        _maybeLocateNavigationAnchor(viewModel);
      });
    });
  }

  Future<void> _handlePinnedMessageTap() async {
    final message = _currentPinnedMessage;
    if (message == null) {
      return;
    }
    if (mounted) {
      setState(() {
        _pendingNewMessageCount = 0;
        _unreadRebaseVersion++;
      });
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

  Widget? _buildPinnedMessageBanner(ChatViewModel viewModel) {
    final message = _currentPinnedMessage;
    final brief = message == null
        ? (_currentPinnedPreviewText ?? "")
        : ChatMessageHelper.getMessageBrief(message);
    if (brief.isEmpty) {
      return null;
    }

    Widget _buildPinIndicator() {
      const double indicatorWidth = 4;
      const double indicatorHeight = 32;

      return Container(
        width: indicatorWidth,
        height: indicatorHeight,
        decoration: BoxDecoration(
          color: const Color(0xFF1677FF),
          borderRadius: BorderRadius.circular(indicatorWidth / 2),
        ),
      );
    }

    final bool isNormalMember =
        (viewModel.myTeamRole ?? NIMTeamMemberRole.memberRoleNormal) ==
            NIMTeamMemberRole.memberRoleNormal;

    return Material(
      color: Colors.white,
      elevation: 0,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: message == null ? null : _handlePinnedMessageTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          width: double.infinity,
          height: 70,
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
                onPressed: isNormalMember ? null : _openPinnedListPage,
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

  @override
  void didUpdateWidget(covariant ChatPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldAnchorKey = _anchorIdentity(oldWidget.anchor);
    final newAnchorKey = _anchorIdentity(widget.anchor);
    if (oldAnchorKey != newAnchorKey) {
      _consumedNavigationAnchorKey = null;
      _navigationAnchorLocating = false;
      _navigationAnchorRetryKey = null;
      _navigationAnchorRetryStartedAt = null;
    }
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

  String offlineText(NIMUserInfo? user) {
    final offlineAt =
        user == null ? null : UserProfileFields.offlineDateTimeOf(user);
    if (offlineAt == null) {
      return S.of(context).chatUserOffline;
    }
    final dateFormtter = DateFormat("yyyy-MM-dd HH:mm");
    final formatted = dateFormtter.format(offlineAt);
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
            _maybeLocateNavigationAnchor(chatViewModel);
            final Widget? loginInfoBanner =
                _buildLoginInfoBanner(chatViewModel);
            final Widget? pinnedBanner =
                _buildPinnedMessageBanner(chatViewModel);
            final Widget? luckyBagCornerEntry =
                _buildLuckyBagCornerEntry(context);
            final Widget? luckyBagIntro = _buildLuckyBagIntro();
            final bool isP2PConversation =
                widget.conversationType == NIMConversationType.p2p;
            String title;
            if (chatViewModel.isTyping) {
              _setTyping(context);
              title = S.of(context).chatIsTyping;
            } else if (isP2PConversation) {
              title = _resolveP2PChatTitle(chatViewModel);
            } else {
              title = chatViewModel.chatTitle;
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

            final bool isDesktopLayout = NavigationHelper.isDesktop;
            final bool isSystemAccount = isP2PConversation &&
                chatViewModel.contactInfo?.user.gender == CustomUserType.system;
            final bool showEarIcon = !chatViewModel.voiceFromSpeaker;
            final Widget earIconWidget = CommonSvgPicture.asset(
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
                      : offlineText(chatViewModel.contactInfo?.user))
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

              EnterpriseAccount? enterpriseAccount;
              final rawEnterprise = chatViewModel.contactInfo?.user.email;
              if (rawEnterprise?.isNotEmpty == true) {
                try {
                  final decoded = jsonDecode(rawEnterprise!);
                  if (decoded is Map<String, dynamic>) {
                    enterpriseAccount = EnterpriseAccount.fromJson(decoded);
                  } else if (decoded is Map) {
                    enterpriseAccount = EnterpriseAccount.fromJson(
                        decoded.cast<String, dynamic>());
                  }
                } catch (_) {
                  enterpriseAccount = null;
                }
              }
              if (enterpriseAccount != null) {
                statusLabel = '@${enterpriseAccount.enterprise}';
                statusColor = const Color(0xFFF59A23);
              }
            }

            final TextStyle statusTextStyle = (Theme.of(context)
                        .textTheme
                        .bodySmall ??
                    const TextStyle(fontSize: 12))
                .copyWith(color: statusColor ?? Theme.of(context).primaryColor);

            String? teamMemberCountLabel;
            if ((widget.conversationType == NIMConversationType.team ||
                    widget.conversationType == NIMConversationType.superTeam) &&
                chatViewModel.teamInfo != null) {
              final team = chatViewModel.teamInfo!;
              final int virtualMemberCount = (readTeamExtensionInt(
                        team.serverExtension,
                        kTeamExtensionVirtualMemberCount,
                      ) ??
                      0)
                  .clamp(0, 99999)
                  .toInt();
              final int displayMemberCount =
                  team.memberCount + virtualMemberCount;
              teamMemberCountLabel =
                  S.of(context).chatTeamMemberCount(displayMemberCount);
            }

            final bool showSystemBadge = isSystemAccount;
            final dynamic titleLevel = isP2PConversation
                ? chatViewModel.contactInfo?.user.mobile
                : null;
            final Widget titleNameWidget = MemberLevelName(
              name: title,
              accountId: isP2PConversation
                  ? chatViewModel.contactInfo?.user.accountId
                  : null,
              level: titleLevel,
              selectable: true,
              showLevelLabel: false,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              forceRedColor: showSystemBadge,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: CommonColors.color_333333,
              ),
            );
            final Widget titleLabel = showSystemBadge
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: titleNameWidget,
                      ),
                      CommonSvgPicture.asset(
                        'images/admin.svg',
                        package: 'nim_chatkit_ui',
                        width: 20,
                        height: 20,
                      ),
                    ],
                  )
                : titleNameWidget;

            final List<Widget> titleColumnChildren = <Widget>[
              titleLabel,
            ];

            // if (teamMemberCountLabel?.isNotEmpty == true) {
            //   titleColumnChildren.add(const SizedBox(height: 4));
            //   titleColumnChildren.add(_buildDesktopSelectableText(
            //     teamMemberCountLabel!,
            //     (Theme.of(context).textTheme.bodySmall ??
            //             const TextStyle(fontSize: 12))
            //         .copyWith(color: CommonColors.color_999999),
            //     maxLines: 1,
            //   ));
            // }

            if (statusLabel != null) {
              titleColumnChildren.add(const SizedBox(height: 4));
              titleColumnChildren.add(Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildDesktopSelectableText(
                    statusLabel,
                    statusTextStyle,
                    maxLines: 1,
                    key: _statusSelectableKey,
                    focusNode: _statusFocusNode,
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
            final page = Scaffold(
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
                        context.read<ChatViewModel>().isMultiSelected = false;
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
                      if (pinnedBanner != null) pinnedBanner,
                      if (!hasNetWork) NoNetWorkTip(),
                      if (loginInfoBanner != null) loginInfoBanner,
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
                                      key: _messageListKey,
                                      scrollController: autoController,
                                      resetVersion: _scrollResetVersion,
                                      rebaseVersion: _unreadRebaseVersion,
                                      initialUnreadOverride:
                                          _initialUnreadFromNavigation,
                                      onPendingNewMessageCountChanged:
                                          _handlePendingNewMessageCountChanged,
                                      popMenuAction: widget.customPopActions ??
                                          chatUIConfig?.messageClickListener
                                              ?.customPopActions,
                                      // 导航锚点统一走 _scrollToPinnedMessage，避免和列表内 anchor 逻辑互相抢滚动。
                                      anchor: null,
                                      messageBuilder: widget.messageBuilder ??
                                          chatUIConfig?.messageBuilder,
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
                                        if (chatUIConfig?.messageClickListener
                                                    ?.onTapAvatar !=
                                                null &&
                                            chatUIConfig!.messageClickListener!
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
                                        if (chatUIConfig?.messageClickListener
                                                    ?.onLongPressAvatar !=
                                                null &&
                                            chatUIConfig!.messageClickListener!
                                                    .onLongPressAvatar!(userId,
                                                isSelf: isSelf)) {
                                          return true;
                                        }
                                        return _defaultAvatarLongPress(userId,
                                            isSelf: isSelf);
                                      },
                                      chatUIConfig: chatUIConfig,
                                      teamInfo: chatViewModel.teamInfo,
                                      onMessageItemClick:
                                          widget.onMessageItemClick ??
                                              chatUIConfig?.messageClickListener
                                                  ?.onMessageItemClick,
                                      onMessageItemLongClick:
                                          widget.onMessageItemLongClick ??
                                              chatUIConfig?.messageClickListener
                                                  ?.onMessageItemLongClick,
                                    ),
                                  ),
                                  Positioned(
                                    right: 16,
                                    bottom: 16,
                                    child: IgnorePointer(
                                      ignoring: !_showScrollToBottomButton,
                                      child: AnimatedOpacity(
                                        opacity:
                                            _showScrollToBottomButton ? 1 : 0,
                                        duration:
                                            const Duration(milliseconds: 200),
                                        child: GestureDetector(
                                          onTap: () => _scrollToLatest(context),
                                          child: _buildScrollToBottomButton(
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
                                duration: const Duration(milliseconds: 200),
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
                                        onManage: _openQuickReplyManagement,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                          ],
                        ),
                      ),
                      if (chatViewModel.isMultiSelected)
                        Container(
                          color: '#EFF1F3'.toColor(),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              BottomOption(
                                icon: haveSelectedMessage
                                    ? 'images/ic_chat_merge_forward.svg'
                                    : 'images/ic_chat_merge_forward_disable.svg',
                                label: S.of(context).chatMessageMergeForward,
                                onTap: () {
                                  _mergedForward(context);
                                },
                                enable: haveSelectedMessage,
                              ),
                              BottomOption(
                                icon: haveSelectedMessage
                                    ? 'images/ic_chat_item_forward.svg'
                                    : 'images/ic_chat_item_forward_disable.svg',
                                label: S.of(context).chatMessageItemsForward,
                                onTap: () {
                                  _forwardOneByOne(context);
                                },
                                enable: haveSelectedMessage,
                              ),
                              BottomOption(
                                icon: haveSelectedMessage
                                    ? 'images/ic_chat_delete_round.svg'
                                    : 'images/ic_chat_delete_round_disable.svg',
                                label: S.of(context).chatMessageActionDelete,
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
                                  conversationType: widget.conversationType,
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
                                  duration: const Duration(milliseconds: 200),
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
                  if (luckyBagIntro != null && !chatViewModel.isMultiSelected)
                    Positioned(
                      top: 8 + LuckyBagCornerEntry.countdownBlockHeight,
                      right: 12,
                      child: luckyBagIntro,
                    ),
                  if (luckyBagCornerEntry != null &&
                      !chatViewModel.isMultiSelected)
                    Positioned(
                      top: 8,
                      right: 12,
                      child: luckyBagCornerEntry,
                    ),
                  if (_showAnnouncePopup)
                    Positioned(
                      left: 16,
                      right: 16,
                      top: 0,
                      bottom: 100,
                      child: IgnorePointer(
                        ignoring: false,
                        child: Align(
                          alignment: Alignment.center,
                          child: _buildAnnouncePopup(),
                        ),
                      ),
                    ),
                ],
              ),
            );
            return PopScope(
                child: NavigationHelper.isDesktop
                    ? Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black, width: 1),
                        ),
                        child: page,
                      )
                    : page,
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

class _PinnedExtensionState {
  final bool hasTopInfo;
  final bool removed;
  final String? clientId;
  final String? serverId;
  final int? createTime;
  final String? senderId;

  const _PinnedExtensionState({
    required this.hasTopInfo,
    required this.removed,
    this.clientId,
    this.serverId,
    this.createTime,
    this.senderId,
  });

  const _PinnedExtensionState.none()
      : hasTopInfo = false,
        removed = false,
        clientId = null,
        serverId = null,
        createTime = null,
        senderId = null;

  factory _PinnedExtensionState.fromTopMap(Map<String, dynamic> topMap) {
    final operation = topMap['operation'];
    final dynamic rawTime = topMap['time'];
    int? createTime;
    if (rawTime is int) {
      createTime = rawTime;
    } else if (rawTime is num) {
      createTime = rawTime.toInt();
    } else if (rawTime is String) {
      createTime = int.tryParse(rawTime);
    }
    if (createTime != null && createTime > 0 && createTime < 100000000000) {
      createTime = createTime * 1000;
    }
    return _PinnedExtensionState(
      hasTopInfo: true,
      removed: operation is num && operation.toInt() == 1,
      clientId: topMap['idClient']?.toString(),
      serverId: topMap['idServer']?.toString(),
      createTime: createTime,
      senderId: topMap['from']?.toString(),
    );
  }
}

class _PinnedRemoteState {
  final bool queried;
  final NIMMessage? message;
  final NIMMessageRefer? refer;

  const _PinnedRemoteState.notQueried()
      : queried = false,
        message = null,
        refer = null;

  const _PinnedRemoteState.queried({
    this.message,
    this.refer,
  }) : queried = true;
}

Widget _buildDesktopSelectableText(
  String text,
  TextStyle style, {
  int maxLines = 1,
  GlobalKey? key,
  FocusNode? focusNode,
}) {
  if (!NavigationHelper.isDesktop) {
    return Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }

  return GestureDetector(
    behavior: HitTestBehavior.translucent,
    onTap: () => focusNode?.requestFocus(),
    child: SelectableText(
      text,
      key: key,
      maxLines: maxLines,
      focusNode: focusNode,
      enableInteractiveSelection: true,
      onSelectionChanged: (selection, cause) {
        if (cause == SelectionChangedCause.doubleTap) {
          focusNode?.requestFocus();
          final state = key?.currentState;
          if (state != null) {
            final dynamic dynState = state;
            if (dynState.selectAll is Function) {
              dynState.selectAll(SelectionChangedCause.doubleTap);
            }
          }
        }
      },
      contextMenuBuilder: _buildDesktopSelectAllCopyMenu,
      style: style,
    ),
  );
}

Widget _buildDesktopSelectAllCopyMenu(
  BuildContext context,
  EditableTextState state,
) {
  if (!NavigationHelper.isDesktop) {
    return const SizedBox.shrink();
  }
  final localizations = MaterialLocalizations.of(context);
  final anchors = state.contextMenuAnchors;
  final selection = state.textEditingValue.selection;
  final bool canCopy = !selection.isCollapsed;
  return TextSelectionToolbar(
    anchorAbove: anchors.primaryAnchor,
    anchorBelow: anchors.primaryAnchor,
    children: [
      TextSelectionToolbarTextButton(
        padding: const EdgeInsets.all(8),
        onPressed: () {
          state.selectAll(SelectionChangedCause.toolbar);
          state.hideToolbar();
        },
        child: Text(localizations.selectAllButtonLabel),
      ),
      TextSelectionToolbarTextButton(
        padding: const EdgeInsets.all(8),
        onPressed: canCopy
            ? () {
                state.copySelection(SelectionChangedCause.toolbar);
                state.hideToolbar();
              }
            : null,
        child: Text(localizations.copyButtonLabel),
      ),
    ],
  );
}
