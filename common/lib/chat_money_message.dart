import 'dart:convert';
import 'dart:math' as math;

import 'package:common/money_action_expired_store.dart';
import 'package:common/money_api_service.dart';
import 'package:common/remote_json_file.dart';

const String kCustomMessageRedPacketKey = 'redpacket_v1';
const String kCustomMessageTransferKey = 'transfer_v1';

class ChatRedPacketReceiver {
  const ChatRedPacketReceiver({
    required this.username,
    required this.bonus,
    required this.ts,
  });

  final String username;
  final String bonus;
  final int ts;

  Map<String, dynamic> toMap() {
    return {'username': username, 'bonus': bonus, 'ts': ts};
  }

  Map<String, dynamic> toCompactMap() {
    return {'u': username, 'b': bonus, 't': ts};
  }

  static List<ChatRedPacketReceiver> listFromJson(dynamic decoded) {
    if (decoded is! List) {
      return const <ChatRedPacketReceiver>[];
    }
    final receivers = <ChatRedPacketReceiver>[];
    for (final item in decoded) {
      final receiver = fromMap(item);
      if (receiver != null) {
        receivers.add(receiver);
      }
    }
    return receivers;
  }

  static List<ChatRedPacketReceiver> listFromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const <ChatRedPacketReceiver>[];
    }
    try {
      return listFromJson(jsonDecode(raw));
    } catch (_) {
      return const <ChatRedPacketReceiver>[];
    }
  }

  static ChatRedPacketReceiver? fromMap(dynamic value) {
    if (value is! Map) {
      return null;
    }
    final username =
        (value['username'] ?? value['u'])?.toString().trim() ?? '';
    if (username.isEmpty) {
      return null;
    }
    return ChatRedPacketReceiver(
      username: username,
      bonus: (value['bonus'] ?? value['b'])?.toString() ?? '0.00',
      ts: ChatMoneyMessage._toInt(value['ts'] ?? value['t']) ?? 0,
    );
  }
}

/// 转账气泡/会话列表展示状态
enum ChatTransferBubbleStatus {
  pendingSender,
  pendingReceiver,
  received,
  expired,
  refundedOriginal,
  refundedNew,
  observerNoNeed,
}

class ChatRedPacketState {
  static const String stateCreated = 'created';
  static const String stateClaimed = 'claimed';
  static const String stateRefunded = 'refunded';

  static final Map<String, Future<List<ChatRedPacketReceiver>>>
      _receiversCache = <String, Future<List<ChatRedPacketReceiver>>>{};

  const ChatRedPacketState({
    required this.username,
    required this.amount,
    required this.remainAmount,
    required this.num,
    required this.remainNum,
    this.subType,
    this.teamId,
    this.toUsername,
    this.remark = '',
    this.state,
    this.tradeNo,
    this.receivers = const <ChatRedPacketReceiver>[],
    this.receiversRemoteRef,
    this.mode = 'normal',
    this.exclusiveReceiverId,
  });

  final String username;
  final String amount;
  final String remainAmount;
  final int num;
  final int remainNum;
  final String? subType;
  final String? teamId;
  final String? toUsername;
  final String remark;
  final String? state;
  final String? tradeNo;
  final List<ChatRedPacketReceiver> receivers;

  /// 红包个数 > 100 时 receivers 为远端 JSON 文件引用（URL 或 StringOffset 编码）。
  final String? receiversRemoteRef;

  /// 本地调试模式（luck / normal / exclusive）
  final String mode;
  final String? exclusiveReceiverId;

  String get resolvedSubType {
    if (subType != null && subType!.isNotEmpty) {
      return subType!;
    }
    return switch (mode) {
      'luck' => MoneyApiService.redPacketTypeGroupLucky,
      'exclusive' => MoneyApiService.redPacketTypeGroupExclusive,
      'normal' when teamId != null && teamId!.isNotEmpty =>
        MoneyApiService.redPacketTypeGroupNormal,
      _ => MoneyApiService.redPacketTypePersonal,
    };
  }

  String get resolvedMode {
    return switch (resolvedSubType) {
      MoneyApiService.redPacketTypeGroupLucky => 'luck',
      MoneyApiService.redPacketTypeGroupNormal => 'normal',
      MoneyApiService.redPacketTypeGroupExclusive => 'exclusive',
      MoneyApiService.redPacketTypePersonal => 'personal',
      _ => 'normal',
    };
  }

  String? get resolvedExclusiveReceiverId {
    if (exclusiveReceiverId != null && exclusiveReceiverId!.isNotEmpty) {
      return exclusiveReceiverId;
    }
    if (resolvedSubType == MoneyApiService.redPacketTypeGroupExclusive ||
        resolvedSubType == MoneyApiService.redPacketTypePersonal) {
      return toUsername;
    }
    return null;
  }

  bool get isFinished {
    if (isClaimed || isRefunded) {
      return true;
    }
    if (remainNum <= 0) {
      return true;
    }
    final remainCents = ChatMoneyMessage._amountToCents(remainAmount);
    return remainCents <= 0;
  }

  String get normalizedState {
    final raw = state?.trim().toLowerCase();
    if (raw == stateClaimed || raw == stateRefunded) {
      return raw!;
    }
    if (raw == stateCreated) {
      return stateCreated;
    }
    // 兼容旧数据：expired -> refunded
    if (raw == 'expired') {
      return stateRefunded;
    }
    if (isFinished) {
      return stateClaimed;
    }
    return stateCreated;
  }

  bool get isCreated => normalizedState == stateCreated;

  bool get isClaimed => normalizedState == stateClaimed;

  bool get isRefunded => normalizedState == stateRefunded;

  bool hasClaimedUserInline(String accountId) {
    return receivers.any((e) => e.username == accountId);
  }

  String? claimedBonusForUserInline(String accountId) {
    for (final receiver in receivers.reversed) {
      if (receiver.username == accountId && receiver.bonus.isNotEmpty) {
        return receiver.bonus;
      }
    }
    return null;
  }

