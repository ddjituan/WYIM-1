import 'dart:convert';

String _readMapString(Map value, List<String> keys) {
  for (final key in keys) {
    final raw = value[key];
    if (raw == null) {
      continue;
    }
    final text = raw.toString().trim();
    if (text.isNotEmpty) {
      return text;
    }
  }
  return '';
}

/// 群 customerExtension 中的进行中福袋信息。
class LuckyBagInfo {
  const LuckyBagInfo({
    required this.id,
    required this.prizeName,
    required this.winnerCount,
    required this.joinNum,
    required this.drawTs,
    this.joinCode = '',
    this.limitLevels = const <int>[],
  });

  final String id;
  final String prizeName;
  final int winnerCount;
  final int joinNum;
  /// 开奖时间戳（秒或毫秒，客户端归一化为毫秒）
  final int drawTs;
  /// 参与口令，发送该文本即参与
  final String joinCode;
  /// 参与等级门槛，空表示无门槛
  final List<int> limitLevels;

  bool get isOpen {
    if (id.isEmpty) {
      return false;
    }
    if (drawTs <= 0) {
      return true;
    }
    return DateTime.now().millisecondsSinceEpoch < normalizeEpochMs(drawTs);
  }

  static int normalizeEpochMs(int epoch) {
    if (epoch <= 0) {
      return 0;
    }
    // 秒级时间戳
    if (epoch < 100000000000) {
      return epoch * 1000;
    }
    return epoch;
  }

  static LuckyBagInfo? fromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return fromMap(decoded);
      }
    } catch (_) {}
    return null;
  }

  static LuckyBagInfo? fromMap(Map value) {
    final id = value['id']?.toString() ?? '';
    if (id.isEmpty) {
      return null;
    }
    final prizeName = value['prize_name']?.toString() ?? '';
    final winnerCount = _toInt(value['num']) ?? 0;
    final joinNum = _toInt(value['join_num']) ?? 0;
    final drawTs = _toInt(value['draw_ts']) ?? 0;
    final joinCode = _readMapString(value, const [
      'join_code',
      'joinCode',
      'code',
      'keyword',
      'join_keyword',
    ]);
    return LuckyBagInfo(
      id: id,
      prizeName: prizeName,
      winnerCount: winnerCount,
      joinNum: joinNum,
      drawTs: drawTs,
      joinCode: joinCode,
      limitLevels: _parseLimitLevels(value['limit_level']),
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'prize_name': prizeName,
        'num': winnerCount,
        'join_num': joinNum,
        'draw_ts': drawTs,
        'join_code': joinCode,
        if (limitLevels.isNotEmpty) 'limit_level': limitLevels,
      };

  static List<int> _parseLimitLevels(dynamic raw) {
    if (raw is! List) {
      return const <int>[];
    }
    final levels = <int>[];
    for (final item in raw) {
      final level = _toInt(item);
      if (level != null) {
        levels.add(level);
      }
    }
    return levels;
  }

  static int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is double) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  static String _readString(Map value, List<String> keys) =>
      _readMapString(value, keys);
}

/// 群 intro 中的福袋开奖结果。
class LuckyBagResult {
  const LuckyBagResult({
    required this.id,
    required this.winners,
  });

  final String id;
  final List<String> winners;

  static LuckyBagResult? fromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return fromMap(decoded);
      }
    } catch (_) {}
    return null;
  }

  static LuckyBagResult? fromMap(Map value) {
    final id = value['id']?.toString() ?? '';
    if (id.isEmpty) {
      return null;
    }
    final winners = _parseWinnerIds(value['winners'], excludeId: id);
    return LuckyBagResult(id: id, winners: winners);
  }

  static List<String> _parseWinnerIds(dynamic winnersRaw, {String? excludeId}) {
    final winners = <String>[];
    final seen = <String>{};
    void addWinner(String raw) {
      final accountId = raw.trim();
      if (accountId.isEmpty ||
          accountId == excludeId ||
          seen.contains(accountId)) {
        return;
      }
      seen.add(accountId);
      winners.add(accountId);
    }

    if (winnersRaw is List) {
      for (final item in winnersRaw) {
        if (item is Map) {
          addWinner(
            _readMapString(item, const [
              'account_id',
              'accountId',
              'accid',
              'user_id',
              'userId',
              'id',
              'username',
            ]),
          );
          continue;
        }
        addWinner(item?.toString() ?? '');
      }
    } else if (winnersRaw is Map) {
      for (final item in winnersRaw.values) {
        if (item is Map) {
          addWinner(
            _readMapString(item, const [
              'account_id',
              'accountId',
              'accid',
              'user_id',
              'userId',
              'id',
              'username',
            ]),
          );
        } else {
          addWinner(item?.toString() ?? '');
        }
      }
    } else if (winnersRaw is String) {
      for (final part in winnersRaw.split(RegExp(r'[,，\s]+'))) {
        addWinner(part);
      }
    }
    return List.unmodifiable(winners);
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'winners': winners,
      };
}
