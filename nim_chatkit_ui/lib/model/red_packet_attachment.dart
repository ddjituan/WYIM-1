import 'dart:convert';

import 'package:common/chat_money_message.dart';
import 'package:nim_core_v2/nim_core.dart';

class RedPacketReceiver {
  static const String _keyUsername = 'username';
  static const String _keyBonus = 'bonus';
  static const String _keyTs = 'ts';

  final String username;
  final String bonus;
  final int ts;

  const RedPacketReceiver({
    required this.username,
    required this.bonus,
    required this.ts,
  });

  Map<String, dynamic> toMap() {
    return {
      _keyUsername: username,
      _keyBonus: bonus,
      _keyTs: ts,
    };
  }

  static RedPacketReceiver? fromMap(dynamic map) {
    if (map is! Map) {
      return null;
    }
    final username =
        (map[_keyUsername] ?? map['u'])?.toString().trim() ?? '';
    if (username.isEmpty) {
      return null;
    }
    return RedPacketReceiver(
      username: username,
      bonus: (map[_keyBonus] ?? map['b'])?.toString() ?? '0',
      ts: _toInt(map[_keyTs] ?? map['t']) ?? 0,
    );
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
}

class RedPacketAttachment {
  static const String type = 'red_packet';

  static const String _keyType = 'type';
  static const String _keyUsername = 'username';
  static const String _keyAmount = 'amount';
  static const String _keyRemainAmount = 'remain_amount';
  static const String _keyNum = 'num';
  static const String _keyRemainNum = 'remain_num';
  static const String _keyState = 'state';
  static const String _keyReceivers = 'receivers';

  final String username;
  final String amount;
  final String remainAmount;
  final int totalNum;
  final int remainNum;
  final String state;
  final List<RedPacketReceiver> receivers;

  const RedPacketAttachment({
    required this.username,
    required this.amount,
    required this.remainAmount,
    required this.totalNum,
    required this.remainNum,
    required this.state,
    this.receivers = const <RedPacketReceiver>[],
  });

  Map<String, dynamic> toMap() {
    return {
      _keyType: type,
      _keyUsername: username,
      _keyAmount: amount,
      _keyRemainAmount: remainAmount,
      _keyNum: totalNum,
      _keyRemainNum: remainNum,
      _keyState: state,
      _keyReceivers: receivers.map((e) => e.toMap()).toList(),
    };
  }

  String toRaw() {
    return jsonEncode(toMap());
  }

  static Map<String, dynamic> buildAttachment({
    required String username,
    required String amount,
    required String remainAmount,
    required int totalNum,
    required int remainNum,
    String state = ChatRedPacketState.stateCreated,
    List<RedPacketReceiver> receivers = const <RedPacketReceiver>[],
  }) {
    return RedPacketAttachment(
      username: username,
      amount: amount,
      remainAmount: remainAmount,
      totalNum: totalNum,
      remainNum: remainNum,
      state: state,
      receivers: receivers,
    ).toMap();
  }

  static RedPacketAttachment? fromMessage(NIMMessage message) {
    if (message.messageType != NIMMessageType.custom) {
      return null;
    }
    final raw = message.attachment?.raw;
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return fromRaw(raw);
  }

  static RedPacketAttachment? fromRaw(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return null;
      }
      return fromMap(decoded.cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }

  static RedPacketAttachment? fromMap(Map<String, dynamic> map) {
    final data = map;
    if (data[_keyType]?.toString() != type) {
      return null;
    }

    final username = data[_keyUsername]?.toString() ?? '';
    if (username.isEmpty) {
      return null;
    }

    final receivers = <RedPacketReceiver>[];
    final receiversDynamic = data[_keyReceivers];
    if (receiversDynamic is List) {
      for (final item in receiversDynamic) {
        final receiver = RedPacketReceiver.fromMap(item);
        if (receiver != null) {
          receivers.add(receiver);
        }
      }
    }

    final remainNum = _toInt(data[_keyRemainNum]) ?? 0;
    final stateRaw = data[_keyState]?.toString().trim().toLowerCase();
    final state = stateRaw == ChatRedPacketState.stateClaimed ||
            stateRaw == ChatRedPacketState.stateRefunded
        ? stateRaw!
        : (remainNum <= 0
            ? ChatRedPacketState.stateClaimed
            : ChatRedPacketState.stateCreated);

    return RedPacketAttachment(
      username: username,
      amount: data[_keyAmount]?.toString() ?? '0',
      remainAmount: data[_keyRemainAmount]?.toString() ?? '0',
      totalNum: _toInt(data[_keyNum]) ?? 0,
      remainNum: remainNum,
      state: state,
      receivers: receivers,
    );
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
}