  Future<bool> hasClaimedUser(String accountId) async {
    if (hasClaimedUserInline(accountId)) {
      return true;
    }
    final list = await resolveReceivers();
    return list.any((e) => e.username == accountId);
  }

  Future<String?> resolveClaimedBonusForUser(String accountId) async {
    final inline = claimedBonusForUserInline(accountId);
    if (inline != null) {
      return inline;
    }
    final list = await resolveReceivers();
    for (final receiver in list.reversed) {
      if (receiver.username == accountId && receiver.bonus.isNotEmpty) {
        return receiver.bonus;
      }
    }
    return null;
  }

  Future<List<ChatRedPacketReceiver>> resolveReceivers() {
    if (receivers.isNotEmpty) {
      return Future<List<ChatRedPacketReceiver>>.value(receivers);
    }
    final ref = receiversRemoteRef?.trim();
    if (ref == null || ref.isEmpty) {
      return Future<List<ChatRedPacketReceiver>>.value(receivers);
    }
    return _receiversCache.putIfAbsent(ref, () async {
      final url = RemoteJsonFileLoader.resolveDownloadUrl(ref);
      // ignore: avoid_print
      print('ddd== resolveReceivers rawRef=$ref url=$url');
      final text = await RemoteJsonFileLoader.loadText(ref);
      // ignore: avoid_print
      print('ddd== resolveReceivers rawRef=$ref data=$text');
      if (text == null || text.trim().isEmpty) {
        // ignore: avoid_print
        print('ddd== resolveReceivers rawRef=$ref parsedCount=0');
        return const <ChatRedPacketReceiver>[];
      }
      final parsed = ChatRedPacketReceiver.listFromJsonString(text);
      // ignore: avoid_print
      print(
        'ddd== resolveReceivers rawRef=$ref parsedCount=${parsed.length}',
      );
      return parsed;
    });
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'type': 'red_packet',
      'username': username,
      'amount': amount,
      'remain_amount': remainAmount,
      'num': num,
      'remain_num': remainNum,
      'state': normalizedState,
      'receivers': receivers.map((e) => e.toMap()).toList(),
    };
    final resolved = resolvedSubType;
    if (resolved.isNotEmpty) {
      map['sub_type'] = resolved;
    }
    if (tradeNo != null && tradeNo!.isNotEmpty) {
      map['trade_no'] = tradeNo;
    }
    if (teamId != null && teamId!.isNotEmpty) {
      map['team_id'] = teamId;
    }
    if (toUsername != null && toUsername!.isNotEmpty) {
      map['to_username'] = toUsername;
    }
    if (remark.isNotEmpty) {
      map['remark'] = remark;
    }
    return map;
  }

  ChatRedPacketState copyWith({
    String? username,
    String? amount,
    String? remainAmount,
    int? num,
    int? remainNum,
    String? subType,
    String? teamId,
    String? toUsername,
    String? remark,
    String? state,
    String? tradeNo,
    List<ChatRedPacketReceiver>? receivers,
    String? receiversRemoteRef,
    String? mode,
    String? exclusiveReceiverId,
  }) {
    return ChatRedPacketState(
      username: username ?? this.username,
      amount: amount ?? this.amount,
      remainAmount: remainAmount ?? this.remainAmount,
      num: num ?? this.num,
      remainNum: remainNum ?? this.remainNum,
      subType: subType ?? this.subType,
      teamId: teamId ?? this.teamId,
      toUsername: toUsername ?? this.toUsername,
      remark: remark ?? this.remark,
      state: state ?? this.state,
      tradeNo: tradeNo ?? this.tradeNo,
      receivers: receivers ?? this.receivers,
      receiversRemoteRef: receiversRemoteRef ?? this.receiversRemoteRef,
      mode: mode ?? this.mode,
      exclusiveReceiverId: exclusiveReceiverId ?? this.exclusiveReceiverId,
    );
  }

  static ChatRedPacketState? fromMap(dynamic value) {
    if (value is! Map) {
      return null;
    }
    final type = value['type']?.toString();
    if (type != null && type.isNotEmpty && type != 'red_packet') {
      return null;
    }
    final username = value['username']?.toString() ?? '';
    if (username.isEmpty) {
      return null;
    }
    final rawReceivers = value['receivers'];
    final packetNum = ChatMoneyMessage._toInt(value['num']) ?? 1;
    final receivers = <ChatRedPacketReceiver>[];
    String? receiversRemoteRef;
    if (_isReceiversRemoteRef(rawReceivers, packetNum)) {
      receiversRemoteRef = rawReceivers.toString().trim();
    } else if (rawReceivers is List) {
      receivers.addAll(ChatRedPacketReceiver.listFromJson(rawReceivers));
    } else if (rawReceivers is String &&
        RemoteJsonFileLoader.looksLikeInlineJson(rawReceivers)) {
      receivers.addAll(ChatRedPacketReceiver.listFromJsonString(rawReceivers));
    }

    final subType = value['sub_type']?.toString();
    final toUsername = value['to_username']?.toString();
    final teamId = value['team_id']?.toString();
    final tradeNo = value['trade_no']?.toString();
    final legacyMode = _legacyModeFromSubType(subType, toUsername, teamId);

    return ChatRedPacketState(
      username: username,
      amount: value['amount']?.toString() ?? '0.00',
      remainAmount: value['remain_amount']?.toString() ?? '0.00',
      num: ChatMoneyMessage._toInt(value['num']) ?? 1,
      remainNum: ChatMoneyMessage._toInt(value['remain_num']) ?? 1,
      subType: subType,
      teamId: teamId,
      toUsername: toUsername,
      remark: value['remark']?.toString() ?? '',
      state: value['state']?.toString(),
      tradeNo: tradeNo,
      receivers: receivers,
      receiversRemoteRef: receiversRemoteRef,
      mode: legacyMode,
      exclusiveReceiverId:
          legacyMode == 'exclusive' ? toUsername : null,
    );
  }

  static bool _isReceiversRemoteRef(dynamic rawReceivers, int packetNum) {
    if (rawReceivers is! String) {
      return false;
    }
    final trimmed = rawReceivers.trim();
    if (trimmed.isEmpty || RemoteJsonFileLoader.looksLikeInlineJson(trimmed)) {
      return false;
    }
    if (RemoteJsonFileLoader.resolveDownloadUrl(trimmed) != null) {
      return true;
    }
    return packetNum > 100;
  }

  static String _legacyModeFromSubType(
    String? subType,
    String? toUsername,
    String? teamId,
  ) {
    return switch (subType) {
      MoneyApiService.redPacketTypeGroupLucky => 'luck',
      MoneyApiService.redPacketTypeGroupNormal => 'normal',
      MoneyApiService.redPacketTypeGroupExclusive => 'exclusive',
      MoneyApiService.redPacketTypePersonal => 'personal',
      _ => (teamId != null &&
              teamId.isNotEmpty &&
              toUsername != null &&
              toUsername.isNotEmpty)
          ? 'exclusive'
          : (teamId != null && teamId.isNotEmpty ? 'luck' : 'normal'),
    };
  }
}

