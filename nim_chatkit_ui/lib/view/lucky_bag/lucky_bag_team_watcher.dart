import 'dart:async';

import 'package:common/lucky_bag_models.dart';
import 'package:flutter/foundation.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_core_v2/nim_core.dart';

typedef LuckyBagInfoCallback = void Function(LuckyBagInfo? info);
typedef LuckyBagResultCallback = void Function(LuckyBagResult result);

/// 监听当前群 customerExtension / intro 中的福袋字段变化。
class LuckyBagTeamWatcher {
  LuckyBagTeamWatcher({
    required this.teamId,
    this.onInfoChanged,
    this.onResult,
  });

  final String teamId;
  final LuckyBagInfoCallback? onInfoChanged;
  final LuckyBagResultCallback? onResult;

  StreamSubscription<NIMTeam>? _sub;
  String? _lastInfoRaw;
  String? _lastResultIntroRaw;
  String? _lastResultId;
  bool _ready = false;
  int _resultRequestSeq = 0;

  LuckyBagInfo? currentInfo;
  LuckyBagResult? lastResult;

  void start({NIMTeam? initialTeam}) {
    stop();
    _ready = false;
    if (initialTeam != null && initialTeam.teamId == teamId) {
      _applyTeam(initialTeam, bootstrap: true);
    } else {
      final cached = NIMChatCache.instance.teamInfo;
      if (cached != null && cached.teamId == teamId) {
        _applyTeam(cached, bootstrap: true);
      }
    }
    _ready = true;
    _sub = NIMChatCache.instance.teamInfoNotifier.listen((team) {
      if (team.teamId != teamId) {
        return;
      }
      _applyTeam(team);
    });
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _ready = false;
  }

  void _applyTeam(NIMTeam team, {bool bootstrap = false}) {
    final infoRaw = team.customerExtension;
    if (bootstrap || infoRaw != _lastInfoRaw) {
      _lastInfoRaw = infoRaw;
      final info = LuckyBagInfo.fromJsonString(infoRaw);
      currentInfo = info;
      // bootstrap 也同步给 UI，便于进群立刻展示进行中的福袋条
      onInfoChanged?.call(info);
      debugPrint(
        '[LuckyBag] team=$teamId customerExtension updated '
        'id=${info?.id} join=${info?.joinNum}/${info?.winnerCount} '
        'tradeNo=${info?.tradeNo} state=${info?.state} bootstrap=$bootstrap',
      );
    }

    final resultIntroRaw = team.intro?.trim();
    if (resultIntroRaw == null || resultIntroRaw.isEmpty) {
      return;
    }
    if (resultIntroRaw == _lastResultIntroRaw) {
      return;
    }
    _lastResultIntroRaw = resultIntroRaw;
    final requestSeq = ++_resultRequestSeq;
    unawaited(_resolveIntroResult(
      introRaw: resultIntroRaw,
      bootstrap: bootstrap,
      requestSeq: requestSeq,
    ));
  }

  Future<void> _resolveIntroResult({
    required String introRaw,
    required bool bootstrap,
    required int requestSeq,
  }) async {
    final result = await LuckyBagResult.resolveFromIntro(introRaw);
    if (requestSeq != _resultRequestSeq) {
      return;
    }
    if (result == null) {
      return;
    }
    if (result.id == _lastResultId) {
      return;
    }
    _lastResultId = result.id;
    lastResult = result;
    // 进会话时已有历史结果：只记 id，不弹窗；之后 intro 变化再弹
    if (bootstrap || !_ready) {
      debugPrint(
        '[LuckyBag] team=$teamId skip bootstrap intro result id=${result.id}',
      );
      return;
    }
    onResult?.call(result);
    debugPrint(
      '[LuckyBag] team=$teamId intro result id=${result.id} '
      'winners=${result.winners.length}',
    );
  }
}
