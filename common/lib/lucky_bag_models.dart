import 'dart:convert';

import 'package:common/remote_json_file.dart';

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

/// 福袋展示阶段
enum LuckyBagDisplayPhase {
  /// 进行中
  inProgress,

  /// 开奖中（已过结束时间，尚未收到 drawn 状态）
  drawing,

  /// 已开奖
  drawn,
}

/// 群 customerExtension 中的福袋信息。
class LuckyBagInfo {
  static const String stateCreated = 'created';
  static const String stateDrawn = 'drawn';

  const LuckyBagInfo({
    required this.tradeNo,
    required this.prizeName,
    required this.winnerCount,
    required this.joinNum,
    required this.startTs,
    required this.endTs,
    this.state = stateCreated,
    this.joinCode = '',
    this.limitLevels = const <int>[],
  });

  final String tradeNo;
  final String prizeName;
  final int winnerCount;
  final int joinNum;

  /// 开始时间戳（秒或毫秒，客户端归一化为毫秒）
  final int startTs;

  /// 结束时间戳（秒或毫秒，客户端归一化为毫秒）
  final int endTs;

  /// created=进行中，drawn=已开奖
  final String state;

  /// 参与口令，发送该文本即参与
  final String joinCode;

  /// 参与等级门槛，空表示无门槛
  final List<int> limitLevels;

  /// 兼容旧字段
  String get id => tradeNo;

  int get startTsMs => normalizeEpochMs(startTs);

  int get endTsMs => normalizeEpochMs(endTs);

  String get normalizedState {
    final raw = state.trim().toLowerCase();
    if (raw == stateDrawn) {
      return stateDrawn;
    }
    return stateCreated;
  }

  bool get isCreated => normalizedState == stateCreated;

  bool get isDrawn => normalizedState == stateDrawn;

  /// 右上角入口：仅进行中（created）显示，已开奖（drawn）不显示
  bool get shouldDisplay => tradeNo.isNotEmpty && isCreated;

  /// 是否仍可参与
  bool get canJoin {
    if (!isCreated) {
      return false;
    }
    final endMs = endTsMs;
    if (endMs <= 0) {
      return true;
    }
    return DateTime.now().millisecondsSinceEpoch < endMs;
  }

  /// 客户端时间可信：当前时间处于开始与结束之间
  bool get isInTrustedTimeWindow {
    final now = DateTime.now().millisecondsSinceEpoch;
    final startMs = startTsMs;
    final endMs = endTsMs;
    if (startMs <= 0 || endMs <= 0 || endMs <= startMs) {
      return false;
    }
    return now >= startMs && now <= endMs;
  }

  LuckyBagDisplayPhase get displayPhase {
    if (isDrawn) {
      return LuckyBagDisplayPhase.drawn;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (endTsMs > 0 && now >= endTsMs) {
      return LuckyBagDisplayPhase.drawing;
    }
    return LuckyBagDisplayPhase.inProgress;
  }

  /// 仅在可信时间窗口内、且尚未到结束时间时展示倒计时
  bool get shouldShowCountdown {
    if (isDrawn || !isInTrustedTimeWindow) {
      return false;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    return endTsMs > now;
  }

  Duration get countdownRemain {
    final now = DateTime.now().millisecondsSinceEpoch;
    final endMs = endTsMs;
    if (endMs <= now) {
      return Duration.zero;
    }
    return Duration(milliseconds: endMs - now);
  }

  static int normalizeEpochMs(int epoch) {
    if (epoch <= 0) {
      return 0;
    }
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
    final tradeNo = _readMapString(value, const ['trade_no', 'id']);
    if (tradeNo.isEmpty) {
      return null;
    }
    final prizeName = value['prize_name']?.toString() ?? '';
    final winnerCount = _toInt(value['num']) ?? 0;
    final joinNum = _toInt(value['join_num']) ?? 0;
    final startTs = _toInt(value['start_ts']) ?? 0;
    final endTs = _toInt(value['end_ts']) ?? 0;
    final stateRaw = value['state']?.toString().trim().toLowerCase();
    final joinCode = _readMapString(value, const [
      'join_code',
      'joinCode',
      'code',
      'keyword',
      'join_keyword',
    ]);
    return LuckyBagInfo(
      tradeNo: tradeNo,
      prizeName: prizeName,
      winnerCount: winnerCount,
      joinNum: joinNum,
      startTs: startTs,
      endTs: endTs,
      state: stateRaw == stateDrawn ? stateDrawn : stateCreated,
      joinCode: joinCode,
      limitLevels: _parseLimitLevels(value['limit_levels']),
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'trade_no': tradeNo,
        'prize_name': prizeName,
        'num': winnerCount,
        'join_num': joinNum,
        'start_ts': startTs,
        'end_ts': endTs,
        'state': normalizedState,
        'join_code': joinCode,
        if (limitLevels.isNotEmpty) 'limit_levels': limitLevels,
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
}

/// 群 intro 中的福袋开奖结果。
class LuckyBagResult {
  const LuckyBagResult({required this.tradeNo, required this.winners});

  final String tradeNo;
  final List<String> winners;

  String get id => tradeNo;

  static Future<LuckyBagResult?> resolveFromIntro(String? raw) async {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final trimmed = raw.trim();
    // ignore: avoid_print
    print('ddd== resolveFromIntro raw=$trimmed');
    if (trimmed.startsWith('{')) {
      final result = fromJsonString(trimmed);
      // ignore: avoid_print
      print(
        'ddd== resolveFromIntro inline tradeNo=${result?.tradeNo} '
        'winners=${result?.winners}',
      );
      return result;
    }
    final url = RemoteJsonFileLoader.resolveDownloadUrl(trimmed);
    // ignore: avoid_print
    print('ddd== resolveFromIntro url=$url');
    final text = await RemoteJsonFileLoader.loadText(trimmed);
    // ignore: avoid_print
    print('ddd== resolveFromIntro data=$text');
    if (text == null || text.trim().isEmpty) {
      return null;
    }
    final result = fromJsonString(text.trim());
    // ignore: avoid_print
    print(
      'ddd== resolveFromIntro tradeNo=${result?.tradeNo} '
      'winners=${result?.winners}',
    );
    return result;
  }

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
    final tradeNo = _readMapString(value, const ['trade_no', 'id']);
    if (tradeNo.isEmpty) {
      return null;
    }
    final winners = _parseWinnerIds(value['winners'], excludeId: tradeNo);
    return LuckyBagResult(tradeNo: tradeNo, winners: winners);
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
        'trade_no': tradeNo,
        'winners': winners,
      };
}