class _RedPacketRuntimeStateCache {
  static final Map<String, ChatRedPacketState> _cache =
      <String, ChatRedPacketState>{};

  static String _rootBusinessId(ChatMoneyMessage money) {
    final root = money.relatedBusinessId;
    if (root != null && root.isNotEmpty) {
      return root;
    }
    return money.businessId;
  }

  static void save(ChatMoneyMessage money, ChatRedPacketState state) {
    _cache[_rootBusinessId(money)] = state;
  }

  static ChatRedPacketState? get(ChatMoneyMessage money) {
    return _cache[_rootBusinessId(money)];
  }
}

class ChatMoneyMessage {
  static const int transferType = 302;

  static const String statusPending = 'pending';
  static const String statusDone = 'done';

  static const String transferStateCreated = 'created';
  static const String transferStateReceived = 'received';
  static const String transferStateRejected = 'rejected';
  static const String transferStateRefunded = 'refunded';
  static const String transferStateExpired = 'expired';

  static const String redPacketStateCreated = ChatRedPacketState.stateCreated;
  static const String redPacketStateClaimed = ChatRedPacketState.stateClaimed;
  static const String redPacketStateRefunded = ChatRedPacketState.stateRefunded;

  static const String _keyType = 'type';
  static const String _keyData = 'data';
  static const String _keyVersion = 'version';
  static const String _keyBiz = 'biz';
  static const String _keyEvent = 'event';
  static const String _keyBusinessId = 'businessId';
  static const String _keySenderId = 'senderId';
  static const String _keyReceiverId = 'receiverId';
  static const String _keyAmount = 'amount';
  static const String _keyCurrency = 'currency';
  static const String _keyTitle = 'title';
  static const String _keyNote = 'note';
  static const String _keyStatus = 'status';
  static const String _keyCreatedAt = 'createdAt';
  static const String _keyRelatedBusinessId = 'relatedBusinessId';
  static const String _keyExtra = 'extra';

  final int version;
  final String biz;
  final String event;
  final String businessId;
  final String senderId;
  final String? receiverId;
  final String amount;
  final String currency;
  final String title;
  final String note;
  final String status;
  final int createdAt;
  final String? relatedBusinessId;
  final Map<String, dynamic>? extra;

  const ChatMoneyMessage({
    this.version = 1,
    required this.biz,
    required this.event,
    required this.businessId,
    required this.senderId,
    this.receiverId,
    required this.amount,
    required this.currency,
    required this.title,
    required this.note,
    required this.status,
    required this.createdAt,
    this.relatedBusinessId,
    this.extra,
  });

  bool get isRedPacket => biz == 'redpacket';

  bool get isTransfer => biz == 'transfer';

  bool get isPending => status == statusPending;

  bool get isSendEvent => event == 'send';

  bool get isClaimEvent => event == 'claim';

  bool get isReceiveEvent => event == 'receive';

  bool get isRejectEvent => event == 'reject';

  bool get isTransferRejected {
    return transferState == transferStateRejected;
  }

  bool get isTransferRefunded {
    return transferState == transferStateRefunded;
  }

  bool get isTransferRejectedOrRefunded {
    return isTransferRejected || isTransferRefunded;
  }

  bool get isTransferReceived {
    if (!isTransfer) {
      return false;
    }
    if (isReceiveEvent) {
      return true;
    }
    if (transferState == transferStateReceived) {
      return true;
    }
    return !isPending &&
        !isTransferRejectedOrRefunded &&
        !isRejectEvent;
  }

  bool get isTransferExpired {
    if (!isTransfer) {
      return false;
    }
    if (isTransferRejected ||
        isRejectEvent ||
        isTransferReceived ||
        isReceiveEvent) {
      return false;
    }
    // 后端将转账置为退款/过期，或收款接口返回过期码后的本地标记
    final state = transferState;
    if (state == transferStateRefunded || state == transferStateExpired) {
      return true;
    }
    return MoneyActionExpiredStore.instance.isTransferExpired(tradeNo);
  }

  static const Duration redPacketClaimedExpireDuration = Duration(hours: 24);

  /// 红包是否已过期：后端 state=refunded，或抢包接口返回过期码后的本地标记。
  bool get isRedPacketExpired {
    if (!isRedPacket) {
      return false;
    }
    final state = effectiveRedPacketState;
    if (state?.isRefunded == true) {
      return true;
    }
    final key = tradeNo;
    if (key != null &&
        key.isNotEmpty &&
        MoneyActionExpiredStore.instance.isRedPacketExpired(key)) {
      return true;
    }
    return MoneyActionExpiredStore.instance.isRedPacketExpired(businessId);
  }

  bool hasUserClaimedRedPacketInline(String accountId) {
    final state = effectiveRedPacketState;
    if (state == null || accountId.isEmpty) {
      return false;
    }
    return state.hasClaimedUserInline(accountId);
  }

