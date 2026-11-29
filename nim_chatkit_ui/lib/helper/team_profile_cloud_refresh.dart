import 'dart:async';

import 'package:common/utils/log_utils.dart';
import 'package:flutter/widgets.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 仅在距上次打开应用超过 [longOfflineGap] 时，从云端补齐群资料。
///
/// 补齐范围是当前账号已加入的全部群，不依赖这次有没有点进某个会话。
/// 没拉完的群会记在本地，下次打开应用继续，直到全部完成。
class TeamProfileCloudRefresh with WidgetsBindingObserver {
  TeamProfileCloudRefresh._();

  static final TeamProfileCloudRefresh instance = TeamProfileCloudRefresh._();

  static const Duration longOfflineGap = Duration(days: 7);
  static const int _maxConcurrent = 3;

  static const String _lastOpenPrefix = 'team_profile_cloud_refresh_last_open_';
  static const String _pendingPrefix = 'team_profile_cloud_refresh_pending_';
  static const String _catchAllPrefix = 'team_profile_cloud_refresh_catch_all_';

  final Set<String> _pending = <String>{};
  final Set<String> _inflight = <String>{};

  bool _installed = false;
  bool _pumping = false;
  bool _catchUpAll = false;
  bool _teamSyncFinished = false;
  int _emptyListRetries = 0;
  String? _accountId;
  DateTime? _lastDecisionAt;
  Future<void>? _decisionInFlight;

