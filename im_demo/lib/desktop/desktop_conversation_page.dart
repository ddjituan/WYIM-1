import 'dart:async';
import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:nim_conversationkit_ui/widgets/conversation_pop_menu_button.dart';
import 'package:provider/provider.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit/im_kit_client.dart';

import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/repo/contact_repo.dart';
import 'package:nim_chatkit/repo/conversation_repo.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_chatkit_ui/helper/desktop_layout_preferences.dart';
import 'package:nim_conversationkit_ui/conversation_kit_client.dart';
import 'package:nim_conversationkit_ui/l10n/S.dart' as CS;
import 'package:nim_conversationkit_ui/model/conversation_info.dart';
import 'package:nim_conversationkit_ui/view_model/conversation_view_model.dart';
import 'package:nim_conversationkit_ui/widgets/conversation_item.dart';
import 'package:nim_conversationkit_ui/widgets/conversation_list.dart';
import 'package:nim_chatkit_ui/view/page/chat_page.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';

class DesktopConversationPage extends StatefulWidget {
  const DesktopConversationPage({
    Key? key,
    this.onUnreadCountChanged,
    this.topWidget,
    this.titleListenable,
    this.compactLayout = false,
  }) : super(key: key);

  final ValueChanged<int>? onUnreadCountChanged;
  final Widget? topWidget;
  final ValueListenable<String>? titleListenable;
  final bool compactLayout;

  @override
  DesktopConversationPageState createState() => DesktopConversationPageState();
}

class DesktopConversationPageState extends State<DesktopConversationPage> {
  final ScrollController _scrollController = ScrollController();
  ConversationInfo? _selectedConversation;
  String? _pendingTargetId;
  NIMConversationType? _pendingType;
  String? _pendingConversationId;
  NIMMessage? _pendingAnchor;
  NIMMessage? _selectedAnchor;
  late final ConversationUIConfig _baseConfig;
  late final ConversationItemConfig _desktopItemConfig;
  static const Color _selectedBackgroundColor = Color(0xFFE0E0E0);
  bool _isCompactChatRouteVisible = false;
  bool _showScrollToTop = false;
  static const double _scrollToTopThreshold = 200.0;
  StreamSubscription<NIMLoginStatus>? _loginStatusSubscription;
  String? _activeAccountId;

  bool clearSelectedConversation() {
    if (!mounted) {
      return false;
    }
    if (_selectedConversation == null && _selectedAnchor == null) {
      return false;
    }
    setState(() {
      _selectedConversation = null;
      _selectedAnchor = null;
    });
    return true;
  }

  void _handleLoginStatus(NIMLoginStatus status) {
    switch (status) {
      case NIMLoginStatus.loginStatusLogined:
        final nextAccountId = IMKitClient.account();
        if (nextAccountId == null || nextAccountId.isEmpty) {
          return;
        }
        if (nextAccountId == _activeAccountId) {
          return;
        }
        _activeAccountId = nextAccountId;
        clearSelectedConversation();
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
        break;
      case NIMLoginStatus.loginStatusLogout:
      case NIMLoginStatus.loginStatusUnlogin:
        _activeAccountId = null;
        clearSelectedConversation();
        break;
      default:
        break;
    }
  }

  @override
  void initState() {
    super.initState();
    _activeAccountId = IMKitClient.account();
    _loginStatusSubscription =
        NimCore.instance.loginService.onLoginStatus.listen(_handleLoginStatus);
    _scrollController.addListener(_onScrollChanged);
    _baseConfig = ConversationKitClient.instance.conversationUIConfig;
    final baseItem = _baseConfig.itemConfig;
    _desktopItemConfig = ConversationItemConfig(
      itemTitleColor: baseItem.itemTitleColor,
      itemTitleSize: baseItem.itemTitleSize,
      itemContentColor: baseItem.itemContentColor,
      itemContentSize: baseItem.itemContentSize,
      itemDateColor: baseItem.itemDateColor,
      itemDateSize: baseItem.itemDateSize,
      itemAitTextColor: baseItem.itemAitTextColor,
      avatarCornerRadius: baseItem.avatarCornerRadius,
      itemClick: (info, index) {
        _handleSelect(info);
        final original = baseItem.itemClick;
        if (original != null) {
          original(info, index);
        }
        return true;
      },
      itemLongClick: baseItem.itemLongClick,
      avatarClick: (info, index) {
        _handleSelect(info);
        final original = baseItem.avatarClick;
        if (original != null) {
          original(info, index);
        }
        return true;
      },
      avatarLongClick: baseItem.avatarLongClick,
      conversationComparator: baseItem.conversationComparator,
      customItemBuilder: (info, index) =>
          _buildDesktopItem(baseItem, info, index),
      lastMessageContentBuilder: baseItem.lastMessageContentBuilder,
      clearMessageWhenDeleteSession: baseItem.clearMessageWhenDeleteSession,
    );
  }

