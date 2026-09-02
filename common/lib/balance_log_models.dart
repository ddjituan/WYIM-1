import 'dart:convert';

import 'package:nim_core_v2/nim_core.dart';

class BalanceLogItem {
  const BalanceLogItem({
    required this.id,
    required this.type,
    required this.changeMoney,
    required this.createdTs,
  });

  final String id;
  final String type;
  final double changeMoney;
  final int createdTs;

  bool get isIncome => changeMoney > 0;

  int get createdTsMs {
    if (createdTs <= 0) {
      return 0;
    }
    if (createdTs < 100000000000) {
      return createdTs * 1000;
    }
    return createdTs;
  }

  static BalanceLogItem? fromMap(dynamic value) {
    if (value is! Map) {
      return null;
    }
    final id = value['id']?.toString() ?? '';
    if (id.isEmpty) {
      return null;
    }
    final type = value['type']?.toString() ?? '';
    final changeMoney = _toDouble(value['change_money']);
    final createdTs = _toInt(value['created_ts']) ?? 0;
    return BalanceLogItem(
      id: id,
      type: type,
      changeMoney: changeMoney,
      createdTs: createdTs,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value.trim()) ?? 0;
    }
    return 0;
  }

  static int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim());
    }
    return null;
  }
}

class BalanceLogResponse {
  const BalanceLogResponse({
    required this.requestId,
    required this.items,
    this.responseCode,
  });

  final String requestId;
  final List<BalanceLogItem> items;
  final int? responseCode;

  bool get isSuccess => responseCode == null || responseCode == 20000;

  static BalanceLogResponse? fromMessage(NIMMessage message) {
    final payload = _readPayload(message);
    if (payload == null) {
      return null;
    }
    final action = payload['action']?.toString() ??
        payload['type']?.toString();
    if (action != 'get_balance_logs') {
      return null;
    }
    final requestId = payload['request_id']?.toString() ?? '';
    if (requestId.isEmpty) {
      return null;
    }
    final items = <BalanceLogItem>[];
    final rawItems = payload['items'];
    if (rawItems is List) {
      for (final item in rawItems) {
        final parsed = BalanceLogItem.fromMap(item);
        if (parsed != null) {
          items.add(parsed);
        }
      }
    }
    final responseCode = BalanceLogItem._toInt(payload['responseCode']) ??
        BalanceLogItem._toInt(payload['response_code']);
    return BalanceLogResponse(
      requestId: requestId,
      items: items,
      responseCode: responseCode,
    );
  }

  static Map<String, dynamic>? _readPayload(NIMMessage message) {
    String? raw;
    if (message.messageType == NIMMessageType.text) {
      raw = message.text;
    } else {
      try {
        raw = message.attachment?.raw;
      } catch (_) {
        raw = null;
      }
    }
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }
}