  /// 红包是否已被领取（内联数据：有领取记录、已抢完或专属对象已领）。
  bool get hasAnyRedPacketClaimInline {
    if (!isRedPacket) {
      return false;
    }
    if (isRedPacketFullyClaimed) {
      return true;
    }
    final state = effectiveRedPacketState;
    if (state == null) {
      return !isPending;
    }
    if (state.receivers.isNotEmpty) {
      return true;
    }
    if (state.isClaimed) {
      return true;
    }
    if (isExclusiveRedPacket) {
      final target = redPacketExclusiveReceiverId;
      if (target != null &&
          target.isNotEmpty &&
          state.hasClaimedUserInline(target)) {
        return true;
      }
    }
    return false;
  }

  /// 业务创建时间（红包/转账 `created_ts`），缺失时回退消息 `createdAt`。
  int get businessCreatedTs {
    final fromRedPacket = _readCreatedTsFromMap(extra?['red_packet']);
    if (fromRedPacket != null && fromRedPacket > 0) {
      return fromRedPacket;
    }
    final transferDoc = extra?['transfer_doc'];
    final fromTransfer = _readCreatedTsFromMap(transferDoc);
    if (fromTransfer != null && fromTransfer > 0) {
      return fromTransfer;
    }
    final fromExtra = normalizeEpochMsOrNull(_toInt(extra?['created_ts']));
    if (fromExtra != null && fromExtra > 0) {
      return fromExtra;
    }
    return createdAt > 0 ? createdAt : 0;
  }

  static int? _readCreatedTsFromMap(dynamic value) {
    if (value is! Map) {
      return null;
    }
    return normalizeEpochMsOrNull(_toInt(value['created_ts']));
  }

  /// 已领取红包：按创建时间 `created_ts` 超过 24 小时视为过期。
  bool isRedPacketExpiredAfterSendTime() {
    final ts = businessCreatedTs;
    if (ts <= 0) {
      return false;
    }
    final expireAt = normalizeEpochMs(ts) +
        redPacketClaimedExpireDuration.inMilliseconds;
    return DateTime.now().millisecondsSinceEpoch > expireAt;
  }

  /// 红包是否已过期：服务端/本地已标记过期则直接过期；已领取状态再按发送时间 +24h 判断（对所有人一致）。
  bool isRedPacketExpiredForDisplay(String accountId) {
    if (!isRedPacket) {
      return false;
    }
    if (isRedPacketExpired) {
      return true;
    }
    if (hasAnyRedPacketClaimInline) {
      if (businessCreatedTs > 0) {
        return isRedPacketExpiredAfterSendTime();
      }
    }
    return false;
  }

  /// 红包是否已抢完：后端 state=claimed，或剩余数量为 0。
  bool get isRedPacketFullyClaimed {
    if (!isRedPacket) {
      return false;
    }
    final state = effectiveRedPacketState;
    if (state == null) {
      return !isPending;
    }
    if (state.isClaimed) {
      return true;
    }
    if (state.isRefunded) {
      return false;
    }
    final remainCents = _amountToCents(state.remainAmount);
    return state.remainNum <= 0 || remainCents <= 0;
  }

  bool get isGroupMultiRedPacket {
    if (!isRedPacket || isSingleRecipientRedPacket) {
      return false;
    }
    final teamId = effectiveRedPacketState?.teamId;
    return teamId != null && teamId.isNotEmpty;
  }

  bool get hasRemainingRedPacketCount {
    if (!isRedPacket) {
      return false;
    }
    final state = effectiveRedPacketState;
    if (state == null) {
      return false;
    }
    if (state.remainNum <= 0) {
      return false;
    }
    return _amountToCents(state.remainAmount) > 0;
  }

  /// 群多人红包：已有人领取，但仍有未领份数。
  bool get isPartiallyClaimedWithRemainder {
    return isGroupMultiRedPacket &&
        hasAnyRedPacketClaimInline &&
        hasRemainingRedPacketCount;
  }

  void markExpiredByAction() {
    if (isRedPacket) {
      final key = tradeNo;
      if (key != null && key.isNotEmpty) {
        MoneyActionExpiredStore.instance.markRedPacket(key);
      }
      MoneyActionExpiredStore.instance.markRedPacket(businessId);
      final state = effectiveRedPacketState;
      if (state != null) {
        _RedPacketRuntimeStateCache.save(
          this,
          state.copyWith(state: redPacketStateRefunded),
        );
      }
      return;
    }
    if (isTransfer) {
      MoneyActionExpiredStore.instance.markTransfer(tradeNo);
    }
  }

  ChatTransferBubbleStatus resolveTransferBubbleStatus({
    required bool isTransferSender,
    required bool isObserver,
  }) {
    if (isObserver) {
      if (isRejectEvent) {
        return ChatTransferBubbleStatus.refundedNew;
      }
      if (isTransferRefunded || isTransferExpired) {
        return ChatTransferBubbleStatus.expired;
      }
      if (isTransferRejected) {
        return ChatTransferBubbleStatus.refundedOriginal;
      }
      if (isTransferReceived || isReceiveEvent) {
        return ChatTransferBubbleStatus.received;
      }
      return ChatTransferBubbleStatus.observerNoNeed;
    }

    if (isRejectEvent) {
      return ChatTransferBubbleStatus.refundedNew;
    }
    if (isTransferRefunded || isTransferExpired) {
      return ChatTransferBubbleStatus.expired;
    }
    if (isTransferRejected) {
      return ChatTransferBubbleStatus.refundedOriginal;
    }
    if (isTransferReceived || isReceiveEvent) {
      return ChatTransferBubbleStatus.received;
    }
    return isTransferSender
        ? ChatTransferBubbleStatus.pendingSender
        : ChatTransferBubbleStatus.pendingReceiver;
  }

  String? get transferState => extra?['transfer_state']?.toString();

  String? get transferSubType => extra?['transfer_sub_type']?.toString();

