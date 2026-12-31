import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:common/utils/log_utils.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/extension.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/repo/conversation_repo.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:path_provider/path_provider.dart';

/// 置顶会话权重管理。
///
/// 排序只读内存缓存；本地会话 [NIMConversation.localExtension] 负责本机持久化；
/// 好友 / 自己的群成员 [serverExtension] 负责多端校准。
class PinManager {
  PinManager._();

  static final PinManager instance = PinManager._();

  static const String pinField = 'pin';
  static const int step = 1000000;
  static const int _friendExtensionLimit = 256;
  static const int _teamQueryConcurrency = 4;
  static const int _maxCloudRetry = 3;
  static const Duration _calibrateDebounce = Duration(milliseconds: 400);
  static const String _logTag = 'PinManager';
  static const int rankCap = 9007199254740991;

  final Map<String, int> _weights = {};
  final Map<String, int> _pendingPersistWeight = {};
  final Map<String, bool> _confirmedStickTop = {};
  final Map<String, Future<void>> _opChains = {};
  final Map<String, Future<void>> _diskChains = {};
  final Map<String, Timer> _checks = {};
  final Map<String, Timer> _retries = {};
  final Map<String, Timer> _recentRanks = {};
  final Map<String, int> _deferredRemote = {};
  final Map<String, int> _awaitingRemoteAck = {};
  final Map<String, int> _opSeq = {};
  final Map<String, int> _cloudRetryCount = {};
  final Set<String> _diskCleanupPending = {};
  final Set<String> _remoteReloadInFlight = {};
  int _pendingEpoch = 0;
  final StreamController<void> _changedController =
      StreamController<void>.broadcast();
  final StreamController<PinChange> _appliedController =
      StreamController<PinChange>.broadcast();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  bool _started = false;
  bool _diskHealthy = true;
  int _generation = 0;
  String? _boundAccountId;
  Future<void>? _readyFuture;
  Future<void>? _calibrateFuture;
  Future<void>? _flushFuture;
  Timer? _calibrateTimer;
  bool _calibrateFriends = false;
  bool _calibrateTeams = false;

  Stream<void> get onChanged => _changedController.stream;

  Stream<PinChange> get onApplied => _appliedController.stream;

  int get generation => _generation;

  int getWeight(String conversationId) => _weights[conversationId] ?? 0;

  bool get hasPendingSync => _pendingPersistWeight.isNotEmpty;

  void start() {
    if (_started) {
      return;
    }
    _started = true;
    _subscriptions.add(
      NimCore.instance.friendService.onFriendInfoChanged.listen((friend) {
        unawaited(_applyFriendWeight(friend));
      }),
    );
    _subscriptions.add(
      NimCore.instance.teamService.onTeamMemberInfoUpdated.listen((members) {
        unawaited(_applyTeamMemberWeights(members));
      }),
    );
  }

  void clear() {
    final accountId = _boundAccountId;
    final snapshot = Map<String, int>.from(_pendingPersistWeight);
    _generation++;
    _boundAccountId = null;
    _weights.clear();
    _pendingPersistWeight.clear();
    for (final timer in [
      ..._checks.values,
      ..._retries.values,
      ..._recentRanks.values,
    ]) {
      timer.cancel();
    }
    _checks.clear();
    _retries.clear();
    _recentRanks.clear();
    _deferredRemote.clear();
    _awaitingRemoteAck.clear();
    _opSeq.clear();
    _remoteReloadInFlight.clear();
    _diskCleanupPending.clear();
    _pendingEpoch++;
    _confirmedStickTop.clear();
    _opChains.clear();
    _cloudRetryCount.clear();
    _diskHealthy = true;
    _readyFuture = null;
    _calibrateFuture = null;
    _flushFuture = null;
    _calibrateFriends = false;
    _calibrateTeams = false;
    _calibrateTimer?.cancel();
    if (accountId != null && accountId.isNotEmpty) {
      unawaited(_savePendingSnapshot(accountId, snapshot));
    }
    _notifyChanged();
  }

  void _publish(String conversationId, bool pinned) {
    if (!_appliedController.isClosed) {
      _appliedController.add(PinChange(_generation, conversationId, pinned));
    }
    _notifyChanged();
  }

  void markConfirmedStickTop(String conversationId, bool stickTop) {
    _confirmedStickTop[conversationId] = stickTop;
    _publish(conversationId, stickTop);
    final token = _captureToken();
    _checks.remove(conversationId)?.cancel();
    void check(int attempt) {
      late final Timer timer;
      timer = Timer(Duration(milliseconds: const [650, 1200, 2400][attempt]),
          () async {
        if (!_isCurrent(token) || _checks[conversationId] != timer) {
          return;
        }
        NIMConversation? row;
        try {
          final result = await ConversationRepo.getConversation(conversationId)
              .timeout(const Duration(seconds: 4));
          if (result.isSuccess) {
            row = result.data;
          }
        } catch (error) {
          _logW('verify pin failed: $error');
        }
        if (!_isCurrent(token) || _checks[conversationId] != timer) {
          return;
        }
        if (row?.stickTop != stickTop && attempt < 2) {
          check(attempt + 1);
          return;
        }
        _checks.remove(conversationId);
        if (row?.stickTop == stickTop) {
          unawaited(_convergeAfterVerify(conversationId, token, stickTop));
        } else {
          _logW('pin verification unresolved: $conversationId');
          unawaited(calibrateFromCloud());
        }
      });
      _checks[conversationId] = timer;
    }

    check(0);
  }

  /// 若回调里的 stickTop 与刚确认的本地状态冲突，先保住本地结果并返回 true。
  bool applyConfirmedStickTop(NIMConversation conversation) {
    final confirmed = _confirmedStickTop[conversation.conversationId];
    if (confirmed == null || confirmed == conversation.stickTop) {
      return false;
    }
    conversation.stickTop = confirmed;
    return true;
  }

  void _holdRank(String conversationId) {
    _recentRanks.remove(conversationId)?.cancel();
    _recentRanks[conversationId] = Timer(const Duration(seconds: 2), () {
      _recentRanks.remove(conversationId);
      _resumeRemote(conversationId);
    });
  }