  void install() {
    if (_installed) {
      return;
    }
    _installed = true;
    WidgetsBinding.instance.addObserver(this);
    NimCore.instance.loginService.onLoginStatus.listen((status) {
      if (status == NIMLoginStatus.loginStatusLogined) {
        unawaited(onAppOpen(force: true));
      }
    });
    NimCore.instance.teamService.onSyncFinished.listen((_) {
      _teamSyncFinished = true;
      if (_catchUpAll || _pending.isNotEmpty) {
        unawaited(onAppOpen(force: true));
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(onAppOpen());
    }
  }

  Future<void> onAppOpen({bool force = false}) {
    install();
    final account = IMKitClient.account();
    if (account == null || account.isEmpty) {
      return Future.value();
    }
    final accountChanged = account != _accountId;
    final decidedRecently = _lastDecisionAt != null &&
        DateTime.now().difference(_lastDecisionAt!) <
            const Duration(seconds: 30);
    if (!force &&
        !accountChanged &&
        decidedRecently &&
        _decisionInFlight == null) {
      return Future.value();
    }
    if (_decisionInFlight != null && !accountChanged) {
      return _decisionInFlight!;
    }
    _accountId = account;
    if (accountChanged) {
      _pending.clear();
      _catchUpAll = false;
      _emptyListRetries = 0;
    }
    final future = _decide(account);
    _decisionInFlight = future;
    return future.whenComplete(() {
      if (identical(_decisionInFlight, future)) {
        _decisionInFlight = null;
        _lastDecisionAt = DateTime.now();
      }
    });
  }

  /// 当前群是否还在这次长时间离线的补齐名单里。
  Future<bool> needsRefresh({
    required String teamId,
    required NIMTeamType teamType,
  }) async {
    await onAppOpen();
    final account = IMKitClient.account();
    if (account == null || account.isEmpty || account != _accountId) {
      return false;
    }
    return _pending.contains(_key(teamType, teamId));
  }

  Future<void> markRefreshed({
    required String teamId,
    required NIMTeamType teamType,
  }) async {
    final account = _accountId ?? IMKitClient.account();
    if (account == null || account.isEmpty) {
      return;
    }
    if (_pending.remove(_key(teamType, teamId))) {
      await _persist(account);
    }
  }

  Future<void> _decide(String account) async {
    final prefs = await SharedPreferences.getInstance();
    if (_accountId != account) {
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final lastOpen = prefs.getInt(_lastOpenKey(account));
    final longGap =
        lastOpen == null || now - lastOpen >= longOfflineGap.inMilliseconds;
    await prefs.setInt(_lastOpenKey(account), now);
    if (_accountId != account) {
      return;
    }

    var catchUpAll = prefs.getBool(_catchAllKey(account)) ?? false;
    var pending =
        (prefs.getStringList(_pendingKey(account)) ?? const <String>[]).toSet();
    if (longGap) {
      catchUpAll = true;
      _emptyListRetries = 0;
      LogUtils.instance.i(
        'TeamProfileCloudRefresh',
        'refresh teams account:$account '
            'reason:${lastOpen == null ? 'no-last-open' : 'gap'} '
            'gapMs:${lastOpen == null ? -1 : now - lastOpen}',
      );
    }
    if (!catchUpAll && pending.isEmpty) {
      _catchUpAll = false;
      _pending.clear();
      return;
    }

    if (catchUpAll) {
      final listed = await _loadJoinedTeamKeys();
      if (_accountId != account) {
        return;
      }
      if (listed == null) {
        _catchUpAll = true;
        _pending
          ..clear()
          ..addAll(pending);
        await _persist(account);
        return;
      }
      if (listed.isEmpty && !_teamSyncFinished && _emptyListRetries < 1) {
        _emptyListRetries++;
        _catchUpAll = true;
        _pending.clear();
        await _persist(account);
        return;
      }
      pending = listed;
      catchUpAll = false;
      _emptyListRetries = 0;
    }

    _catchUpAll = catchUpAll;
    _pending
      ..clear()
      ..addAll(pending);
    await _persist(account);
    if (_accountId == account && _pending.isNotEmpty) {
      unawaited(_pump(account));
    }
  }

  Future<void> _pump(String account) async {
    if (_pumping) {
      return;
    }
    _pumping = true;
    final failed = <String>{};
    try {
      while (_accountId == account) {
        final batch = _pending
            .where((key) => !failed.contains(key) && !_inflight.contains(key))
            .take(_maxConcurrent)
            .toList();
        if (batch.isEmpty) {
          break;
        }
        await Future.wait(batch.map((key) async {
          final ok = await _refreshKey(account, key);
          if (!ok) {
            failed.add(key);
          }
        }));
      }
    } finally {
      _pumping = false;
      final runnable = _accountId == account &&
          _pending.any(
            (key) => !failed.contains(key) && !_inflight.contains(key),
          );
      if (runnable) {
        unawaited(_pump(account));
      }
    }
  }

  Future<bool> _refreshKey(String account, String key) async {
    if (_accountId != account || !_pending.contains(key)) {
      return true;
    }
    if (!_inflight.add(key)) {
      return true;
    }
    try {
      final parsed = _parse(key);
      if (parsed == null) {
        _pending.remove(key);
        await _persist(account);
        return true;
      }
      final result = await NimCore.instance.teamService.getTeamInfoFromCloud(
        teamId: parsed.$2,
        teamType: parsed.$1,
      );
      if (_accountId != account) {
        return false;
      }
      if (result.isSuccess && result.data != null) {
        if (_pending.remove(key)) {
          await _persist(account);
        }
        return true;
      }
      LogUtils.instance.i(
        'TeamProfileCloudRefresh',
        'cloud team failed key:$key code:${result.code}',
      );
      return false;
    } catch (e) {
      LogUtils.instance.i(
        'TeamProfileCloudRefresh',
        'cloud team error key:$key $e',
      );
      return false;
    } finally {
      _inflight.remove(key);
    }
  }

  Future<Set<String>?> _loadJoinedTeamKeys() async {
    try {
      final result = await NimCore.instance.teamService.getJoinedTeamList([
        NIMTeamType.typeNormal,
        NIMTeamType.typeSuper,
      ]);
      if (!result.isSuccess || result.data == null) {
        return null;
      }
      return result.data!
          .map((team) => _key(team.teamType, team.teamId))
          .toSet();
    } catch (e) {
      LogUtils.instance.i(
        'TeamProfileCloudRefresh',
        'load joined teams error $e',
      );
      return null;
    }
  }

  Future<void> _persist(String account) async {
    if (_accountId != account) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_catchAllKey(account), _catchUpAll);
    await prefs.setStringList(_pendingKey(account), _pending.toList());
  }

  String _key(NIMTeamType teamType, String teamId) {
    final prefix = teamType == NIMTeamType.typeSuper ? 's' : 'n';
    return '$prefix:$teamId';
  }

  (NIMTeamType, String)? _parse(String key) {
    final index = key.indexOf(':');
    if (index <= 0 || index >= key.length - 1) {
      return null;
    }
    final teamId = key.substring(index + 1);
    final teamType = key.substring(0, index) == 's'
        ? NIMTeamType.typeSuper
        : NIMTeamType.typeNormal;
    return (teamType, teamId);
  }

  String _lastOpenKey(String account) => '$_lastOpenPrefix$account';

  String _pendingKey(String account) => '$_pendingPrefix$account';

  String _catchAllKey(String account) => '$_catchAllPrefix$account';
}