  void _onScrollChanged() {
    final shouldShow = _scrollController.hasClients &&
        _scrollController.offset > _scrollToTopThreshold;
    if (shouldShow != _showScrollToTop) {
      setState(() {
        _showScrollToTop = shouldShow;
      });
    }
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _loginStatusSubscription?.cancel();
    _scrollController.removeListener(_onScrollChanged);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> openConversation({
    String? userID,
    String? groupID,
    String? conversationId,
    NIMConversationType? conversationType,
    NIMMessage? anchor,
  }) async {
    if (!mounted) {
      return;
    }
    String? target = userID ?? groupID;
    NIMConversationType type = conversationType ??
        (userID != null ? NIMConversationType.p2p : NIMConversationType.team);
    String? pendingConversationId;

    if (conversationId?.isNotEmpty == true) {
      final cid = conversationId!;
      final inferredType = _inferConversationType(cid, conversationType);
      final inferredTarget = _extractConversationTarget(cid);
      pendingConversationId = cid;
      if (inferredTarget != null) {
        target = inferredTarget;
        type = inferredType;
      }
    } else if (userID?.isNotEmpty == true) {
      pendingConversationId = _buildConversationId(
        userID!,
        NIMConversationType.p2p,
      );
    } else if (groupID?.isNotEmpty == true) {
      final inferred = conversationType ?? NIMConversationType.team;
      pendingConversationId = _buildConversationId(
        groupID!,
        inferred,
      );
    }

    if (target == null) {
      return;
    }
    setState(() {
      _pendingTargetId = target;
      _pendingType = type;
      _pendingAnchor = anchor;
      _pendingConversationId = pendingConversationId;
    });
    final viewModel = context.read<ConversationViewModel?>();
    if (viewModel != null) {
      await _tryResolvePending(viewModel);
    }
  }

  Future<void> _tryResolvePending(ConversationViewModel viewModel) async {
    final pendingAnchor = _pendingAnchor;
    ConversationInfo? matchedInfo;

    if (_pendingConversationId?.isNotEmpty == true) {
      for (final info in viewModel.conversationList) {
        if (info.getConversationId() == _pendingConversationId) {
          matchedInfo = info;
          break;
        }
      }
    }

    if (matchedInfo == null &&
        _pendingTargetId != null &&
        _pendingType != null) {
      for (final info in viewModel.conversationList) {
        if (info.getConversationType() == _pendingType &&
            info.targetId == _pendingTargetId) {
          matchedInfo = info;
          break;
        }
      }
    }

    if (matchedInfo == null) {
      final pendingId = _pendingConversationId ??
          (() {
            if (_pendingTargetId == null) {
              return null;
            }
            return _buildConversationId(
              _pendingTargetId!,
              _pendingType ?? NIMConversationType.p2p,
            );
          })();

      final type = _pendingType ??
          (pendingId != null ? _inferConversationType(pendingId, null) : null);

      if (pendingId != null && type != null) {
        final result = await ConversationRepo.getConversation(pendingId);
        final fetched = result.data;
        NIMConversation? conversation = fetched;

        if (conversation == null) {
          final createResult = await NimCore.instance.localConversationService
              .createConversation(
            pendingId,
          );
          if (createResult.isSuccess) {
            conversation = createResult.data;
          }
        }

        if (conversation != null) {
          final candidate = ConversationInfo(conversation);
          final list = viewModel.conversationList.toList();
          final existed =
              list.any((info) => info.getConversationId() == pendingId);
          if (!existed) {
            list.add(candidate);
            viewModel.conversationList = list;
            matchedInfo = candidate;
          } else {
            matchedInfo = list
                .firstWhere((info) => info.getConversationId() == pendingId);
          }
        }
      }
    }

    if (matchedInfo == null) {
      return;
    }

    _pendingTargetId = null;
    _pendingType = null;
    _pendingAnchor = null;
    _pendingConversationId = null;
    final ConversationInfo selectedInfo = matchedInfo;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _selectConversation(selectedInfo, anchor: pendingAnchor);
      }
    });
  }

  void _syncSelectedConversationState(ConversationViewModel viewModel) {
    final selectedId = _selectedConversation?.getConversationId();
    if (selectedId == null) {
      return;
    }
    ConversationInfo? latest;
    for (final info in viewModel.conversationList) {
      if (info.getConversationId() == selectedId) {
        latest = info;
        break;
      }
    }
    if (latest == null) {
      return;
    }
    if (!identical(_selectedConversation, latest)) {
      _selectedConversation = latest;
    }
    if (latest.getUnreadCount() > 0 || latest.haveBeenAit) {
      viewModel.clearUnreadForConversation(selectedId);
    }
  }

  void _handleSelect(ConversationInfo info) {
    _pendingAnchor = null;
    _pendingConversationId = null;
    _selectConversation(info);
  }

  void _selectConversation(ConversationInfo info, {NIMMessage? anchor}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _selectedConversation = info;
      _selectedAnchor = anchor;
    });
    if (!widget.compactLayout) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(
        _pushCompactChatPage(
          info.getConversationId(),
          info.getConversationType(),
          anchor: anchor,
        ),
      );
    });
  }

  Future<void> _pushCompactChatPage(
    String conversationId,
    NIMConversationType conversationType, {
    NIMMessage? anchor,
  }) async {
    if (_isCompactChatRouteVisible || !mounted) {
      return;
    }
    _isCompactChatRouteVisible = true;
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatPage(
            key: ValueKey<String>(
              '$conversationId#${_anchorKey(anchor)}',
            ),
            conversationId: conversationId,
            conversationType: conversationType,
            anchor: anchor,
          ),
        ),
      );
    } finally {
      _isCompactChatRouteVisible = false;
    }
  }

  Widget _buildDesktopItem(
    ConversationItemConfig baseConfig,
    ConversationInfo info,
    int index,
  ) {
    final bool isSelected =
        _selectedConversation?.getConversationId() == info.getConversationId();
    return Builder(
      builder: (itemContext) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onSecondaryTapDown: (details) {
          _handleSelect(info);
          _showContextMenu(itemContext, info, details.globalPosition);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(vertical: 2),
          color: Colors.transparent,
          child: Stack(
            children: [
              ConversationItem(
                conversationInfo: info,
                config: ConversationItemConfig(
                  itemTitleColor: baseConfig.itemTitleColor,
                  itemTitleSize: baseConfig.itemTitleSize,
                  itemContentColor: baseConfig.itemContentColor,
                  itemContentSize: baseConfig.itemContentSize,
                  itemDateColor: baseConfig.itemDateColor,
                  itemDateSize: baseConfig.itemDateSize,
                  itemAitTextColor: baseConfig.itemAitTextColor,
                  avatarCornerRadius: baseConfig.avatarCornerRadius,
                  itemClick: (info, index) {
                    _handleSelect(info);
                    final original = baseConfig.itemClick;
                    if (original != null) {
                      original(info, index);
                    }
                    return true;
                  },
                  itemLongClick: baseConfig.itemLongClick,
                  avatarClick: (info, index) {
                    _handleSelect(info);
                    final original = baseConfig.avatarClick;
                    if (original != null) {
                      original(info, index);
                    }
                    return true;
                  },
                  avatarLongClick: baseConfig.avatarLongClick,
                  conversationComparator: baseConfig.conversationComparator,
                  lastMessageContentBuilder:
                      baseConfig.lastMessageContentBuilder,
                  clearMessageWhenDeleteSession:
                      baseConfig.clearMessageWhenDeleteSession,
                ),
                index: index,
                backgroundColor: isSelected ? _selectedBackgroundColor : null,
              ),
              if (info.isStickTop())
                const Positioned(
                  left: 0,
                  top: 0,
                  child: IgnorePointer(
                    child: _PinnedCornerBadge(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showContextMenu(BuildContext menuContext, ConversationInfo info,
      Offset globalPosition) async {
    final viewModel = menuContext.read<ConversationViewModel>();
    final bool isPinned = info.isStickTop();
    final bool isMuted = info.isMute();
    final bool isP2P = info.getConversationType() == NIMConversationType.p2p;
    final bool isTeamConversation =
        info.getConversationType() == NIMConversationType.team ||
            info.getConversationType() == NIMConversationType.superTeam;

    final action = await showMenu<_DesktopConversationMenuAction>(
      context: menuContext,
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        globalPosition.dx,
        globalPosition.dy,
      ),
      items: [
        PopupMenuItem<_DesktopConversationMenuAction>(
          value: _DesktopConversationMenuAction.togglePin,
          child: Text(
            isPinned
                ? S.of(menuContext).conversationUnpin
                : S.of(menuContext).conversationPin,
          ),
        ),
        if (isPinned && viewModel.pinnedConversationCount >= 2)
          PopupMenuItem<_DesktopConversationMenuAction>(
            value: _DesktopConversationMenuAction.reorderPins,
            child: Text(S.of(menuContext).conversationReorderPins),
          ),
        if (isP2P)
          PopupMenuItem<_DesktopConversationMenuAction>(
            enabled: isP2P,
            value: _DesktopConversationMenuAction.editRemark,
            child: Text(S.of(menuContext).conversationEditRemark),
          ),
        PopupMenuItem<_DesktopConversationMenuAction>(
          enabled: isP2P || isTeamConversation,
          value: _DesktopConversationMenuAction.toggleMute,
          child: Text(
            isMuted
                ? S.of(menuContext).conversationUnmute
                : S.of(menuContext).conversationMute,
          ),
        ),
        PopupMenuItem<_DesktopConversationMenuAction>(
          value: _DesktopConversationMenuAction.delete,
          child: Text(CS.S.of(context).deleteTitle),
        ),
      ],
    );

    if (!mounted || action == null) {
      return;
    }

    switch (action) {
      case _DesktopConversationMenuAction.togglePin:
        final success = info.isStickTop()
            ? await viewModel.removeStick(info)
            : await viewModel.addStickTop(info);
        if (!success && mounted) {
          ChatToast.toast(S.of(context).networkUnavailableToast);
        }
        break;
      case _DesktopConversationMenuAction.reorderPins:
        await viewModel.beginPinReorder();
        break;
      case _DesktopConversationMenuAction.editRemark:
        await _modifyRemark(info, viewModel);
        break;
      case _DesktopConversationMenuAction.toggleMute:
        await _toggleDoNotDisturb(info);
        break;
      case _DesktopConversationMenuAction.delete:
        await _confirmAndDelete(viewModel, info);
        break;
    }
  }

  Future<void> _modifyRemark(
      ConversationInfo info, ConversationViewModel viewModel) async {
    if (info.getConversationType() != NIMConversationType.p2p) {
      return;
    }
    final alias = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _RemarkEditDialog(
        initialValue: info.getName(),
      ),
    );

    if (!mounted || alias == null) {
      return;
    }

    final trimmed = alias.trim();
    if (!await haveConnectivity()) {
      _showSnack(S.of(context).networkUnavailableToast);
      return;
    }

    final result = await ContactRepo.updateAlias(info.targetId, trimmed);
    if (!mounted) {
      return;
    }

    if (result.isSuccess) {
      viewModel.fetchUserInfo([info.targetId]);
      final String? newAlias = trimmed.isEmpty ? null : trimmed;
      if (mounted) {
        setState(() {
          info.setNickName(newAlias);
          info.conversation.name = newAlias;
        });
      } else {
        info.setNickName(newAlias);
        info.conversation.name = newAlias;
      }
      viewModel.queryConversationList();
      _showSnack(
        trimmed.isEmpty
            ? S.of(context).remarkCleared
            : S.of(context).remarkUpdated,
      );
    } else {
      _showSnack(S.of(context).remarkUpdateFailedWithCode('${result.code}'));
    }
  }

  Future<void> _toggleDoNotDisturb(ConversationInfo info) async {
    if (!await haveConnectivity()) {
      _showSnack(S.of(context).networkUnavailableToast);
      return;
    }
    final bool nextMute = !info.isMute();
    final conversationType = info.getConversationType();
    bool success = false;

    if (conversationType == NIMConversationType.p2p) {
      final result = await ChatMessageRepo.setNotify(info.targetId, !nextMute);
      success = result.isSuccess;
    } else if (conversationType == NIMConversationType.team ||
        conversationType == NIMConversationType.superTeam) {
      success = await TeamRepo.updateTeamNotify(info.targetId, nextMute);
    }

    if (!mounted) {
      return;
    }

    if (success) {
      await _refreshConversationInfo(info);
      _showSnack(
        nextMute
            ? S.of(context).conversationMuteEnabled
            : S.of(context).conversationMuteDisabled,
      );
    } else {
      _showSnack(S.of(context).conversationMuteFailed);
    }
  }

  Future<void> _refreshConversationInfo(ConversationInfo info) async {
    final result = await ConversationRepo.getConversation(
      info.getConversationId(),
    );
    if (!mounted) {
      return;
    }
    final updated = result.data;
    if (updated != null) {
      setState(() {
        info.conversation = updated;
      });
    }
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }
    ChatToast.toast(message);
  }

  Future<void> _confirmAndDelete(
      ConversationViewModel viewModel, ConversationInfo info) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(S.of(dialogContext).conversationDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.of(dialogContext).commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(S.of(dialogContext).commonConfirm),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    viewModel.deleteConversation(info);

    if (!mounted) {
      return;
    }

    if (_selectedConversation?.getConversationId() ==
        info.getConversationId()) {
      setState(() {
        _selectedConversation = null;
        _selectedAnchor = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ConversationViewModel(
        widget.onUnreadCountChanged,
        _desktopItemConfig.conversationComparator,
        _desktopItemConfig.prioritySessionIds,
      ),
      builder: (context, child) {
        final viewModel = context.watch<ConversationViewModel>();
        Global.conversationViewModel = viewModel;
        _tryResolvePending(viewModel);
        if (_selectedConversation != null &&
            !viewModel.conversationList.any((info) =>
                info.getConversationId() ==
                _selectedConversation!.getConversationId())) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _selectedConversation = null;
              });
            }
          });
        }
        _syncSelectedConversationState(viewModel);
        final conversationListPane = _buildConversationListPane();
        if (widget.compactLayout) {
          return conversationListPane;
        }
        final sidebarWidth =
            DesktopLayoutPreferences.resolveConversationSidebarWidth(
                MediaQuery.sizeOf(context).width);
        return Row(
          children: [
            SizedBox(
              width: sidebarWidth,
              child: conversationListPane,
            ),
            const VerticalDivider(
                width: 1, thickness: 1, color: Color(0xFFE4E6EB)),
            Expanded(
              child: Container(
                color: Colors.white,
                child: _selectedConversation == null
                    ? _buildPlaceholder()
                    : ChatPage(
                        key: ValueKey<String>(
                            '${_selectedConversation!.getConversationId()}#${_anchorKey(_selectedAnchor)}'),
                        conversationId:
                            _selectedConversation!.getConversationId(),
                        conversationType:
                            _selectedConversation!.getConversationType(),
                        anchor: _selectedAnchor,
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSidebarTitle() {
    const textStyle = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.bold,
    );
    final listenable = widget.titleListenable;
    if (listenable == null) {
      return Text(S.of(context).message, style: textStyle);
    }
    return ValueListenableBuilder<String>(
      valueListenable: listenable,
      builder: (context, value, _) => Text(
        value,
        style: textStyle,
      ),
    );
  }

  Widget _buildConversationListPane() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          right: BorderSide(color: Color(0xFFE4E6EB), width: 1),
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          elevation: 1,
          centerTitle: false,
          title: _buildSidebarTitle(),
          actions: [
            ConversationPopMenuButton(),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.topWidget != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 0),
                child: widget.topWidget!,
              ),
            Expanded(
              child: Stack(
                children: [
                  PrimaryScrollController(
                    controller: _scrollController,
                    child: Scrollbar(
                      controller: _scrollController,
                      thumbVisibility: Platform.isMacOS,
                      child: ConversationList(
                        config: _desktopItemConfig,
                        onUnreadCountChanged: widget.onUnreadCountChanged,
                        scrollController: _scrollController,
                      ),
                    ),
                  ),
                  if (_showScrollToTop)
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: AnimatedOpacity(
                        opacity: _showScrollToTop ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: FloatingActionButton(
                            mini: true,
                            heroTag: 'conversation_scroll_to_top',
                            onPressed: _scrollToTop,
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF666666),
                            elevation: 3,
                            tooltip: '回到顶部',
                            child:
                                const Icon(Icons.keyboard_arrow_up, size: 20),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Text(
        S.of(context).conversationPlaceholderSelect,
        style: TextStyle(
          fontSize: 16,
          color: '#B0B4BC'.toColor(),
        ),
      ),
    );
  }

  NIMConversationType _inferConversationType(
      String conversationId, NIMConversationType? hint) {
    if (hint != null && hint != NIMConversationType.unknown) {
      return hint;
    }
    final parts = conversationId.split('|');
    if (parts.length >= 3) {
      final typeStr = parts[1];
      switch (typeStr) {
        case '1':
          return NIMConversationType.p2p;
        case '2':
          return NIMConversationType.team;
        case '3':
          return NIMConversationType.superTeam;
        default:
          break;
      }
    }
    if (conversationId.startsWith('team|')) {
      return NIMConversationType.team;
    }
    if (conversationId.startsWith('superTeam|')) {
      return NIMConversationType.superTeam;
    }
    return NIMConversationType.p2p;
  }

  String? _extractConversationTarget(String conversationId) {
    final parts = conversationId.split('|');
    if (parts.length >= 3) {
      return parts[2];
    }
    if (parts.length >= 2) {
      return parts[1];
    }
    return conversationId;
  }

  String _anchorKey(NIMMessage? anchor) {
    if (anchor == null) {
      return '';
    }
    return anchor.messageClientId ??
        anchor.messageServerId ??
        anchor.hashCode.toString();
  }

  String? _buildConversationId(
      String targetId, NIMConversationType conversationType) {
    final myId = IMKitClient.account();
    if (myId == null || myId.isEmpty) {
      return null;
    }
    int typeCode;
    switch (conversationType) {
      case NIMConversationType.team:
        typeCode = 2;
        break;
      case NIMConversationType.superTeam:
        typeCode = 3;
        break;
      case NIMConversationType.p2p:
      default:
        typeCode = 1;
        break;
    }
    return '$myId|$typeCode|$targetId';
  }
}

class _PinnedCornerBadge extends StatelessWidget {
  const _PinnedCornerBadge();

  static const double _size = 16;
  static const Color _color = Color(0xFF2F80FF);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size,
      height: _size,
      child: CustomPaint(
        painter: _PinnedCornerBadgePainter(),
      ),
    );
  }
}

class _PinnedCornerBadgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _PinnedCornerBadge._color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum _DesktopConversationMenuAction {
  togglePin,
  reorderPins,
  editRemark,
  toggleMute,
  delete
}

class _RemarkEditDialog extends StatefulWidget {
  const _RemarkEditDialog({required this.initialValue});

  final String initialValue;

  @override
  State<_RemarkEditDialog> createState() => _RemarkEditDialogState();
}

class _RemarkEditDialogState extends State<_RemarkEditDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(S.of(context).conversationEditRemark),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: S.of(context).conversationRemarkInputHint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(S.of(context).commonCancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(S.of(context).commonConfirm),
        ),
      ],
    );
  }
}