  /// 从会话对象恢复权重。列表查询和会话变更时调用，不额外访问好友/群成员。
  void hydrateConversation(NIMConversation conversation) {
    applyConfirmedStickTop(conversation);
    final conversationId = conversation.conversationId;
    if (_checks.containsKey(conversationId) ||
        _recentRanks.containsKey(conversationId)) {
      return;
    }
    if (_pendingPersistWeight.containsKey(conversationId)) {
      final pending = _pendingPersistWeight[conversationId] ?? 0;
      if (pending <= 0) {
        _weights.remove(conversationId);
      } else {
        _weights[conversationId] = pending;
      }
      return;
    }
    if (!conversation.stickTop) {
      _weights.remove(conversationId);
      return;
    }
    final localWeight = readPinWeight(conversation.localExtension);
    if (localWeight == null) {
      return;
    }
    if (localWeight <= 0) {
      _weights.remove(conversationId);
      return;
    }
    _weights[conversationId] = localWeight;
  }

  void hydrateConversations(Iterable<NIMConversation> conversations) {
    for (final conversation in conversations) {
      hydrateConversation(conversation);
    }
  }

  Future<void> ensureReady() {
    start();
    final accountId = IMKitClient.account();
    if (accountId == null || accountId.isEmpty) {
      return Future.value();
    }
    _boundAccountId ??= accountId;
    return _readyFuture ??= _ensureReadyInternal();
  }

  Future<NIMResult<void>> pin(String conversationId) {
    final token = _captureToken();
    return _enqueueOp(
      conversationId,
      () => _pinInternal(conversationId, token),
    );
  }

  Future<NIMResult<void>> unpin(String conversationId) {
    final token = _captureToken();
    return _enqueueOp(
      conversationId,
      () => _unpinInternal(conversationId, token),
    );
  }

  Future<NIMResult<void>> setPinned(String conversationId, bool pinned) {
    return pinned ? pin(conversationId) : unpin(conversationId);
  }

  Future<NIMResult<List<NIMConversation>>> getStickTopConversationList() {
    return _getStickTopConversationResult();
  }

  /// 按当前展示顺序提交置顶权重。只写入权重确有变化的会话。
  /// 调用方必须传入完整置顶列表，避免和未传入会话发生权重冲突。
  Future<bool> reorderPinned(
    List<String> conversationIdsInDisplayOrder, {
    String? movedId,
  }) async {
    return (await saveOrder(conversationIdsInDisplayOrder, movedId: movedId)) !=
        PinSave.failed;
  }

  Future<PinSave> saveOrder(List<String> ids, {String? movedId}) async {
    if (ids.isEmpty) {
      return PinSave.saved;
    }
    final token = _captureToken();
    final order = List<String>.unmodifiable(ids);
    return _enqueueOp('order', () async {
      await ensureReady();
      if (!_isCurrent(token) ||
          !_diskHealthy ||
          order.toSet().length != order.length ||
          order.any((id) => !_ownsConversation(id, token))) {
        return PinSave.failed;
      }
      final currentResult = await getStickTopConversationList();
      if (!_isCurrent(token) || !currentResult.isSuccess) {
        return PinSave.failed;
      }
      final current = currentResult.data ?? const <NIMConversation>[];
      hydrateConversations(current);
      if (current.length != order.length ||
          !order
              .toSet()
              .containsAll(current.map((row) => row.conversationId))) {
        return PinSave.failed;
      }
      final ranks = buildReorderWeights(order, movedId: movedId);
      final delta = Map<String, int>.from(ranks)
        ..removeWhere((id, rank) => getWeight(id) == rank);
      if (delta.isEmpty) {
        return order.any(_pendingPersistWeight.containsKey)
            ? PinSave.pending
            : PinSave.saved;
      }
      final before = Map<String, int>.from(_pendingPersistWeight);
      _pendingPersistWeight.addAll(delta);
      _pendingEpoch++;
      final written = await _ensurePendingDurable(token);
      if (!_isCurrent(token)) {
        return PinSave.failed;
      }
      if (!written) {
        _pendingPersistWeight
          ..clear()
          ..addAll(before);
        _pendingEpoch++;
        return PinSave.failed;
      }
      delta.forEach((id, rank) {
        _cancelRetry(id);
        setWeight(id, rank);
        _bumpOpSeq(id);
        _awaitingRemoteAck[id] = rank;
        _holdRank(id);
      });
      _notifyChanged();
      await _drainWeights(token, delta);
      if (!_isCurrent(token)) {
        return PinSave.failed;
      }
      return order.any(_pendingPersistWeight.containsKey)
          ? PinSave.pending
          : PinSave.saved;
    });
  }

  Map<String, int> buildReorderWeights(List<String> ids, {String? movedId}) {
    final ranks = {for (final id in ids) id: getWeight(id)};
    bool descending() {
      var prev = rankCap + 1;
      for (final id in ids) {
        final rank = ranks[id]!;
        if (rank <= 0 || rank >= prev) {
          return false;
        }
        prev = rank;
      }
      return true;
    }

    if (ids.isEmpty || descending()) {
      return ranks;
    }
    final candidates = <int>{if (movedId != null) ids.indexOf(movedId)};
    for (var i = 1; i < ids.length; i++) {
      if (ranks[ids[i - 1]]! <= ranks[ids[i]]!) {
        candidates.addAll([i - 1, i]);
        break;
      }
    }
    for (final i in candidates) {
      if (i < 0) {
        continue;
      }
      final next = rankBetween(
        i == 0 ? null : ranks[ids[i - 1]],
        i + 1 == ids.length ? null : ranks[ids[i + 1]],
      );
      if (next == null) {
        continue;
      }
      final old = ranks[ids[i]]!;
      ranks[ids[i]] = next;
      if (descending()) {
        return ranks;
      }
      ranks[ids[i]] = old;
    }

    var left = 0;
    var right = ids.length - 1;
    while (left < right &&
        ranks[ids[left]]! > ranks[ids[left + 1]]! &&
        ranks[ids[left]]! <= rankCap) {
      left++;
    }
    while (right > left &&
        ranks[ids[right]]! > 0 &&
        ranks[ids[right - 1]]! > ranks[ids[right]]!) {
      right--;
    }
    while (true) {
      final low = right + 1 < ids.length ? ranks[ids[right + 1]]! : 0;
      final high = left == 0
          ? min(rankCap, low + (right - left + 2) * step)
          : ranks[ids[left - 1]]!;
      final gap = (high - low) ~/ (right - left + 2);
      if (low >= 0 && high <= rankCap && gap > 0) {
        for (var i = left; i <= right; i++) {
          ranks[ids[i]] = low + (right - i + 1) * gap;
        }
        if (descending()) {
          return ranks;
        }
      }
      if (left == 0 && right == ids.length - 1) {
        var cursor = (ids.length + 1) * step;
        for (final id in ids) {
          ranks[id] = cursor;
          cursor -= step;
        }
        return ranks;
      }
      if (left > 0) {
        left--;
      }
      if (right + 1 < ids.length) {
        right++;
      }
    }
  }