  String? get transferTeamId => extra?['transfer_team_id']?.toString();

  String? get tradeNo {
    final direct = extra?['trade_no']?.toString();
    if (direct != null && direct.isNotEmpty) {
      return direct;
    }
    final transferDoc = extra?['transfer_doc'];
    if (transferDoc is Map) {
      final fromDoc = transferDoc['trade_no']?.toString();
      if (fromDoc != null && fromDoc.isNotEmpty) {
        return fromDoc;
      }
    }
    final redPacket = extra?['red_packet'];
    if (redPacket is Map) {
      final fromPacket = redPacket['trade_no']?.toString();
      if (fromPacket != null && fromPacket.isNotEmpty) {
        return fromPacket;
      }
    }
    return effectiveRedPacketState?.tradeNo;
  }

  int? get transferExpiredTs => ChatMoneyMessage.normalizeEpochMsOrNull(
    _toInt(extra?['transfer_expired_ts']),
  );

  int? get transferFinishedAt {
    final fromExtra = ChatMoneyMessage.normalizeEpochMsOrNull(
      _toInt(extra?['transfer_finished_at']),
    );
    if (fromExtra != null && fromExtra > 0) {
      return fromExtra;
    }
    final transferDoc = extra?['transfer_doc'];
    if (transferDoc is Map) {
      final fromDoc = ChatMoneyMessage.normalizeEpochMsOrNull(
        _toInt(transferDoc['finished_ts']),
      );
      if (fromDoc != null && fromDoc > 0) {
        return fromDoc;
      }
    }
    if (isTransferRefunded || isTransferRejected || isRejectEvent) {
      return transferExpiredTs;
    }
    return null;
  }

  int? get transferReceivedAt {
    if (isReceiveEvent || transferState == transferStateReceived) {
      final finished = transferFinishedAt;
      if (finished != null && finished > 0) {
        return finished;
      }
    }
    final fromExtra = ChatMoneyMessage.normalizeEpochMsOrNull(
      _toInt(extra?['transfer_received_at']),
    );
    if (fromExtra != null && fromExtra > 0) {
      return fromExtra;
    }
    final transferDoc = extra?['transfer_doc'];
    if (transferDoc is Map) {
      final finished = ChatMoneyMessage.normalizeEpochMsOrNull(
        _toInt(transferDoc['finished_ts']),
      );
      if (finished != null &&
          finished > 0 &&
          transferDoc['state']?.toString() == transferStateReceived) {
        return finished;
      }
      return ChatMoneyMessage.normalizeEpochMsOrNull(
        _toInt(transferDoc['received_at'] ??
            transferDoc['received_ts'] ??
            transferDoc['receive_ts'] ??
            transferDoc['receive_time']),
      );
    }
    return null;
  }

  ChatRedPacketState? get redPacketState {
    if (!isRedPacket) {
      return null;
    }
    final stateFromExtra = ChatRedPacketState.fromMap(extra?['red_packet']);
    if (stateFromExtra != null) {
      return stateFromExtra;
    }
    return _buildFallbackRedPacketState();
  }

  ChatRedPacketState? get effectiveRedPacketState {
    final state = _RedPacketRuntimeStateCache.get(this);
    return state ?? redPacketState;
  }

  bool get isExclusiveRedPacket {
    return effectiveRedPacketState?.resolvedSubType ==
        MoneyApiService.redPacketTypeGroupExclusive;
  }

  /// 个人红包 / 群专属红包：仅单人可领，详情页不展示领取列表。
  bool get isSingleRecipientRedPacket {
    if (!isRedPacket) {
      return false;
    }
    final subType = effectiveRedPacketState?.resolvedSubType;
    return subType == MoneyApiService.redPacketTypePersonal ||
        subType == MoneyApiService.redPacketTypeGroupExclusive;
  }

  String get redPacketMode {
    return effectiveRedPacketState?.resolvedMode ?? 'normal';
  }

  String? get redPacketExclusiveReceiverId {
    return effectiveRedPacketState?.resolvedExclusiveReceiverId;
  }

  /// 从消息 attachment 的 receivers 读取当前用户领取金额（仅内联数据）。
  String? claimedBonusForUser(String accountId) {
    return effectiveRedPacketState?.claimedBonusForUserInline(accountId);
  }

  Future<bool> hasUserClaimedRedPacket(String accountId) async {
    final state = effectiveRedPacketState;
    if (state == null) {
      return false;
    }
    return state.hasClaimedUser(accountId);
  }

  Future<String?> resolveClaimedBonusForUser(String accountId) async {
    final state = effectiveRedPacketState;
    if (state == null) {
      return null;
    }
    return state.resolveClaimedBonusForUser(accountId);
  }

  bool canTakeAction(String accountId) {
    if (isRedPacket) {
      return _canGrabRedPacket(accountId);
    }
    if (isTransfer) {
      if (senderId == accountId) {
        return false;
      }
      return _canReceiveTransfer(accountId);
    }
    return false;
  }

  Future<bool> canTakeActionAsync(String accountId) async {
    if (isRedPacket) {
      return _canGrabRedPacketAsync(accountId);
    }
    if (isTransfer) {
      if (senderId == accountId) {
        return false;
      }
      return _canReceiveTransfer(accountId);
    }
    return false;
  }

  bool canRejectTransfer(String accountId) {
    if (!isTransfer || !isPending || senderId == accountId) {
      return false;
    }
    final target = receiverId;
    return target != null && target.isNotEmpty && target == accountId;
  }

  bool _canGrabRedPacket(String accountId) {
    if (!isPending) {
      return false;
    }
    final state = effectiveRedPacketState;
    if (state == null) {
      return false;
    }
    if (!state.isCreated ||
        isRedPacketExpiredForDisplay(accountId) ||
        isRedPacketFullyClaimed) {
      return false;
    }
    if (state.receivers.any((e) => e.username == accountId)) {
      return false;
    }
    final subType = state.resolvedSubType;
    if (senderId == accountId) {
      if (subType == MoneyApiService.redPacketTypePersonal ||
          subType == MoneyApiService.redPacketTypeGroupExclusive) {
        return false;
      }
    }
    if (subType == MoneyApiService.redPacketTypePersonal ||
        subType == MoneyApiService.redPacketTypeGroupExclusive) {
      final target = state.resolvedExclusiveReceiverId;
      return target != null && target.isNotEmpty && target == accountId;
    }
    return true;
  }

