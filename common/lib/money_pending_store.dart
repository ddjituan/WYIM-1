import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:common/chat_money_message.dart';

enum MoneyPendingType {
  redPacket,
  transfer,
}

class MoneyPendingItem {
  const MoneyPendingItem({
    required this.type,
    required this.tradeNo,
    required this.targetId,
    required this.conversationId,
    required this.updatedAt,
  });

  final MoneyPendingType type;
  final String tradeNo;
  final String targetId;
  final String conversationId;
  final int updatedAt;

  Map<String, dynamic> toJson() {
    return {
      'type': type == MoneyPendingType.redPacket ? 'redpacket' : 'transfer',
      'trade_no': tradeNo,
      'target_id': targetId,
      'conversation_id': conversationId,
      'updated_at': updatedAt,
    };
  }

  static MoneyPendingItem? fromJson(dynamic value) {
    if (value is! Map) {
      return null;
    }
    final tradeNo = value['trade_no']?.toString() ?? '';
    final targetId = value['target_id']?.toString() ?? '';
    final conversationId = value['conversation_id']?.toString() ?? '';
    if (tradeNo.isEmpty || targetId.isEmpty) {
      return null;
    }
    final typeRaw = value['type']?.toString() ?? '';
    final type = typeRaw == 'transfer'
        ? MoneyPendingType.transfer
        : MoneyPendingType.redPacket;
    final updatedAt = value['updated_at'] is int
        ? value['updated_at'] as int
        : int.tryParse(value['updated_at']?.toString() ?? '') ?? 0;
    return MoneyPendingItem(
      type: type,
      tradeNo: tradeNo,
      targetId: targetId,
      conversationId: conversationId,
      updatedAt: updatedAt,
    );
  }
}

/// 未领取红包 / 未接收转账的本地缓存（SharedPreferences）
class MoneyPendingStore {
  MoneyPendingStore._();

  static final MoneyPendingStore instance = MoneyPendingStore._();

  static const String _prefsKeyPrefix = 'money_pending_v1';

  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  SharedPreferences? _prefs;
  String? _accountId;
  final Map<String, MoneyPendingItem> _byTradeNo = <String, MoneyPendingItem>{};
  bool _loaded = false;
  StreamSubscription<List<NIMMessage>>? _subscription;

  Future<SharedPreferences> _ensurePrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  String _storageKey(String accountId) => '$_prefsKeyPrefix:$accountId';

  void _notify() {
    revision.value = revision.value + 1;
  }