  static int? rankBetween(int? above, int? below) {
    final low = below ?? 0;
    if (low < 0 || low > rankCap) {
      return null;
    }
    if (above == null) {
      return low <= rankCap - step ? low + step : null;
    }
    if (above > rankCap || above - low <= 1) {
      return null;
    }
    return low + (above - low) ~/ 2;
  }

  Future<void> flushPendingWeights() {
    return _flushFuture ??= _flushPendingWeightsInternal().whenComplete(() {
      _flushFuture = null;
    });
  }

  Future<void> calibrateFromCloud() {
    return scheduleCalibrate(friends: true, teams: true);
  }

  Future<void> calibrateFriends() {
    return scheduleCalibrate(friends: true, teams: false);
  }

  Future<void> calibrateTeams() {
    return scheduleCalibrate(friends: false, teams: true);
  }

  Future<void> scheduleCalibrate({
    required bool friends,
    required bool teams,
  }) {
    start();
    _calibrateFriends = _calibrateFriends || friends;
    _calibrateTeams = _calibrateTeams || teams;
    _calibrateTimer?.cancel();
    _calibrateTimer = Timer(_calibrateDebounce, () {
      unawaited(_runScheduledCalibrate());
    });
    return Future.value();
  }

  void setWeight(String conversationId, int weight) {
    if (conversationId.isEmpty) {
      return;
    }
    if (weight <= 0) {
      _weights.remove(conversationId);
    } else {
      _weights[conversationId] = weight;
    }
  }

  Future<NIMResult<void>> _pinInternal(
    String conversationId,
    _PinOpToken token,
  ) async {
    if (conversationId.isEmpty) {
      return NIMResult.failure(message: 'conversationId is empty');
    }
    await ensureReady();
    if (!_isCurrent(token) ||
        !_ownsConversation(conversationId, token) ||
        !_diskHealthy) {
      return NIMResult.failure(message: 'account switched');
    }
    final previousWeight = getWeight(conversationId);
    final next = _nextWeight();
    setWeight(conversationId, next);
    _notifyChanged();

    final stickResult = await ConversationRepo.addStickTop(conversationId);
    if (!_isCurrent(token)) {
      return NIMResult.failure(message: 'account switched');
    }
    if (!stickResult.isSuccess) {
      setWeight(conversationId, previousWeight);
      _notifyChanged();
      return stickResult;
    }

    markConfirmedStickTop(conversationId, true);
    _bumpOpSeq(conversationId);
    _awaitingRemoteAck[conversationId] = next;
    _pendingPersistWeight[conversationId] = next;
    _pendingEpoch++;
    _cloudRetryCount[conversationId] = 0;
    final durable = await _ensurePendingDurable(token);
    if (!_isCurrent(token)) {
      return NIMResult.failure(message: 'account switched');
    }
    if (!durable) {
      _scheduleRetry(conversationId);
      return NIMResult.failure(message: 'pin pending write failed');
    }
    final localOk = await _persistLocalWeight(conversationId, next, token);
    if (!_isCurrent(token)) {
      return NIMResult.failure(message: 'account switched');
    }
    if (!localOk) {
      _scheduleRetry(conversationId);
      return stickResult;
    }
    await _persistCloudAndTrack(conversationId, next, token);
    return stickResult;
  }

  Future<NIMResult<void>> _unpinInternal(
    String conversationId,
    _PinOpToken token,
  ) async {
    if (conversationId.isEmpty) {
      return NIMResult.failure(message: 'conversationId is empty');
    }
    await ensureReady();
    if (!_isCurrent(token) ||
        !_ownsConversation(conversationId, token) ||
        !_diskHealthy) {
      return NIMResult.failure(message: 'account switched');
    }
    final previousWeight = getWeight(conversationId);
    setWeight(conversationId, 0);
    _notifyChanged();

    final stickResult = await ConversationRepo.removeStickTop(conversationId);
    if (!_isCurrent(token)) {
      return NIMResult.failure(message: 'account switched');
    }
    if (!stickResult.isSuccess) {
      setWeight(conversationId, previousWeight);
      _notifyChanged();
      return stickResult;
    }

    markConfirmedStickTop(conversationId, false);
    _bumpOpSeq(conversationId);
    _awaitingRemoteAck[conversationId] = 0;
    _pendingPersistWeight[conversationId] = 0;
    _pendingEpoch++;
    _cloudRetryCount[conversationId] = 0;
    final durable = await _ensurePendingDurable(token);
    if (!_isCurrent(token)) {
      return NIMResult.failure(message: 'account switched');
    }
    if (!durable) {
      _scheduleRetry(conversationId);
      return NIMResult.failure(message: 'pin pending write failed');
    }
    final localOk = await _persistLocalWeight(conversationId, 0, token);
    if (!_isCurrent(token)) {
      return NIMResult.failure(message: 'account switched');
    }
    if (!localOk) {
      _scheduleRetry(conversationId);
      return stickResult;
    }
    await _persistCloudAndTrack(conversationId, 0, token);
    return stickResult;
  }