  Future<bool> _canGrabRedPacketAsync(String accountId) async {
    if (!isPending) {
      return false;
    }
    final state = effectiveRedPacketState;
    if (state == null) {
      return false;
    }
    if (!state.isCreated ||
        isRedPacketExpiredForDisplay(accountId) ||
        isRedPacketFullyClaimed) {
      return false;
    }
    if (await state.hasClaimedUser(accountId)) {
      return false;
    }
    final subType = state.resolvedSubType;
    if (senderId == accountId) {
      if (subType == MoneyApiService.redPacketTypePersonal ||
          subType == MoneyApiService.redPacketTypeGroupExclusive) {
        return false;
      }
    }
    if (subType == MoneyApiService.redPacketTypePersonal ||
        subType == MoneyApiService.redPacketTypeGroupExclusive) {
      final target = state.resolvedExclusiveReceiverId;
      return target != null && target.isNotEmpty && target == accountId;
    }
    return true;
  }

  bool _canReceiveTransfer(String accountId) {
    if (!isPending) {
      return false;
    }
    final state = transferState;
    if (state != null && state != transferStateCreated && state.isNotEmpty) {
      return false;
    }
    if (isTransferExpired) {
      return false;
    }
    final target = receiverId;
    if (target != null && target.isNotEmpty) {
      return target == accountId;
    }
    return false;
  }

  String get customMessageKey {
    return isTransfer ? kCustomMessageTransferKey : kCustomMessageRedPacketKey;
  }

  String get brief {
    if (isRedPacket) {
      final greeting = title.isNotEmpty ? title : '恭喜发财，大吉大利';
      return '[红包] $greeting';
    }
    if (isTransfer) {
      if (isReceiveEvent || transferState == transferStateReceived) {
        return '[转账] 已收款';
      }
      if (isRejectEvent || isTransferRejected) {
        return '[转账] 已退还';
      }
      if (isTransferRefunded || isTransferExpired) {
        return '[转账] 已过期';
      }
      if (!isPending) {
        return '[转账] 已处理';
      }
      return '[转账] ${title.isNotEmpty ? title : '转账消息'}';
    }
    return '[红包]';
  }

  String get footerLabel {
    if (isRedPacket) {
      return '红包';
    }
    if (!isPending) {
      return '已处理';
    }
    return '转账';
  }

  String get pendingActionLabel {
    return isRedPacket ? '抢红包' : '接收转账';
  }

