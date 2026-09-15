import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit_ui/chat_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_helper.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';
import 'package:nim_chatkit_ui/view/money/wechat_red_packet_detail_page.dart';
import 'package:nim_chatkit_ui/view/money/wechat_red_packet_open_page.dart';
import 'package:nim_chatkit_ui/view/money/transfer_bubble_status_text.dart';
import 'package:nim_chatkit_ui/view/money/wechat_transfer_receive_page.dart';

class ChatKitMessageMoneyItem extends StatefulWidget {
  const ChatKitMessageMoneyItem({
    Key? key,
    required this.money,
    required this.isSelf,
    this.senderDisplayName,
    this.onRedPacketGrab,
    this.onActionTap,
    this.onRejectTap,
    this.onRemindTap,
  }) : super(key: key);

  final ChatMoneyMessage money;
  final bool isSelf;
  final String? senderDisplayName;
  final Future<String?> Function()? onRedPacketGrab;
  final Future<bool?> Function()? onActionTap;
  final Future<bool?> Function()? onRejectTap;
  final Future<void> Function()? onRemindTap;

  @override
  State<ChatKitMessageMoneyItem> createState() =>
      _ChatKitMessageMoneyItemState();
}

class _ChatKitMessageMoneyItemState extends State<ChatKitMessageMoneyItem> {
  String? _targetDisplayName;
  String? _transferSenderName;
  bool? _selfClaimed;
  String? _selfClaimedAmount;
  bool? _exclusiveTargetClaimed;

  ChatMoneyMessage get money => widget.money;
  bool get isSelf => widget.isSelf;
  String? get senderDisplayName => widget.senderDisplayName;
  Future<String?> Function()? get onRedPacketGrab => widget.onRedPacketGrab;
  Future<bool?> Function()? get onActionTap => widget.onActionTap;
  Future<bool?> Function()? get onRejectTap => widget.onRejectTap;
  Future<void> Function()? get onRemindTap => widget.onRemindTap;

  @override
  void initState() {
    super.initState();
    MoneyActionExpiredStore.instance.revision.addListener(_onExpiredRevision);
    _loadTargetDisplayName();
    _loadTransferSenderName();
    _loadSelfClaimStatus();
  }

  @override
  void dispose() {
    MoneyActionExpiredStore.instance.revision.removeListener(_onExpiredRevision);
    super.dispose();
  }