  Future<T> _enqueueOp<T>(String conversationId, Future<T> Function() task) {
    final previous = _opChains[conversationId] ?? Future.value();
    final completer = Completer<T>();
    late final Future<void> chain;
    chain = previous.catchError((_) {}).then((_) async {
      try {
        completer.complete(await task());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    }).whenComplete(() {
      if (identical(_opChains[conversationId], chain)) {
        _opChains.remove(conversationId);
      }
    });
    _opChains[conversationId] = chain;
    return completer.future;
  }

  Future<void> _persistCloudAndTrack(
    String conversationId,
    int weight,
    _PinOpToken token,
  ) async {
    final cloudOk = await _persistCloudWeight(conversationId, weight, token);
    if (!_isCurrent(token)) {
      return;
    }
    if (_pendingPersistWeight[conversationId] != weight) {
      return;
    }
    if (cloudOk) {
      await _completePending(conversationId, token);
      return;
    }
    _scheduleRetry(conversationId);
  }

  Future<void> _completePending(
    String conversationId,
    _PinOpToken token,
  ) async {
    _pendingPersistWeight.remove(conversationId);
    _pendingEpoch++;
    _cancelRetry(conversationId);
    final saved = await _persistCurrentPending(token);
    if (!_isCurrent(token)) {
      return;
    }
    if (!saved) {
      _diskCleanupPending.add(conversationId);
      _scheduleCleanupRetry(token);
      return;
    }
    _diskCleanupPending.remove(conversationId);
    _resumeRemote(conversationId);
  }

  Future<void> _drainWeights(
    _PinOpToken token,
    Map<String, int> batch,
  ) async {
    final entries = batch.entries.toList();
    for (var i = 0; i < entries.length; i += 4) {
      if (!_isCurrent(token)) {
        return;
      }
      await Future.wait(entries.skip(i).take(4).map((entry) {
        return _enqueueOp(entry.key, () async {
          if (!_isCurrent(token) ||
              _pendingPersistWeight[entry.key] != entry.value) {
            return;
          }
          final localOk =
              await _persistLocalWeight(entry.key, entry.value, token);
          if (!_isCurrent(token)) {
            return;
          }
          if (!localOk) {
            _scheduleRetry(entry.key);
            return;
          }
          final cloudOk =
              await _persistCloudWeight(entry.key, entry.value, token);
          if (!_isCurrent(token)) {
            return;
          }
          if (_pendingPersistWeight[entry.key] != entry.value) {
            return;
          }
          if (cloudOk) {
            _pendingPersistWeight.remove(entry.key);
            _pendingEpoch++;
            _cancelRetry(entry.key);
          } else {
            _scheduleRetry(entry.key);
          }
        });
      }));
    }
    if (_isCurrent(token)) {
      final saved = await _persistCurrentPending(token);
      if (saved) {
        for (final id in batch.keys) {
          if (!_pendingPersistWeight.containsKey(id)) {
            _diskCleanupPending.remove(id);
            _resumeRemote(id);
          }
        }
      } else {
        _diskCleanupPending.addAll(
          batch.keys.where((id) => !_pendingPersistWeight.containsKey(id)),
        );
        _scheduleCleanupRetry(token);
      }
    }
  }

  void _cancelRetry(String conversationId) {
    _retries.remove(conversationId)?.cancel();
    _cloudRetryCount.remove(conversationId);
  }

  Future<void> _flushPendingWeightsInternal() async {
    final token = _captureToken();
    if (!_isCurrent(token)) {
      return;
    }
    if (_pendingPersistWeight.isEmpty) {
      if (_diskCleanupPending.isNotEmpty) {
        final saved = await _persistCurrentPending(token);
        if (saved && _isCurrent(token)) {
          final ids = _diskCleanupPending.toList();
          _diskCleanupPending.clear();
          for (final id in ids) {
            _resumeRemote(id);
          }
        }
      }
      return;
    }
    final pending = Map<String, int>.from(_pendingPersistWeight);
    for (final entry in pending.entries) {
      await _enqueueOp(entry.key, () async {
        if (!_isCurrent(token)) {
          return;
        }
        if (_pendingPersistWeight[entry.key] != entry.value) {
          return;
        }
        final localOk =
            await _persistLocalWeight(entry.key, entry.value, token);
        if (!_isCurrent(token)) {
          return;
        }
        if (!localOk) {
          _logW('flush pending pin weight failed: ${entry.key}');
          _scheduleRetry(entry.key);
          return;
        }
        final cloudOk =
            await _persistCloudWeight(entry.key, entry.value, token);
        if (!_isCurrent(token)) {
          return;
        }
        if (_pendingPersistWeight[entry.key] != entry.value) {
          return;
        }
        if (cloudOk) {
          _pendingPersistWeight.remove(entry.key);
          _pendingEpoch++;
          _cloudRetryCount.remove(entry.key);
        } else {
          _logW('flush pending pin weight failed: ${entry.key}');
          _scheduleRetry(entry.key);
        }
      });
    }
    if (_isCurrent(token)) {
      final saved = await _persistCurrentPending(token);
      if (saved) {
        for (final id in pending.keys) {
          if (!_pendingPersistWeight.containsKey(id)) {
            _diskCleanupPending.remove(id);
            _resumeRemote(id);
          }
        }
      } else {
        _diskCleanupPending.addAll(
          pending.keys.where((id) => !_pendingPersistWeight.containsKey(id)),
        );
        _scheduleCleanupRetry(token);
      }
    }
  }

  Future<void> _ensureReadyInternal() async {
    final token = _captureToken();
    await _restorePendingFromDisk(token.accountId);
    if (!_isCurrent(token)) {
      return;
    }
    final stickTopResult = await _getStickTopConversationResult();
    if (!_isCurrent(token)) {
      return;
    }
    if (stickTopResult.isSuccess) {
      hydrateConversations(stickTopResult.data ?? const <NIMConversation>[]);
    }
    unawaited(flushPendingWeights());
  }

  Future<void> _runScheduledCalibrate() {
    return _calibrateFuture ??= _calibrateFromCloudInternal().whenComplete(() {
      _calibrateFuture = null;
      if (_calibrateFriends || _calibrateTeams) {
        unawaited(_runScheduledCalibrate());
      }
    });
  }

  Future<void> _calibrateFromCloudInternal() async {
    await ensureReady();
    await flushPendingWeights();
    final token = _captureToken();
    if (!_isCurrent(token)) {
      return;
    }
    final friends = _calibrateFriends;
    final teams = _calibrateTeams;
    _calibrateFriends = false;
    _calibrateTeams = false;

    final stickTopResult = await _getStickTopConversationResult();
    if (!_isCurrent(token)) {
      return;
    }
    if (!stickTopResult.isSuccess) {
      _logW('calibrate stickTop list failed: ${stickTopResult.errorDetails}');
      return;
    }
    final stickTopList = stickTopResult.data ?? const <NIMConversation>[];
    if (stickTopList.isEmpty) {
      return;
    }

    var changed = false;
    final p2pIds = <String>[];
    final teamConversations = <NIMConversation>[];
    for (final conversation in stickTopList) {
      hydrateConversation(conversation);
      if (friends && conversation.type == NIMConversationType.p2p) {
        p2pIds.add(
            ChatKitUtils.getConversationTargetId(conversation.conversationId));
      } else if (teams &&
          (conversation.type == NIMConversationType.team ||
              conversation.type == NIMConversationType.superTeam)) {
        teamConversations.add(conversation);
      }
    }

    if (friends && p2pIds.isNotEmpty) {
      final friendResult =
          await NimCore.instance.friendService.getFriendByIds(p2pIds);
      if (!_isCurrent(token)) {
        return;
      }
      if (!friendResult.isSuccess) {
        _logW('calibrate friends failed: ${friendResult.errorDetails}');
      } else {
        final friendList = friendResult.data ?? const <NIMFriend>[];
        for (final friend in friendList) {
          changed =
              await _applyFriendWeight(friend, authoritative: true) || changed;
          if (!_isCurrent(token)) {
            return;
          }
        }
      }
    }

    if (teams && teamConversations.isNotEmpty) {
      changed =
          await _calibrateTeamWeights(teamConversations, token) || changed;
    }

    if (!_isCurrent(token)) {
      return;
    }
    if (_calibrateFriends || _calibrateTeams) {
      unawaited(_runScheduledCalibrate());
    }
    if (changed) {
      _notifyChanged();
    }
  }

  Future<bool> _calibrateTeamWeights(
    List<NIMConversation> teamConversations,
    _PinOpToken token,
  ) async {
    final myAccountId = token.accountId;
    if (myAccountId == null || myAccountId.isEmpty) {
      return false;
    }
    var changed = false;
    for (var i = 0; i < teamConversations.length; i += _teamQueryConcurrency) {
      if (!_isCurrent(token)) {
        return changed;
      }
      final end = (i + _teamQueryConcurrency < teamConversations.length)
          ? i + _teamQueryConcurrency
          : teamConversations.length;
      final chunk = teamConversations.sublist(i, end);
      final results = await Future.wait(chunk.map((conversation) async {
        final teamId =
            ChatKitUtils.getConversationTargetId(conversation.conversationId);
        final teamType = conversation.type == NIMConversationType.superTeam
            ? NIMTeamType.typeSuper
            : NIMTeamType.typeNormal;
        final memberResult = await NimCore.instance.teamService
            .getTeamMemberListByIds(teamId, teamType, [myAccountId]);
        return (conversation: conversation, result: memberResult);
      }));
      if (!_isCurrent(token)) {
        return changed;
      }
      for (final item in results) {
        if (!item.result.isSuccess) {
          _logW(
              'calibrate team member failed: ${item.conversation.conversationId} ${item.result.errorDetails}');
          continue;
        }
        final members = item.result.data ?? const <NIMTeamMember>[];
        if (members.isEmpty) {
          continue;
        }
        changed = await _applyTeamMemberWeight(
              members.first,
              conversationId: item.conversation.conversationId,
              authoritative: true,
            ) ||
            changed;
      }
    }
    return changed;
  }

  Future<bool> _applyFriendWeight(
    NIMFriend friend, {
    bool notify = true,
    bool authoritative = false,
  }) async {
    final conversationId = ChatKitUtils.conversationId(
      friend.accountId,
      NIMConversationType.p2p,
    );
    if (conversationId == null || conversationId.isEmpty) {
      return false;
    }
    final cloudWeight = readRemotePinWeight(friend.serverExtension);
    if (cloudWeight == null) {
      return false;
    }
    if (!authoritative) {
      _noteRemoteEvent(conversationId, cloudWeight);
      return false;
    }
    return _applyRemoteWeight(
      conversationId,
      cloudWeight,
      notify: notify,
      authoritative: true,
    );
  }

  void _noteRemoteEvent(String conversationId, int cloudWeight) {
    _deferredRemote[conversationId] = cloudWeight;
    if (_pendingPersistWeight.containsKey(conversationId) ||
        _checks.containsKey(conversationId) ||
        _recentRanks.containsKey(conversationId) ||
        _diskCleanupPending.contains(conversationId)) {
      return;
    }
    unawaited(_reloadLatestRemote(conversationId, _captureToken()));
  }

  Future<void> _applyTeamMemberWeights(List<NIMTeamMember> members) async {
    final myAccountId = IMKitClient.account();
    if (myAccountId == null || myAccountId.isEmpty) {
      return;
    }
    var changed = false;
    for (final member in members) {
      if (member.accountId != myAccountId) {
        continue;
      }
      changed =
          await _applyTeamMemberWeight(member, authoritative: true) || changed;
    }
    if (changed) {
      _notifyChanged();
    }
  }

  Future<bool> _applyTeamMemberWeight(
    NIMTeamMember member, {
    String? conversationId,
    bool notify = true,
    bool authoritative = false,
  }) async {
    final resolvedConversationId = conversationId ??
        await _teamConversationId(member.teamId, member.teamType);
    if (resolvedConversationId == null || resolvedConversationId.isEmpty) {
      return false;
    }
    final cloudWeight = readRemotePinWeight(member.serverExtension);
    if (cloudWeight == null) {
      return false;
    }
    if (!authoritative) {
      _noteRemoteEvent(resolvedConversationId, cloudWeight);
      return false;
    }
    return _applyRemoteWeight(
      resolvedConversationId,
      cloudWeight,
      notify: notify,
      authoritative: true,
    );
  }

  Future<bool> _applyRemoteWeight(
    String conversationId,
    int cloudWeight, {
    required bool notify,
    bool authoritative = false,
  }) async {
    final token = _captureToken();
    final seq = _opSeq[conversationId] ?? 0;
    return _enqueueOp(conversationId, () async {
      if (!_isCurrent(token) || !_ownsConversation(conversationId, token)) {
        return false;
      }
      await ensureReady();
      if (!_isCurrent(token) || !_diskHealthy) {
        return false;
      }
      if ((_opSeq[conversationId] ?? 0) != seq) {
        return false;
      }
      if (_pendingPersistWeight.containsKey(conversationId) ||
          _checks.containsKey(conversationId) ||
          _recentRanks.containsKey(conversationId) ||
          _diskCleanupPending.contains(conversationId)) {
        _deferredRemote[conversationId] = cloudWeight;
        return false;
      }
      try {
        final current = await ConversationRepo.getConversation(conversationId);
        if (!_isCurrent(token) ||
            (_opSeq[conversationId] ?? 0) != seq ||
            !current.isSuccess ||
            current.data == null) {
          return false;
        }
        final row = current.data!;
        final pinned = cloudWeight > 0;
        final confirmed = _confirmedStickTop[conversationId];
        if (!authoritative && confirmed != null && confirmed != pinned) {
          return false;
        }
        if (authoritative &&
            confirmed != null &&
            confirmed != pinned &&
            row.stickTop == confirmed) {
          return false;
        }
        if (authoritative) {
          _awaitingRemoteAck.remove(conversationId);
          if (confirmed != null && confirmed != pinned) {
            _confirmedStickTop[conversationId] = pinned;
          }
        }
        final nativeChanged = row.stickTop != pinned;
        if (!nativeChanged &&
            getWeight(conversationId) == cloudWeight &&
            readPinWeight(row.localExtension) == cloudWeight) {
          return false;
        }
        if (nativeChanged) {
          final result = pinned
              ? await ConversationRepo.addStickTop(conversationId)
              : await ConversationRepo.removeStickTop(conversationId);
          if (!_isCurrent(token) || !result.isSuccess) {
            return false;
          }
        }
        setWeight(conversationId, cloudWeight);
        _holdRank(conversationId);
        if (nativeChanged) {
          markConfirmedStickTop(conversationId, pinned);
        }
        if (readPinWeight(row.localExtension) != cloudWeight) {
          final ok =
              await _persistLocalWeight(conversationId, cloudWeight, token);
          if (!ok && _isCurrent(token)) {
            _logW('remote rank local write failed: $conversationId');
          }
        }
        if (!_isCurrent(token)) {
          return false;
        }
        if (notify) {
          _notifyChanged();
        }
        return true;
      } catch (error) {
        _logW('remote pin error: $error');
        return false;
      }
    });
  }

  void _resumeRemote(String conversationId) {
    if (_checks.containsKey(conversationId) ||
        _recentRanks.containsKey(conversationId) ||
        _pendingPersistWeight.containsKey(conversationId) ||
        _diskCleanupPending.contains(conversationId)) {
      return;
    }
    unawaited(_reloadLatestRemote(conversationId, _captureToken()));
  }

  Future<void> _convergeAfterVerify(
    String conversationId,
    _PinOpToken token,
    bool stickTop,
  ) async {
    if (!_isCurrent(token)) {
      return;
    }
    if (_pendingPersistWeight.containsKey(conversationId) ||
        _diskCleanupPending.contains(conversationId)) {
      return;
    }
    _awaitingRemoteAck.remove(conversationId);
    await _reloadLatestRemote(conversationId, token);
    if (!_isCurrent(token)) {
      return;
    }
    final current = await ConversationRepo.getConversation(conversationId);
    if (!_isCurrent(token) || !current.isSuccess || current.data == null) {
      return;
    }
    if (current.data!.stickTop != stickTop) {
      final remotePinned = current.data!.stickTop;
      _confirmedStickTop[conversationId] = remotePinned;
      _publish(conversationId, remotePinned);
    }
  }

  Future<void> _reloadLatestRemote(
    String conversationId,
    _PinOpToken token,
  ) async {
    if (_remoteReloadInFlight.contains(conversationId)) {
      return;
    }
    _remoteReloadInFlight.add(conversationId);
    final seq = _opSeq[conversationId] ?? 0;
    try {
      if (!_isCurrent(token)) {
        return;
      }
      final target = ChatKitUtils.getConversationTargetId(conversationId);
      final type = _conversationTypeFromId(conversationId);
      if (type == NIMConversationType.p2p) {
        final result =
            await NimCore.instance.friendService.getFriendByIds([target]);
        if (!_isCurrent(token) || !result.isSuccess) {
          return;
        }
        if (!_isCurrent(token) || (_opSeq[conversationId] ?? 0) != seq) {
          return;
        }
        for (final friend in result.data ?? const <NIMFriend>[]) {
          if (friend.accountId == target) {
            final cloudWeight = readRemotePinWeight(friend.serverExtension);
            if (cloudWeight != null) {
              await _applyRemoteWeight(
                conversationId,
                cloudWeight,
                notify: true,
                authoritative: true,
              );
            }
          }
        }
        _deferredRemote.remove(conversationId);
        return;
      }
      if (type == NIMConversationType.team ||
          type == NIMConversationType.superTeam) {
        final teamType = type == NIMConversationType.team
            ? NIMTeamType.typeNormal
            : NIMTeamType.typeSuper;
        final result =
            await NimCore.instance.teamService.getTeamMemberListByIds(
          target,
          teamType,
          [token.accountId!],
        );
        if (!_isCurrent(token) || !result.isSuccess) {
          return;
        }
        if (!_isCurrent(token) || (_opSeq[conversationId] ?? 0) != seq) {
          return;
        }
        for (final member in result.data ?? const <NIMTeamMember>[]) {
          if (member.accountId == token.accountId) {
            final cloudWeight = readRemotePinWeight(member.serverExtension);
            if (cloudWeight != null) {
              await _applyRemoteWeight(
                conversationId,
                cloudWeight,
                notify: true,
                authoritative: true,
              );
            }
          }
        }
        _deferredRemote.remove(conversationId);
      }
    } catch (error) {
      _logW('pin profile refresh failed: $error');
    } finally {
      _remoteReloadInFlight.remove(conversationId);
    }
  }

  Future<bool> _ensurePendingDurable(_PinOpToken token) async {
    if (!_isCurrent(token)) {
      return false;
    }
    final snapshot = Map<String, int>.unmodifiable(_pendingPersistWeight);
    final epoch = _pendingEpoch;
    for (var i = 0; i < 3; i++) {
      if (!_isCurrent(token) || _pendingEpoch != epoch) {
        return false;
      }
      final ok = await _savePendingSnapshot(token.accountId, snapshot);
      if (!_isCurrent(token)) {
        return false;
      }
      if (ok && _pendingEpoch == epoch) {
        return true;
      }
      if (ok && _pendingEpoch != epoch) {
        return _persistCurrentPending(token);
      }
    }
    return false;
  }

  Future<bool> _persistCurrentPending(_PinOpToken token) async {
    if (!_isCurrent(token)) {
      return false;
    }
    for (var i = 0; i < 3; i++) {
      if (!_isCurrent(token)) {
        return false;
      }
      final snapshot = Map<String, int>.from(_pendingPersistWeight);
      final epoch = _pendingEpoch;
      final ok = await _savePendingSnapshot(token.accountId, snapshot);
      if (!_isCurrent(token)) {
        return false;
      }
      if (ok && _pendingEpoch == epoch) {
        return true;
      }
    }
    return false;
  }

  void _scheduleCleanupRetry(_PinOpToken token) {
    const conversationId = '__disk_cleanup__';
    _retries.remove(conversationId)?.cancel();
    _retries[conversationId] = Timer(const Duration(milliseconds: 1200), () {
      _retries.remove(conversationId);
      if (!_isCurrent(token)) {
        return;
      }
      unawaited(flushPendingWeights());
    });
  }

  void _bumpOpSeq(String conversationId) {
    _opSeq[conversationId] = (_opSeq[conversationId] ?? 0) + 1;
  }

  void _scheduleRetry(String conversationId) {
    final token = _captureToken();
    final retryCount = (_cloudRetryCount[conversationId] ?? 0) + 1;
    _cloudRetryCount[conversationId] = retryCount;
    _retries.remove(conversationId)?.cancel();
    if (retryCount > _maxCloudRetry) {
      _logW('persist pin weight failed after retries: $conversationId');
      unawaited(_persistCurrentPending(token));
      return;
    }
    const delays = <int>[1000, 3000, 10000];
    final delayMs = delays[(retryCount - 1).clamp(0, delays.length - 1)] +
        Random().nextInt(250);
    _retries[conversationId] = Timer(Duration(milliseconds: delayMs), () {
      _retries.remove(conversationId);
      if (!_isCurrent(token) ||
          _cloudRetryCount[conversationId] != retryCount) {
        return;
      }
      final rank = _pendingPersistWeight[conversationId];
      if (rank != null) {
        unawaited(_drainWeights(token, {conversationId: rank}));
      } else if (_diskCleanupPending.contains(conversationId)) {
        unawaited(flushPendingWeights());
      }
    });
  }

  int _nextWeight() => _maxWeight() + step;

  int _maxWeight() {
    var maxWeight = 0;
    for (final weight in _weights.values) {
      if (weight > maxWeight) {
        maxWeight = weight;
      }
    }
    return maxWeight;
  }

  Future<NIMResult<List<NIMConversation>>>
      _getStickTopConversationResult() async {
    final enableCloud = await IMKitClient.enableCloudConversation;
    return enableCloud
        ? await NimCore.instance.conversationService
            .getStickTopConversationList()
        : await NimCore.instance.localConversationService
            .getStickTopConversationList();
  }

  Future<bool> _persistLocalWeight(
    String conversationId,
    int weight,
    _PinOpToken token,
  ) async {
    final conversationResult =
        await ConversationRepo.getConversation(conversationId);
    if (!_isCurrent(token)) {
      return false;
    }
    if (!conversationResult.isSuccess) {
      _logW(
          'get conversation failed before local pin write: $conversationId ${conversationResult.errorDetails}');
      return false;
    }
    final merged =
        mergePinWeight(conversationResult.data?.localExtension, weight);
    if (merged == null) {
      _logW('skip local pin write, invalid localExtension: $conversationId');
      return false;
    }
    final enableCloud = await IMKitClient.enableCloudConversation;
    if (!_isCurrent(token)) {
      return false;
    }
    final result = enableCloud
        ? await NimCore.instance.conversationService
            .updateConversationLocalExtension(conversationId, merged)
        : await NimCore.instance.localConversationService
            .updateConversationLocalExtension(conversationId, merged);
    if (!_isCurrent(token)) {
      return false;
    }
    if (!result.isSuccess) {
      _logW(
          'update localExtension failed: $conversationId ${result.errorDetails}');
      return false;
    }
    return true;
  }

  Future<bool> _persistCloudWeight(
    String conversationId,
    int weight,
    _PinOpToken token,
  ) async {
    final conversationResult =
        await ConversationRepo.getConversation(conversationId);
    if (!_isCurrent(token)) {
      return false;
    }
    final conversation = conversationResult.data;
    final type = conversation?.type ?? _conversationTypeFromId(conversationId);
    final targetId = ChatKitUtils.getConversationTargetId(conversationId);
    if (targetId.isEmpty) {
      return false;
    }
    if (type == NIMConversationType.p2p) {
      return _persistFriendWeight(targetId, weight, token);
    }
    if (type == NIMConversationType.team ||
        type == NIMConversationType.superTeam) {
      return _persistTeamMemberWeight(
        targetId,
        type == NIMConversationType.superTeam
            ? NIMTeamType.typeSuper
            : NIMTeamType.typeNormal,
        weight,
        token,
      );
    }
    return true;
  }

  Future<bool> _persistFriendWeight(
    String accountId,
    int weight,
    _PinOpToken token,
  ) async {
    final friendResult =
        await NimCore.instance.friendService.getFriendByIds([accountId]);
    if (!_isCurrent(token)) {
      return false;
    }
    if (!friendResult.isSuccess) {
      _logW(
          'get friend failed before pin write: $accountId ${friendResult.errorDetails}');
      return false;
    }
    final friends = friendResult.data ?? const <NIMFriend>[];
    if (friends.isEmpty) {
      final checkResult =
          await NimCore.instance.friendService.checkFriend([accountId]);
      if (!_isCurrent(token)) {
        return false;
      }
      if (!checkResult.isSuccess) {
        _logW(
            'check friend failed before pin write: $accountId ${checkResult.errorDetails}');
        return false;
      }
      final isFriend = checkResult.data?[accountId] == true;
      if (!isFriend) {
        return true;
      }
      _logW('friend exists but profile missing, keep pending: $accountId');
      return false;
    }
    final merged = mergePinWeight(friends.first.serverExtension, weight);
    if (merged == null) {
      _logW('skip friend pin write, invalid serverExtension: $accountId');
      return false;
    }
    if (merged.length > _friendExtensionLimit) {
      _logW('skip friend pin write, extension too long: $accountId');
      return false;
    }
    final result = await NimCore.instance.friendService.setFriendInfo(
      accountId,
      NIMFriendSetParams(serverExtension: merged),
    );
    if (!_isCurrent(token)) {
      return false;
    }
    if (!result.isSuccess) {
      _logW('setFriendInfo failed: $accountId ${result.errorDetails}');
      return false;
    }
    return true;
  }

  Future<bool> _persistTeamMemberWeight(
    String teamId,
    NIMTeamType teamType,
    int weight,
    _PinOpToken token,
  ) async {
    final myAccountId = token.accountId;
    if (myAccountId == null || myAccountId.isEmpty) {
      return false;
    }
    final memberResult = await NimCore.instance.teamService
        .getTeamMemberListByIds(teamId, teamType, [myAccountId]);
    if (!_isCurrent(token)) {
      return false;
    }
    if (!memberResult.isSuccess) {
      _logW(
          'get self team member failed before pin write: $teamId ${memberResult.errorDetails}');
      return false;
    }
    final members = memberResult.data ?? const <NIMTeamMember>[];
    if (members.isEmpty) {
      _logW('self team member missing, skip pin write: $teamId');
      return false;
    }
    final merged = mergePinWeight(members.first.serverExtension, weight);
    if (merged == null) {
      _logW('skip team pin write, invalid serverExtension: $teamId');
      return false;
    }
    final result = await NimCore.instance.teamService.updateSelfTeamMemberInfo(
      teamId,
      teamType,
      NIMUpdateSelfMemberInfoParams(serverExtension: merged),
    );
    if (!_isCurrent(token)) {
      return false;
    }
    if (!result.isSuccess) {
      _logW('updateSelfTeamMemberInfo failed: $teamId ${result.errorDetails}');
      return false;
    }
    return true;
  }

  Future<String?> _teamConversationId(
    String teamId,
    NIMTeamType teamType,
  ) async {
    if (teamType == NIMTeamType.typeSuper) {
      return (await NimCore.instance.conversationIdUtil
              .superTeamConversationId(teamId))
          .data;
    }
    return (await NimCore.instance.conversationIdUtil
            .teamConversationId(teamId))
        .data;
  }

  NIMConversationType? _conversationTypeFromId(String conversationId) {
    final parts = conversationId.split(ChatKitUtils.CONVERSATION_ID_SPLIT);
    if (parts.length != 3) {
      return null;
    }
    final typeValue = int.tryParse(parts[1]);
    if (typeValue == null) {
      return null;
    }
    for (final type in NIMConversationType.values) {
      if (type.getValue() == typeValue) {
        return type;
      }
    }
    return null;
  }

  _PinOpToken _captureToken() {
    final accountId = IMKitClient.account();
    if (accountId != null && accountId.isNotEmpty) {
      _boundAccountId ??= accountId;
    }
    return _PinOpToken(_generation, accountId);
  }

  bool _ownsConversation(String conversationId, _PinOpToken token) {
    final accountId = token.accountId;
    if (accountId == null || accountId.isEmpty) {
      return false;
    }
    final parts = conversationId.split(ChatKitUtils.CONVERSATION_ID_SPLIT);
    if (parts.length != 3) {
      return true;
    }
    return parts[0] == accountId;
  }

  Future<File?> _pendingFile(String? accountId) async {
    if (accountId == null || accountId.isEmpty) {
      return null;
    }
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/pin_pending_$accountId.json');
  }

  Future<bool> _savePendingSnapshot(
    String? accountId,
    Map<String, int> snapshot,
  ) {
    if (accountId == null || accountId.isEmpty) {
      return Future.value(false);
    }
    final previous = _diskChains[accountId] ?? Future.value();
    final next = previous.catchError((_) {}).then((_) async {
      try {
        final file = await _pendingFile(accountId);
        if (file == null) {
          return false;
        }
        if (snapshot.isEmpty) {
          if (await file.exists()) {
            await file.delete();
          }
          final bak = File('${file.path}.bak');
          if (await bak.exists()) {
            await bak.delete();
          }
          return true;
        }
        final tmp = File('${file.path}.tmp');
        final bak = File('${file.path}.bak');
        await tmp.writeAsString(jsonEncode(snapshot), flush: true);
        if (await bak.exists()) {
          await bak.delete();
        }
        if (await file.exists()) {
          await file.rename(bak.path);
        }
        try {
          await tmp.rename(file.path);
        } catch (error) {
          if (await bak.exists() && !await file.exists()) {
            await bak.rename(file.path);
          }
          rethrow;
        }
        if (await bak.exists()) {
          await bak.delete();
        }
        return true;
      } catch (error) {
        _logW('save pending pin weights failed: $error');
        return false;
      }
    });
    _diskChains[accountId] = next.then((_) {});
    return next;
  }

  Future<void> _restorePendingFromDisk(String? accountId) async {
    final token = _captureToken();
    try {
      final pendingWrite = accountId == null ? null : _diskChains[accountId];
      if (pendingWrite != null) {
        await pendingWrite;
      }
      if (!_isCurrent(token) || token.accountId != accountId) {
        return;
      }
      final file = await _pendingFile(accountId);
      if (file == null) {
        return;
      }
      if (!await file.exists()) {
        final bak = File('${file.path}.bak');
        if (await bak.exists()) {
          await bak.rename(file.path);
        } else {
          return;
        }
      }
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) {
        throw const FormatException('bad pin queue');
      }
      if (!_isCurrent(token) || token.accountId != accountId) {
        return;
      }
      decoded.forEach((key, value) {
        final conversationId = key.toString();
        final weight = value is int ? value : int.tryParse('$value');
        if (conversationId.isEmpty ||
            weight == null ||
            weight < 0 ||
            weight > rankCap ||
            !_ownsConversation(conversationId, token)) {
          return;
        }
        _pendingPersistWeight[conversationId] = weight;
        setWeight(conversationId, weight);
      });
    } catch (error) {
      if (_isCurrent(token)) {
        _diskHealthy = false;
      }
      _logW('restore pending pin weights failed: $error');
    }
  }