  ChatMoneyMessage buildFollowup({required String operatorId}) {
    if (isRedPacket) {
      return _buildRedPacketFollowup(operatorId: operatorId);
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    return ChatMoneyMessage(
      version: version,
      biz: biz,
      event: 'receive',
      businessId: '${businessId}_$now',
      senderId: operatorId,
      receiverId: senderId,
      amount: amount,
      currency: currency,
      title: title,
      note: note,
      status: statusDone,
      createdAt: now,
      relatedBusinessId: businessId,
      extra: extra,
    );
  }

  ChatMoneyMessage _buildRedPacketFollowup({required String operatorId}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final state = effectiveRedPacketState;
    if (state == null) {
      throw StateError('invalid red packet state');
    }
    if (isRedPacketExpiredForDisplay(operatorId)) {
      throw StateError('red packet expired');
    }
    if (state.isClaimed) {
      throw StateError('red packet empty');
    }
    if (state.receivers.any((e) => e.username == operatorId)) {
      throw StateError('already claimed');
    }

    final remainCents = _amountToCents(state.remainAmount);
    if (state.remainNum <= 0 || remainCents <= 0) {
      throw StateError('red packet empty');
    }

    final claimCents = _computeClaimCents(state, remainCents);
    if (claimCents <= 0) {
      throw StateError('invalid claim amount');
    }
    final nextRemainCents = math.max(0, remainCents - claimCents);
    final nextRemainNum = math.max(0, state.remainNum - 1);

    final updatedReceivers = <ChatRedPacketReceiver>[
      ...state.receivers,
      ChatRedPacketReceiver(
        username: operatorId,
        bonus: _centsToAmount(claimCents),
        ts: now,
      ),
    ];

    final updatedState = state.copyWith(
      remainAmount: _centsToAmount(nextRemainCents),
      remainNum: nextRemainNum,
      receivers: updatedReceivers,
      state: nextRemainNum <= 0
          ? redPacketStateClaimed
          : redPacketStateCreated,
    );

    _RedPacketRuntimeStateCache.save(this, updatedState);

    final previousPacket = extra?['red_packet'];
    final packetPayload = <String, dynamic>{
      if (previousPacket is Map) ...Map<String, dynamic>.from(previousPacket),
      ...updatedState.toMap(),
    };
    final extraMap = <String, dynamic>{
      ...?extra,
      'red_packet': packetPayload,
    };

    return ChatMoneyMessage(
      version: version,
      biz: biz,
      event: 'claim',
      businessId: '${businessId}_$now',
      senderId: operatorId,
      receiverId: senderId,
      amount: _centsToAmount(claimCents),
      currency: currency,
      title: title,
      note: note,
      status: nextRemainNum <= 0 ? statusDone : statusPending,
      createdAt: now,
      relatedBusinessId: businessId,
      extra: extraMap,
    );
  }

  int _computeClaimCents(ChatRedPacketState state, int remainCents) {
    if (state.remainNum <= 1) {
      return remainCents;
    }

    final minLeftForOthers = state.remainNum - 1;
    final maxAllowed = remainCents - minLeftForOthers;
    if (maxAllowed <= 1) {
      return 1;
    }

    if (state.resolvedMode == 'normal') {
      final totalCents = _amountToCents(state.amount);
      final base = totalCents ~/ state.num;
      final remainder = totalCents % state.num;
      final claimedCount = state.receivers.length;
      final candidate = base + (claimedCount < remainder ? 1 : 0);
      return math.max(1, math.min(candidate, maxAllowed));
    }

    if (state.resolvedMode == 'exclusive') {
      return remainCents;
    }

    final avg = remainCents ~/ state.remainNum;
    final randomMax = math.min(maxAllowed, math.max(1, avg * 2));
    final random = math.Random();
    return 1 + random.nextInt(randomMax);
  }

  Map<String, dynamic> toAttachmentMap() {
    if (isRedPacket) {
      final state = effectiveRedPacketState ?? _buildFallbackRedPacketState();
      if (state != null) {
        _RedPacketRuntimeStateCache.save(this, state);
        return state.toMap();
      }
    }

    if (isTransfer && extra?['transfer_doc'] is Map) {
      return Map<String, dynamic>.from(extra!['transfer_doc'] as Map);
    }

    return {
      _keyType: transferType,
      _keyData: {
        _keyVersion: version,
        _keyBiz: biz,
        _keyEvent: event,
        _keyBusinessId: businessId,
        _keySenderId: senderId,
        _keyReceiverId: receiverId,
        _keyAmount: amount,
        _keyCurrency: currency,
        _keyTitle: title,
        _keyNote: note,
        _keyStatus: status,
        _keyCreatedAt: createdAt,
        _keyRelatedBusinessId: relatedBusinessId,
        _keyExtra: extra,
      },
    };
  }

  String toAttachmentJson() {
    return jsonEncode(toAttachmentMap());
  }

  static ChatMoneyMessage? fromAttachment({
    required String? customMessageKey,
    required String? raw,
    String? fallbackSenderId,
    int? fallbackCreateTime,
  }) {
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return null;
      }
      final json = Map<String, dynamic>.from(decoded);

      final type = json[_keyType]?.toString();
      if (type == 'transfer' ||
          type == 'transfer_received' ||
          type == 'transfer_rejected') {
        return _fromTransferDoc(
          json,
          fallbackCreateTime: fallbackCreateTime,
          messageType: type,
        );
      }

      if (json['type']?.toString() == 'red_packet') {
        return _fromRedPacketDoc(json, fallbackCreateTime: fallbackCreateTime);
      }

      // 9001 撤回 tips / 9002 红包领取 tips 等自定义消息，不能当红包/转账解析
      final typeValue = json[_keyType];
      final typeInt = typeValue is int
          ? typeValue
          : (typeValue is num
              ? typeValue.toInt()
              : int.tryParse(typeValue?.toString() ?? ''));
      if (typeInt != null && typeInt != transferType) {
        return null;
      }

      return _fromLegacyTransfer(
        json,
        fallbackSenderId: fallbackSenderId,
        fallbackCreateTime: fallbackCreateTime,
      );
    } catch (_) {
      return null;
    }
  }

  static ChatMoneyMessage? _fromRedPacketDoc(
    Map<String, dynamic> json, {
    int? fallbackCreateTime,
  }) {
    final state = ChatRedPacketState.fromMap(json);
    if (state == null) {
      return null;
    }
    final int createdAt = normalizeEpochMsOrNull(_toInt(json['created_ts'])) ??
        fallbackCreateTime ??
        DateTime.now().millisecondsSinceEpoch;
    final senderId = state.username;
    if (senderId.isEmpty) {
      return null;
    }
    final tradeNo = json['trade_no']?.toString();
    final message = ChatMoneyMessage(
      version: 1,
      biz: 'redpacket',
      event: 'send',
      businessId: 'rp_${senderId}_$createdAt',
      senderId: senderId,
      receiverId: state.toUsername,
      amount: state.amount,
      currency: 'CNY',
      title: state.remark.isNotEmpty ? state.remark : '恭喜发财，大吉大利',
      note: state.remark,
      status: state.isFinished ? statusDone : statusPending,
      createdAt: createdAt,
      relatedBusinessId: null,
      extra: {
        'red_packet': <String, dynamic>{
          ...json,
          ...state.toMap(),
        },
        if (tradeNo != null && tradeNo.isNotEmpty) 'trade_no': tradeNo,
      },
    );
    _RedPacketRuntimeStateCache.save(message, state);
    return message;
  }

  static ChatMoneyMessage? _fromTransferDoc(
    Map<String, dynamic> json, {
    int? fallbackCreateTime,
    String? messageType,
  }) {
    final senderId = json['username']?.toString() ?? '';
    if (senderId.isEmpty) {
      return null;
    }
    final receiverId = json['to_username']?.toString();
    final amount = json['amount']?.toString() ?? '0.00';
    final remark = json['remark']?.toString() ?? '';
    var state = json['state']?.toString() ?? transferStateCreated;
    final docType = messageType ?? json['type']?.toString() ?? 'transfer';
    final isRejectedDoc = docType == 'transfer_rejected';
    final isReceivedDoc = docType == 'transfer_received';
    if (isReceivedDoc &&
        (state.isEmpty || state == transferStateCreated)) {
      state = transferStateReceived;
    }
    if (isRejectedDoc &&
        (state.isEmpty || state == transferStateCreated)) {
      state = transferStateRejected;
    }
    final createdAt = normalizeEpochMsOrNull(_toInt(json['created_ts'])) ??
        fallbackCreateTime ??
        DateTime.now().millisecondsSinceEpoch;
    final expiredTs = ChatMoneyMessage.normalizeEpochMsOrNull(
      _toInt(json['expired_ts']),
    );
    final finishedTs = ChatMoneyMessage.normalizeEpochMsOrNull(
      _toInt(json['finished_ts']),
    );
    final legacyReceivedAt = ChatMoneyMessage.normalizeEpochMsOrNull(
      _toInt(json['received_at']),
    );
    final resolvedFinishedTs = finishedTs ??
        (state == transferStateReceived ? legacyReceivedAt : null) ??
        ((state == transferStateRefunded || state == transferStateRejected)
            ? expiredTs
            : null);
    final tradeNo = json['trade_no']?.toString();

    final extra = <String, dynamic>{
      'transfer_doc': json,
      'transfer_state': state,
      'transfer_sub_type': json['sub_type']?.toString(),
      'transfer_team_id': json['team_id']?.toString(),
      if (expiredTs != null) 'transfer_expired_ts': expiredTs,
      if (resolvedFinishedTs != null)
        'transfer_finished_at': resolvedFinishedTs,
      if (state == transferStateReceived &&
          (resolvedFinishedTs ?? legacyReceivedAt) != null)
        'transfer_received_at': resolvedFinishedTs ?? legacyReceivedAt,
      if (tradeNo != null && tradeNo.isNotEmpty) 'trade_no': tradeNo,
    };

    final String event;
    if (isRejectedDoc) {
      event = 'reject';
    } else if (isReceivedDoc) {
      event = 'receive';
    } else {
      event = 'send';
    }

    return ChatMoneyMessage(
      version: 1,
      biz: 'transfer',
      event: event,
      businessId: 'tf_${senderId}_$createdAt',
      senderId: senderId,
      receiverId: receiverId,
      amount: amount,
      currency: 'CNY',
      title: remark.isNotEmpty ? remark : '转账',
      note: remark,
      status: state == transferStateCreated ? statusPending : statusDone,
      createdAt: createdAt,
      extra: extra,
    );
  }

  static ChatMoneyMessage? _fromLegacyTransfer(
    Map<String, dynamic> json, {
    String? fallbackSenderId,
    int? fallbackCreateTime,
  }) {
    final dataDynamic = json[_keyData];
    if (dataDynamic is! Map) {
      return null;
    }
    final data = <String, dynamic>{};
    dataDynamic.forEach((key, value) {
      data[key.toString()] = value;
    });

    const String fallbackBiz = 'transfer';
    final String biz = (data[_keyBiz] ?? fallbackBiz).toString();
    final String event = (data[_keyEvent] ?? 'send').toString();
    final String status = (data[_keyStatus] ?? statusPending).toString();
    final String senderId = (data[_keySenderId] ?? fallbackSenderId ?? '')
        .toString();
    if (senderId.isEmpty) {
      return null;
    }

    final businessIdRaw = data[_keyBusinessId]?.toString();
    final int now = DateTime.now().millisecondsSinceEpoch;
    final String businessId = (businessIdRaw == null || businessIdRaw.isEmpty)
        ? '${senderId}_$now'
        : businessIdRaw;

    final int createdAt = normalizeEpochMsOrNull(_toInt(data['created_ts'])) ??
        normalizeEpochMsOrNull(_toInt(data[_keyCreatedAt])) ??
        fallbackCreateTime ??
        DateTime.now().millisecondsSinceEpoch;

    Map<String, dynamic>? extra;
    final extraValue = data[_keyExtra];
    if (extraValue is Map) {
      extra = Map<String, dynamic>.from(extraValue);
    }

    final message = ChatMoneyMessage(
      version: _toInt(data[_keyVersion]) ?? 1,
      biz: biz,
      event: event,
      businessId: businessId,
      senderId: senderId,
      receiverId: data[_keyReceiverId]?.toString(),
      amount: (data[_keyAmount] ?? '').toString(),
      currency: (data[_keyCurrency] ?? 'CNY').toString(),
      title: (data[_keyTitle] ?? '').toString(),
      note: (data[_keyNote] ?? '').toString(),
      status: status,
      createdAt: createdAt,
      relatedBusinessId: data[_keyRelatedBusinessId]?.toString(),
      extra: extra,
    );

    final state = message.redPacketState;
    if (state != null) {
      _RedPacketRuntimeStateCache.save(message, state);
    }

    return message;
  }

  ChatRedPacketState? _buildFallbackRedPacketState() {
    final params = _parseNoteParams(note);
    final mode =
        params['mode'] ??
        (receiverId?.isNotEmpty == true ? 'exclusive' : 'normal');
    final count = _toInt(params['count']) ?? 1;
    final exclusiveReceiver = params['exclusive'] ?? receiverId;
    return ChatRedPacketState(
      username: senderId,
      amount: amount,
      remainAmount: amount,
      num: math.max(1, count),
      remainNum: math.max(1, count),
      state: redPacketStateCreated,
      mode: mode,
      exclusiveReceiverId: exclusiveReceiver,
      receivers: const <ChatRedPacketReceiver>[],
      remark: note,
    );
  }

  static Map<String, String> _parseNoteParams(String note) {
    final result = <String, String>{};
    final parts = note.split(';');
    for (final part in parts) {
      final idx = part.indexOf('=');
      if (idx <= 0 || idx >= part.length - 1) {
        continue;
      }
      final key = part.substring(0, idx).trim();
      final value = part.substring(idx + 1).trim();
      if (key.isNotEmpty && value.isNotEmpty) {
        result[key] = value;
      }
    }
    return result;
  }

  static int _amountToCents(String amount) {
    final value = double.tryParse(amount.trim()) ?? 0;
    return (value * 100).round();
  }

  static String _centsToAmount(int cents) {
    return (cents / 100).toStringAsFixed(2);
  }

  static int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  /// Server timestamps are unix seconds; local/debug code may use milliseconds.
  static int normalizeEpochMs(int value) {
    if (value <= 0) {
      return 0;
    }
    if (value < 1000000000000) {
      return value * 1000;
    }
    return value;
  }

  static int? normalizeEpochMsOrNull(int? value) {
    if (value == null || value <= 0) {
      return null;
    }
    return normalizeEpochMs(value);
  }

  static bool isEpochExpired(int expiredTs) {
    if (expiredTs <= 0) {
      return false;
    }
    return DateTime.now().millisecondsSinceEpoch > normalizeEpochMs(expiredTs);
  }
}
