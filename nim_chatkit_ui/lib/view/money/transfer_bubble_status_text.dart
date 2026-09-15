import 'package:common/common.dart';
import 'package:nim_chatkit_ui/l10n/chat_localization/chat_kit_client_localizations.dart';

String transferBubbleStatusText(
  ChatTransferBubbleStatus status,
  ChatKitClientLocalizations l10n, {
  bool isReceiveEvent = false,
  String? transferNote,
}) {
  switch (status) {
    case ChatTransferBubbleStatus.pendingSender:
      return l10n.moneyBubbleWaitPeer;
    case ChatTransferBubbleStatus.pendingReceiver:
      final note = transferNote?.trim();
      if (note != null && note.isNotEmpty) {
        return note;
      }
      return l10n.moneyBubbleWaitYou;
    case ChatTransferBubbleStatus.received:
      return isReceiveEvent
          ? l10n.moneyBubbleReceived
          : l10n.moneyBubblePeerReceived;
    case ChatTransferBubbleStatus.expired:
      return l10n.moneyBubbleExpired;
    case ChatTransferBubbleStatus.refundedOriginal:
      return l10n.moneyBubbleWasRefunded;
    case ChatTransferBubbleStatus.refundedNew:
      return l10n.moneyBubbleRefunded;
    case ChatTransferBubbleStatus.observerNoNeed:
      return l10n.moneyBubbleNoNeedReceive;
  }
}

String transferConversationPreviewText(
  ChatMoneyMessage money,
  ChatKitClientLocalizations l10n,
  String accountId,
) {
  final isSender = accountId.isNotEmpty && money.senderId == accountId;
  final isReceiver =
      accountId.isNotEmpty && money.receiverId == accountId;
  final isGroupTransfer = _isGroupTransfer(money);
  final isObserver = isGroupTransfer && !isSender && !isReceiver;
  final status = money.resolveTransferBubbleStatus(
    isTransferSender: isSender,
    isObserver: isObserver,
  );
  final text = transferBubbleStatusText(
    status,
    l10n,
    isReceiveEvent: money.isReceiveEvent,
    transferNote: money.note,
  );
  if (status == ChatTransferBubbleStatus.pendingReceiver) {
    return text;
  }
  return '${l10n.moneyConversationTransfer} $text';
}

bool _isGroupTransfer(ChatMoneyMessage money) {
  final teamId = money.transferTeamId;
  if (teamId != null && teamId.isNotEmpty) {
    return true;
  }
  return money.transferSubType == MoneyApiService.transferTypeGroup;
}