  bool _isCurrent(_PinOpToken token) {
    if (token.generation != _generation) {
      return false;
    }
    final currentAccount = IMKitClient.account();
    if (token.accountId == null || token.accountId!.isEmpty) {
      return false;
    }
    if (currentAccount == null ||
        currentAccount.isEmpty ||
        currentAccount != token.accountId) {
      return false;
    }
    if (_boundAccountId != null &&
        _boundAccountId!.isNotEmpty &&
        _boundAccountId != token.accountId) {
      return false;
    }
    return true;
  }

  void _notifyChanged() {
    if (!_changedController.isClosed) {
      _changedController.add(null);
    }
  }

  void _logW(String message) {
    LogUtils.instance.w(_logTag, message);
  }

  static int? readPinWeight(String? raw) {
    final map = decodeExtension(raw);
    if (map == null || !map.containsKey(pinField)) {
      return null;
    }
    return _parsePinValue(map[pinField]);
  }

  /// 只接受明确的非负整数或数字字符串。缺失、非法值和超范围值一律忽略。
  static int? readRemotePinWeight(String? raw) {
    final value = decodeExtension(raw)?[pinField];
    if (value is! int && value is! String) {
      return null;
    }
    final rank = int.tryParse(value.toString());
    if (rank == null || rank < 0 || rank > rankCap) {
      return null;
    }
    return rank;
  }

  static int? _parsePinValue(dynamic value) {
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

  static Map<String, dynamic>? decodeExtension(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map((key, value) => MapEntry(key.toString(), value));
      }
    } catch (_) {}
    return null;
  }

  /// 合并 pin 字段。解析失败时返回 null，避免覆盖原有扩展数据。
  /// 取消置顶写入 pin: 0，便于其他设备区分“从未设置”和“明确取消”。
  static String? mergePinWeight(String? raw, int weight) {
    final map = decodeExtension(raw);
    if (map == null) {
      return null;
    }
    map[pinField] = weight > 0 ? weight : 0;
    return jsonEncode(map);
  }
}

class _PinOpToken {
  const _PinOpToken(this.generation, this.accountId);

  final int generation;
  final String? accountId;
}

enum PinSave { failed, pending, saved }

class PinChange {
  const PinChange(this.generation, this.id, this.pinned);

  final int generation;
  final String id;
  final bool pinned;
}