  void _onExpiredRevision() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant ChatKitMessageMoneyItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.money.receiverId != widget.money.receiverId ||
        oldWidget.money.redPacketExclusiveReceiverId !=
            widget.money.redPacketExclusiveReceiverId) {
      _loadTargetDisplayName();
    }
    if (oldWidget.money.senderId != widget.money.senderId) {
      _loadTransferSenderName();
    }
    if (oldWidget.money.businessId != widget.money.businessId ||
        oldWidget.money.extra != widget.money.extra) {
      _loadSelfClaimStatus();
    }
  }

  Future<void> _loadSelfClaimStatus() async {
    if (!money.isRedPacket) {
      return;
    }
    final accountId = IMKitClient.account() ?? '';
    if (accountId.isEmpty) {
      return;
    }
    final claimed = await money.hasUserClaimedRedPacket(accountId);
    final amount = await money.resolveClaimedBonusForUser(accountId);
    bool? exclusiveTargetClaimed;
    if (money.isExclusiveRedPacket) {
      final target = money.redPacketExclusiveReceiverId;
      if (target != null && target.isNotEmpty) {
        exclusiveTargetClaimed =
            await money.effectiveRedPacketState?.hasClaimedUser(target);
      }
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _selfClaimed = claimed;
      _selfClaimedAmount = amount;
      _exclusiveTargetClaimed = exclusiveTargetClaimed;
    });
  }

  String? get _targetAccountId {
    if (money.isTransfer) {
      return money.receiverId;
    }
    if (money.isRedPacket && money.isExclusiveRedPacket) {
      return money.redPacketExclusiveReceiverId;
    }
    return null;
  }

  String? get _moneyTeamId {
    if (money.isTransfer) {
      final teamId = money.transferTeamId;
      if (teamId != null && teamId.isNotEmpty) {
        return teamId;
      }
    }
    if (money.isRedPacket) {
      final teamId = money.effectiveRedPacketState?.teamId;
      if (teamId != null && teamId.isNotEmpty) {
        return teamId;
      }
    }
    return null;
  }

  Future<String> _resolveMemberName(String accountId) async {
    return ChatMessageHelper.resolveMemberDisplayName(
      accountId: accountId,
      teamId: _moneyTeamId,
    );
  }

  Future<void> _loadTargetDisplayName() async {
    final accountId = _targetAccountId;
    if (accountId == null || accountId.isEmpty) {
      return;
    }
    final name = await _resolveMemberName(accountId);
    if (!mounted) {
      return;
    }
    setState(() => _targetDisplayName = name);
  }

  Future<void> _loadTransferSenderName() async {
    if (!money.isTransfer) {
      return;
    }
    final accountId = money.senderId;
    if (accountId.isEmpty) {
      return;
    }
    final name = await _resolveMemberName(accountId);
    if (!mounted) {
      return;
    }
    setState(() => _transferSenderName = name);
  }

  String get _transferSenderLabel {
    if (_transferSenderName?.isNotEmpty == true) {
      return _transferSenderName!;
    }
    return money.senderId;
  }

  bool get _isTransferSender {
    final accountId = IMKitClient.account() ?? '';
    return accountId.isNotEmpty && money.senderId == accountId;
  }

  String get _resolvedTargetName {
    if (_targetDisplayName?.isNotEmpty == true) {
      return _targetDisplayName!;
    }
    return _targetAccountId ?? '';
  }

  String get _senderLabel {
    if (senderDisplayName != null && senderDisplayName!.isNotEmpty) {
      return senderDisplayName!;
    }
    return money.senderId;
  }

  bool _hasSelfClaimed(String accountId) {
    if (_selfClaimed != null) {
      return _selfClaimed!;
    }
    final state = money.effectiveRedPacketState;
    return state?.hasClaimedUserInline(accountId) ?? false;
  }

  bool _hasTargetClaimed(String accountId) {
    if (accountId.isEmpty) {
      return false;
    }
    if (accountId == (IMKitClient.account() ?? '')) {
      return _hasSelfClaimed(accountId);
    }
    final state = money.effectiveRedPacketState;
    return state?.hasClaimedUserInline(accountId) ?? false;
  }

  bool _isExclusiveClaimed() {
    if (_exclusiveTargetClaimed == true) {
      return true;
    }
    if (_isRedPacketEmpty()) {
      return true;
    }
    final target = money.redPacketExclusiveReceiverId;
    if (target != null && target.isNotEmpty) {
      return _hasTargetClaimed(target);
    }
    return false;
  }

  bool get _isTransferParty {
    final accountId = IMKitClient.account() ?? '';
    if (accountId.isEmpty) {
      return false;
    }
    if (isSelf || money.senderId == accountId) {
      return true;
    }
    final target = money.receiverId;
    return target != null && target.isNotEmpty && target == accountId;
  }

  bool get _isGroupTransfer {
    if (!money.isTransfer) {
      return false;
    }
    final teamId = money.transferTeamId;
    if (teamId != null && teamId.isNotEmpty) {
      return true;
    }
    return money.transferSubType == MoneyApiService.transferTypeGroup;
  }

  bool _isExclusiveRedPacketTarget(String accountId) {
    if (accountId.isEmpty || !money.isExclusiveRedPacket) {
      return false;
    }
    if (_hasSelfClaimed(accountId)) {
      return true;
    }
    final target = money.redPacketExclusiveReceiverId;
    if (target != null && target.isNotEmpty) {
      return target == accountId;
    }
    return money.canTakeAction(accountId);
  }

  bool _isSingleRecipientReceiver(String accountId) {
    if (isSelf || accountId.isEmpty) {
      return false;
    }
    if (money.isExclusiveRedPacket) {
      return _isExclusiveRedPacketTarget(accountId);
    }
    return money.isSingleRecipientRedPacket;
  }

  bool _isNotTargetParticipant(String accountId) {
    if (accountId.isEmpty || isSelf) {
      return false;
    }
    if (money.isTransfer && _isGroupTransfer) {
      final target = money.receiverId;
      return target != null && target.isNotEmpty && target != accountId;
    }
    if (money.isRedPacket && money.isExclusiveRedPacket) {
      return !_isExclusiveRedPacketTarget(accountId);
    }
    return false;
  }

  bool _isRedPacketExpired() {
    final accountId = IMKitClient.account() ?? '';
    return money.isRedPacketExpiredForDisplay(accountId);
  }

  bool _isRedPacketEmpty() => money.isRedPacketFullyClaimed;

  bool get _isSenderMultiPacket =>
      isSelf && !money.isSingleRecipientRedPacket;

  bool _isGroupMultiPartialExpiredWithRemainder() {
    return money.isPartiallyClaimedWithRemainder && _isRedPacketExpired();
  }

  String? _groupMultiPartialExpiredStatusText(String accountId) {
    if (!_isGroupMultiPartialExpiredWithRemainder()) {
      return null;
    }
    if (_hasSelfClaimed(accountId)) {
      return S.of().moneyBubbleClaimed;
    }
    return S.of().moneyBubbleExpired;
  }

  bool _senderMultiPacketDimmed(String accountId) {
    if (_isRedPacketEmpty() || !money.isPending) {
      return true;
    }
    if (_hasSelfClaimed(accountId)) {
      return true;
    }
    if (_isRedPacketExpired()) {
      return true;
    }
    return false;
  }

  String? _senderMultiPacketStatusText(String accountId) {
    final partialStatus = _groupMultiPartialExpiredStatusText(accountId);
    if (partialStatus != null) {
      return partialStatus;
    }
    if (_isRedPacketEmpty() || !money.isPending) {
      return S.of().moneyBubbleAllClaimed;
    }
    if (_hasSelfClaimed(accountId)) {
      return S.of().moneyBubbleClaimed;
    }
    if (_isRedPacketExpired()) {
      return S.of().moneyBubbleExpired;
    }
    return null;
  }

  bool _isRedPacketClaimed() => money.isRedPacketFullyClaimed;

  String _redPacketDimmedStatusText(String accountId) {
    if (_isSenderMultiPacket) {
      return _senderMultiPacketStatusText(accountId) ?? '';
    }
    final partialStatus = _groupMultiPartialExpiredStatusText(accountId);
    if (partialStatus != null) {
      return partialStatus;
    }
    if (_hasSelfClaimed(accountId)) {
      return S.of().moneyBubbleClaimed;
    }
    if (_isRedPacketClaimed()) {
      if (isSelf && !money.isSingleRecipientRedPacket) {
        return S.of().moneyBubbleAllClaimed;
      }
      return isSelf ? S.of().moneyBubbleClaimed : S.of().moneyBubbleAllClaimed;
    }
    if (_isRedPacketExpired()) {
      return S.of().moneyBubbleExpired;
    }
    return S.of().moneyBubbleClaimed;
  }

  bool get _canOpenRedPacket {
    if (!money.isRedPacket) {
      return false;
    }
    if (_selfClaimed == true) {
      return false;
    }
    if (_isRedPacketExpired()) {
      return false;
    }
    if (isSelf && money.isSingleRecipientRedPacket) {
      return false;
    }
    final accountId = IMKitClient.account() ?? '';
    if (accountId.isEmpty) {
      return false;
    }
    return money.canTakeAction(accountId) && onRedPacketGrab != null;
  }

  bool get _showRedPacketDimmed {
    if (!money.isRedPacket) {
      return false;
    }
    final accountId = IMKitClient.account() ?? '';
    if (_isNotTargetParticipant(accountId)) {
      return _isRedPacketExpired() || _isExclusiveClaimed();
    }
    if (isSelf) {
      if (_isSenderMultiPacket) {
        return _senderMultiPacketDimmed(accountId);
      }
      if (_hasSelfClaimed(accountId)) {
        return true;
      }
      if (_isRedPacketClaimed() || _isRedPacketExpired()) {
        return true;
      }
      return false;
    }
    return _hasSelfClaimed(accountId) ||
        _isRedPacketExpired() ||
        _isRedPacketEmpty() ||
        !money.isPending;
  }

  bool get _showTransferDimmed {
    if (!money.isTransfer) {
      return false;
    }
    final accountId = IMKitClient.account() ?? '';
    if (_isNotTargetParticipant(accountId)) {
      return true;
    }
    if (money.isTransferExpired) {
      return true;
    }
    return !money.isPending;
  }

  ChatTransferBubbleStatus _transferBubbleStatus() {
    final accountId = IMKitClient.account() ?? '';
    final isObserver = (_isGroupTransfer && !_isTransferParty) ||
        _isNotTargetParticipant(accountId);
    return money.resolveTransferBubbleStatus(
      isTransferSender: _isTransferSender,
      isObserver: isObserver,
    );
  }

  Widget _buildTransferBubbleIcon(ChatTransferBubbleStatus status) {
    switch (status) {
      case ChatTransferBubbleStatus.pendingSender:
      case ChatTransferBubbleStatus.pendingReceiver:
      case ChatTransferBubbleStatus.observerNoNeed:
        return Image.asset(
          'images/redpacket/im_transfer.webp',
          package: kPackage,
          width: 36,
          height: 36,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.payments_outlined,
            size: 28,
            color: Colors.white,
          ),
        );
      case ChatTransferBubbleStatus.received:
        return Image.asset(
          'images/redpacket/im_transfer_success.webp',
          package: kPackage,
          width: 36,
          height: 36,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.check_circle_outline,
            size: 28,
            color: Colors.white,
          ),
        );
      case ChatTransferBubbleStatus.refundedOriginal:
        return const _TransferStateCircleIcon(
          type: _TransferStateCircleIconType.refunded,
        );
      case ChatTransferBubbleStatus.refundedNew:
        return const _TransferStateCircleIcon(
          type: _TransferStateCircleIconType.refunded,
        );
      case ChatTransferBubbleStatus.expired:
        return const _TransferStateCircleIcon(
          type: _TransferStateCircleIconType.expired,
        );
    }
  }

  Future<void> _handleTap(BuildContext context) async {
    if (money.isRedPacket) {
      await _handleRedPacketTap(context);
      return;
    }
    if (money.isTransfer) {
      await _handleTransferTap(context);
    }
  }

  String? _resolveSelfClaimedAmount(String accountId) {
    if (_selfClaimedAmount != null && _selfClaimedAmount!.isNotEmpty) {
      return _selfClaimedAmount;
    }
    return money.claimedBonusForUser(accountId);
  }

  Future<void> _openRedPacketDetail(
    BuildContext context, {
    String? claimedAmount,
  }) async {
    final accountId = IMKitClient.account() ?? '';
    final resolvedAmount = claimedAmount ??
        (_hasSelfClaimed(accountId)
            ? _resolveSelfClaimedAmount(accountId)
            : null);
    await NavigationHelper.pushPage<void>(
      context,
      (_) => WeChatRedPacketDetailPage(
        money: money,
        senderDisplayName: _senderLabel,
        claimedAmount: resolvedAmount,
      ),
    );
  }
  bool _isGroupRedPacket() {
    final state = money.effectiveRedPacketState;
    return state?.teamId?.isNotEmpty ?? false;
  }

  RedPacketCoverMode _resolveExpiredCoverMode() {
    if (_isGroupRedPacket() && !money.isSingleRecipientRedPacket) {
      return RedPacketCoverMode.expiredOver24Hours;
    }
    return RedPacketCoverMode.expiredOnDate;
  }

  bool _wasRedPacketClaimed() {
    return _isRedPacketClaimed() ||
        (money.isExclusiveRedPacket && _isExclusiveClaimed());
  }

  bool _isRedPacketSender(String accountId) {
    return isSelf ||
        (accountId.isNotEmpty && money.senderId == accountId);
  }

  bool _shouldShowClaimedExpiredCover(String accountId) {
    if (!_isRedPacketExpired()) {
      return false;
    }
    if (_hasSelfClaimed(accountId)) {
      return true;
    }
    return _isRedPacketSender(accountId) && _wasRedPacketClaimed();
  }

  Future<void> _showRedPacketCover(
    BuildContext context, {
    required RedPacketCoverMode mode,
    String? claimedAmount,
    String? exclusiveTargetName,
  }) async {
    await WeChatRedPacketOpenPage.show(
      context,
      money: money,
      senderDisplayName: _senderLabel,
      mode: mode,
      claimedAmount: claimedAmount,
      exclusiveTargetName: exclusiveTargetName,
      onOpen: mode == RedPacketCoverMode.open ? onRedPacketGrab : null,
    );
  }

  Future<void> _handleRedPacketTap(BuildContext context) async {
    final accountId = IMKitClient.account() ?? '';
    final expired = _isRedPacketExpired();
    final claimed = _hasSelfClaimed(accountId);
    final isGroup = _isGroupRedPacket();
    final isSingleReceiver = _isSingleRecipientReceiver(accountId);

    if (money.isExclusiveRedPacket && _isNotTargetParticipant(accountId)) {
      await _showRedPacketCover(
        context,
        mode: RedPacketCoverMode.exclusiveRestricted,
        exclusiveTargetName: _resolvedTargetName,
      );
      return;
    }

    if (money.isExclusiveRedPacket &&
        _isRedPacketSender(accountId) &&
        expired) {
      await _showRedPacketCover(
        context,
        mode: _resolveExpiredCoverMode(),
        claimedAmount: '',
      );
      return;
    }

    if (claimed) {
      if (expired) {
        await _showRedPacketCover(
          context,
          mode: _resolveExpiredCoverMode(),
          claimedAmount: _resolveSelfClaimedAmount(accountId) ?? '',
        );
        return;
      }
      await _openRedPacketDetail(
        context,
        claimedAmount: _resolveSelfClaimedAmount(accountId),
      );
      return;
    }

    if (_shouldShowClaimedExpiredCover(accountId)) {
      await _showRedPacketCover(
        context,
        mode: _resolveExpiredCoverMode(),
        claimedAmount: _isRedPacketSender(accountId) ? '' : null,
      );
      return;
    }

    if (!isSelf && _isRedPacketEmpty()) {
      await _showRedPacketCover(
        context,
        mode: RedPacketCoverMode.fullyClaimed,
      );
      return;
    }

    if (isGroup && expired) {
      await _showRedPacketCover(
        context,
        mode: RedPacketCoverMode.expiredOver24Hours,
      );
      return;
    }

    if (isSingleReceiver) {
      if (expired) {
        await _showRedPacketCover(
          context,
          mode: _resolveExpiredCoverMode(),
        );
        return;
      }
      if (_canOpenRedPacket) {
        await _showRedPacketCover(context, mode: RedPacketCoverMode.open);
        return;
      }
    }

    if (_canOpenRedPacket) {
      await _showRedPacketCover(context, mode: RedPacketCoverMode.open);
      return;
    }

    if (isSelf) {
      await _openRedPacketDetail(context);
      return;
    }

    if (_isRedPacketEmpty()) {
      await _showRedPacketCover(
        context,
        mode: RedPacketCoverMode.fullyClaimed,
      );
      return;
    }

    await _openRedPacketDetail(context);
  }

  Future<void> _handleTransferTap(BuildContext context) async {
    final accountId = IMKitClient.account() ?? '';
    final observer = _isNotTargetParticipant(accountId);
    final isTransferSender = _isTransferSender;
    final canReject =
        !observer && money.canRejectTransfer(accountId) && onRejectTap != null;

    await NavigationHelper.pushPage<bool>(
      context,
      (_) => WeChatTransferReceivePage(
        money: money,
        senderDisplayName: _transferSenderLabel,
        peerDisplayName: isTransferSender || observer
            ? (_resolvedTargetName.isNotEmpty
                ? _resolvedTargetName
                : money.receiverId)
            : _transferSenderLabel,
        isSelf: isTransferSender,
        observer: observer,
        onConfirm:
            observer ? () async => false : (onActionTap ?? () async => false),
        onReject: canReject ? onRejectTap : null,
        onRemind: !observer && isTransferSender && money.isPending
            ? onRemindTap
            : null,
      ),
    );
  }

  String _bubbleTitle() {
    if (money.isRedPacket) {
      final greeting = money.title.trim();
      return greeting.isNotEmpty ? greeting : S.of().moneyGreetingDefault;
    }
    return S.of().moneyBubbleTransfer;
  }

  String? _bubbleSubtitle() {
    if (money.isTransfer) {
      if (money.amount.isEmpty) {
        return null;
      }
      return '¥${money.amount}';
    }
    return null;
  }

  String _redPacketGreetingText() {
    if (money.isExclusiveRedPacket) {
      final name = _resolvedTargetName;
      if (name.isNotEmpty) {
        return S.of().moneyBubbleExclusiveFor(name);
      }
    }
    final greeting = money.title.trim();
    return greeting.isNotEmpty ? greeting : S.of().moneyGreetingDefault;
  }

  String? _redPacketStatusText() {
    final accountId = IMKitClient.account() ?? '';
    if (money.isExclusiveRedPacket) {
      if (_hasSelfClaimed(accountId)) {
        return S.of().moneyBubbleClaimed;
      }
      if (_isExclusiveClaimed()) {
        if (isSelf && !_hasSelfClaimed(accountId)) {
          return S.of().moneyBubbleWasClaimed;
        }
        return S.of().moneyBubbleClaimed;
      }
      if (_isRedPacketExpired()) {
        return S.of().moneyBubbleExpired;
      }
      final greeting = money.title.trim();
      return greeting.isNotEmpty ? greeting : S.of().moneyGreetingDefault;
    }
    if (_isNotTargetParticipant(accountId)) {
      return S.of().moneyBubbleNoNeedClaim;
    }
    if (_isSenderMultiPacket) {
      return _senderMultiPacketStatusText(accountId);
    }
    if (!_showRedPacketDimmed) {
      return null;
    }
    return _redPacketDimmedStatusText(accountId);
  }

  String _transferAmountText() {
    if (_isGroupTransfer) {
      if (money.isReceiveEvent) {
        final fromName = _resolvedTargetName.isNotEmpty
            ? _resolvedTargetName
            : (money.receiverId ?? '');
        if (money.amount.isNotEmpty) {
          return S.of().moneyBubbleGroupTransferFromAmount(
                fromName,
                money.amount,
              );
        }
        return S.of().moneyBubbleGroupTransferFrom(fromName);
      }
      final name = _resolvedTargetName.isNotEmpty
          ? _resolvedTargetName
          : (money.receiverId ?? '');
      if (_isTransferParty && money.amount.isNotEmpty) {
        return S.of().moneyBubbleGroupTransferToAmount(name, money.amount);
      }
      return S.of().moneyBubbleGroupTransferTo(name);
    }
    if (money.amount.isEmpty) {
      return S.of().moneyBubbleTransfer;
    }
    return '¥${money.amount}';
  }

  String _transferStatusText() {
    final status = _transferBubbleStatus();
    if (_isGroupTransfer && money.isReceiveEvent) {
      return S.of().moneyBubbleReceived;
    }
    if (_isGroupTransfer &&
        status == ChatTransferBubbleStatus.received &&
        !money.isReceiveEvent) {
      return S.of().moneyBubblePeerReceived;
    }
    return transferBubbleStatusText(
      status,
      S.of(),
      isReceiveEvent: money.isReceiveEvent,
      transferNote: money.note,
    );
  }

  String _bubbleFooterStatus() {
    if (money.isRedPacket) {
      if (_showRedPacketDimmed) {
        final accountId = IMKitClient.account() ?? '';
        return _redPacketDimmedStatusText(accountId);
      }
      return '';
    }
    if (money.isTransfer) {
      return '';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final dimmed = _showRedPacketDimmed || _showTransferDimmed;
    String bgPath;
    Widget? transferIcon;
    if (money.isRedPacket) {
      bgPath = isSelf
          ? 'images/redpacket/im_redpacket_right_bg.webp'
          : 'images/redpacket/im_redpacket_left_bg.webp';
    } else {
      bgPath = dimmed
          ? (isSelf
              ? 'images/redpacket/im_chat_transfer_right_bg_disable.webp'
              : 'images/redpacket/im_chat_transfer_left_bg_disable.webp')
          : (isSelf
              ? 'images/redpacket/im_chat_transfer_right_bg.webp'
              : 'images/redpacket/im_chat_transfer_left_bg.webp');
      transferIcon = _buildTransferBubbleIcon(_transferBubbleStatus());
    }

    final iconPath = money.isRedPacket
        ? 'images/redpacket/icon_small_redpacket.webp'
        : 'images/redpacket/im_transfer.webp';

    final title = _bubbleTitle();
    final subtitle = _bubbleSubtitle();
    final footerStatus = _bubbleFooterStatus();
    final brand = money.isRedPacket
        ? S.of().moneyBrandRedPacket
        : S.of().moneyBrandTransfer;

    final titleColor =
        money.isRedPacket ? const Color(0xFFFFF0C8) : Colors.white;
    final subtitleColor = money.isRedPacket
        ? const Color(0xFFFFF4D9)
        : Colors.white.withValues(alpha: 0.95);

    final content = money.isTransfer
        ? _buildTransferBubbleContent(
            icon: transferIcon!,
            amountText: _transferAmountText(),
            statusText: _transferStatusText(),
            brand: brand,
            contentOpacity: _transferBubbleStatus() ==
                    ChatTransferBubbleStatus.refundedOriginal
                ? 0.55
                : 1,
          )
        : money.isRedPacket
            ? _buildRedPacketBubbleContent(
                iconPath: iconPath,
                greetingText: _redPacketGreetingText(),
                statusText: _redPacketStatusText(),
                brand: brand,
                dimmed: dimmed,
              )
            : _buildBubbleContent(
                iconPath: iconPath,
                title: title,
                subtitle: subtitle,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
                brand: brand,
                footerStatus: footerStatus,
              );

    Widget bubble = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight:
              money.isTransfer ? WeChatMoneyTheme.transferBubbleMinHeight : 0,
        ),
        child: SizedBox(
          width: WeChatMoneyTheme.bubbleWidth,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Positioned.fill(
                child: Image.asset(
                  bgPath,
                  package: kPackage,
                  fit: BoxFit.fill,
                  errorBuilder: (_, __, ___) => Container(
                    color: money.isRedPacket
                        ? WeChatMoneyTheme.redPacketDeep
                        : WeChatMoneyTheme.transferPrimary,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  money.isRedPacket && !isSelf ? 16 : 12,
                  10,
                  12,
                  money.isTransfer ? 10 : 8,
                ),
                child: content,
              ),
            ],
          ),
        ),
      ),
    );

    if (dimmed && money.isRedPacket) {
      bubble = Opacity(
        opacity: WeChatMoneyTheme.dimRedPacketOpacity,
        child: bubble,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _handleTap(context),
      child: bubble,
    );
  }

  Widget _buildBubbleContent({
    required String iconPath,
    required String title,
    required String? subtitle,
    required Color titleColor,
    required Color subtitleColor,
    required String brand,
    required String footerStatus,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              iconPath,
              package: kPackage,
              width: 36,
              height: 36,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Icon(
                money.isRedPacket ? Icons.redeem : Icons.payments_outlined,
                size: 28,
                color: titleColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: titleColor,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: subtitleColor,
                        height: 1.1,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              brand,
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.88),
              ),
            ),
            const Spacer(),
            if (footerStatus.isNotEmpty)
              Text(
                footerStatus,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildRedPacketBubbleContent({
    required String iconPath,
    required String greetingText,
    required String? statusText,
    required String brand,
    required bool dimmed,
  }) {
    const titleColor = Color(0xFFFFF0C8);
    final subtitleColor = titleColor.withValues(alpha: dimmed ? 0.75 : 0.92);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              iconPath,
              package: kPackage,
              width: 36,
              height: 36,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.redeem,
                size: 28,
                color: titleColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greetingText,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: titleColor.withValues(alpha: dimmed ? 0.82 : 1),
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (statusText != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: subtitleColor,
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          brand,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.88),
          ),
        ),
      ],
    );
  }

  Widget _buildTransferBubbleContent({
    required Widget icon,
    required String amountText,
    required String statusText,
    required String brand,
    double contentOpacity = 1,
  }) {
    const textColor = Colors.white;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    amountText,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                      height: 1.15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: textColor.withValues(alpha: 0.95),
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          brand,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.88),
          ),
        ),
      ],
    );
    if (contentOpacity >= 1) {
      return content;
    }
    return Opacity(opacity: contentOpacity, child: content);
  }
}

enum _TransferStateCircleIconType { refunded, expired }

class _TransferStateCircleIcon extends StatelessWidget {
  const _TransferStateCircleIcon({
    required this.type,
    this.opacity = 1,
  });

  final _TransferStateCircleIconType type;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final icon = SizedBox(
      width: 36,
      height: 36,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 31,
            height: 31,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.4),
            ),
          ),
          if (type == _TransferStateCircleIconType.refunded)
            const Icon(
              Icons.reply,
              color: Colors.white,
              size: 18,
            )
          else
            const Text(
              '!',
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w600,
                height: 1,
              ),
            ),
        ],
      ),
    );
    if (opacity >= 1) {
      return icon;
    }
    return Opacity(opacity: opacity, child: icon);
  }
}