  /// 在登录后调用，开始监听收消息并加载缓存
  Future<void> start({required String accountId}) async {
    if (accountId.isEmpty) {
      return;
    }
    if (_accountId != accountId) {
      _accountId = accountId;
      _byTradeNo.clear();
      _loaded = false;
    }
    await _ensureLoaded();
    _subscription ??=
        NimCore.instance.messageService.onReceiveMessages.listen((messages) {
      unawaited(handleIncomingMessages(messages));
    });
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) {
      return;
    }
    final accountId = _accountId;
    if (accountId == null || accountId.isEmpty) {
      return;
    }
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_storageKey(accountId));
    _byTradeNo.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            final parsed = MoneyPendingItem.fromJson(item);
            if (parsed != null) {
              _byTradeNo[parsed.tradeNo] = parsed;
            }
          }
        }
      } catch (_) {
        // ignore corrupt cache
      }
    }
    _loaded = true;
  }

  Future<void> _persist() async {
    final accountId = _accountId;
    if (accountId == null || accountId.isEmpty) {
      return;
    }
    final prefs = await _ensurePrefs();
    final list = _byTradeNo.values.map((e) => e.toJson()).toList();
    await prefs.setString(_storageKey(accountId), jsonEncode(list));
    _notify();
  }

  Future<void> handleIncomingMessages(List<NIMMessage> messages) async {
    if (messages.isEmpty) {
      return;
    }
    final accountId = _accountId;
    if (accountId == null || accountId.isEmpty) {
      return;
    }
    await _ensureLoaded();
    var changed = false;
    for (final message in messages) {
      if (await _ingestMessage(message, accountId)) {
        changed = true;
      }
    }
    if (changed) {
      await _persist();
    }
  }

  Future<bool> _ingestMessage(NIMMessage message, String accountId) async {
    if (message.messageType != NIMMessageType.custom) {
      return false;
    }
    if (message.isSelf == true) {
      return false;
    }
    String? raw;
    try {
      raw = message.attachment?.raw;
    } catch (_) {
      raw = null;
    }
    final money = ChatMoneyMessage.fromAttachment(
      customMessageKey: message.text,
      raw: raw,
      fallbackSenderId: message.senderId,
      fallbackCreateTime: message.createTime,
    );
    if (money == null) {
      return false;
    }

    // 群红包 / 专属红包 / 个人红包 / 转账：统一用 canTakeAction 判断自己是否需要领取
    if (!money.canTakeAction(accountId)) {
      // 若消息表示已不可领取，顺带清掉同 trade_no 的本地标记
      final tradeNo = money.tradeNo;
      if (tradeNo != null &&
          tradeNo.isNotEmpty &&
          _byTradeNo.containsKey(tradeNo)) {
        _byTradeNo.remove(tradeNo);
        return true;
      }
      return false;
    }

    final tradeNo = money.tradeNo;
    if (tradeNo == null || tradeNo.isEmpty) {
      return false;
    }
    final targetId = _resolveTargetId(message, money);
    if (targetId == null || targetId.isEmpty) {
      return false;
    }

    _byTradeNo[tradeNo] = MoneyPendingItem(
      type: money.isTransfer
          ? MoneyPendingType.transfer
          : MoneyPendingType.redPacket,
      tradeNo: tradeNo,
      targetId: targetId,
      conversationId: message.conversationId ?? '',
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    return true;
  }

  String? _resolveTargetId(NIMMessage message, ChatMoneyMessage money) {
    final type = message.conversationType;
    final isTeam = type == NIMConversationType.team ||
        type == NIMConversationType.superTeam;
    if (isTeam) {
      final teamId = money.effectiveRedPacketState?.teamId ??
          money.transferTeamId ??
          '';
      if (teamId.isNotEmpty) {
        return teamId;
      }
    }
    // 单聊：标记到发送方好友
    if (money.senderId.isNotEmpty && money.senderId != _accountId) {
      return money.senderId;
    }
    return null;
  }

  Future<void> clearByTradeNo(String? tradeNo) async {
    if (tradeNo == null || tradeNo.isEmpty) {
      return;
    }
    await _ensureLoaded();
    if (_byTradeNo.remove(tradeNo) != null) {
      await _persist();
    }
  }

  Future<void> clearByTargetId(String targetId) async {
    if (targetId.isEmpty) {
      return;
    }
    await _ensureLoaded();
    final before = _byTradeNo.length;
    _byTradeNo.removeWhere((_, item) => item.targetId == targetId);
    if (_byTradeNo.length != before) {
      await _persist();
    }
  }

  bool hasPending(String targetId) {
    if (targetId.isEmpty || !_loaded) {
      return false;
    }
    return _byTradeNo.values.any((item) => item.targetId == targetId);
  }

  /// 同一目标同时有红包和转账时，优先返回红包
  MoneyPendingType? primaryTypeFor(String targetId) {
    if (targetId.isEmpty || !_loaded) {
      return null;
    }
    MoneyPendingType? found;
    for (final item in _byTradeNo.values) {
      if (item.targetId != targetId) {
        continue;
      }
      if (item.type == MoneyPendingType.redPacket) {
        return MoneyPendingType.redPacket;
      }
      found ??= item.type;
    }
    return found;
  }

  List<MoneyPendingItem> itemsFor(String targetId) {
    if (targetId.isEmpty || !_loaded) {
      return const <MoneyPendingItem>[];
    }
    return _byTradeNo.values
        .where((item) => item.targetId == targetId)
        .toList(growable: false);
  }

  /// 同步读取前确保已加载（UI 可用）
  Future<void> ensureReady({String? accountId}) async {
    if (accountId != null &&
        accountId.isNotEmpty &&
        accountId != _accountId) {
      _accountId = accountId;
      _loaded = false;
      _byTradeNo.clear();
    }
    await _ensureLoaded();
  }
}
