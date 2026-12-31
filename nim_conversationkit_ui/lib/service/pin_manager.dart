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
  final Map<String, _ConfirmedStickTop> _confirmedStickTop = {};
  final Map<String, Future<void>> _opChains = {};
  final Map<String, Future<void>> _diskChains = {};
  final Map<String, int> _cloudRetryCount = {};
  final StreamController<void> _changedController =
      StreamController<void>.broadcast();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  bool _started = false;
  int _generation = 0;
  String? _boundAccountId;
  Future<void>? _readyFuture;
  Future<void>? _calibrateFuture;
  Future<void>? _flushFuture;
  Timer? _calibrateTimer;
  Timer? _retryTimer;
  bool _calibrateFriends = false;
  bool _calibrateTeams = false;

  Stream<void> get onChanged => _changedController.stream;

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
    _confirmedStickTop.clear();
    _opChains.clear();
    _cloudRetryCount.clear();
    _readyFuture = null;
    _calibrateFuture = null;
    _flushFuture = null;
    _calibrateFriends = false;
    _calibrateTeams = false;
    _calibrateTimer?.cancel();
    _retryTimer?.cancel();
    if (accountId != null && accountId.isNotEmpty) {
      unawaited(_savePendingSnapshot(accountId, snapshot));
    }
    _notifyChanged();
  }

  void markConfirmedStickTop(String conversationId, bool stickTop) {
    _confirmedStickTop[conversationId] = _ConfirmedStickTop(
      stickTop,
      DateTime.now().add(const Duration(seconds: 4)),
    );
  }

  /// 若回调里的 stickTop 与刚确认的本地状态冲突，先保住本地结果并返回 true。
  /// 确认窗口内即使读到一致值也不立刻解除，避免随后旧快照把状态改回去。
  bool applyConfirmedStickTop(NIMConversation conversation) {
    final confirmed = _confirmedStickTop[conversation.conversationId];
    if (confirmed == null) {
      return false;
    }
    if (DateTime.now().isAfter(confirmed.until)) {
      _confirmedStickTop.remove(conversation.conversationId);
      return false;
    }
    if (conversation.stickTop == confirmed.stickTop) {
      return false;
    }
    conversation.stickTop = confirmed.stickTop;
    return true;
  }

  /// 从会话对象恢复权重。列表查询和会话变更时调用，不额外访问好友/群成员。
  void hydrateConversation(NIMConversation conversation) {
    final conversationId = conversation.conversationId;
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
  Future<bool> reorderPinned(List<String> conversationIdsInDisplayOrder) async {
    if (conversationIdsInDisplayOrder.isEmpty) {
      return true;
    }
    final token = _captureToken();
    await ensureReady();
    if (!_isCurrent(token)) {
      return false;
    }
    final nextWeights = buildReorderWeights(conversationIdsInDisplayOrder);
    if (nextWeights == null) {
      return false;
    }
    final changedIds = <String>[];
    nextWeights.forEach((conversationId, nextWeight) {
      if (getWeight(conversationId) != nextWeight) {
        changedIds.add(conversationId);
        setWeight(conversationId, nextWeight);
        _pendingPersistWeight[conversationId] = nextWeight;
      }
    });
    if (changedIds.isEmpty) {
      return true;
    }
    await _savePendingToDisk(token.accountId);
    _notifyChanged();

    const concurrency = 4;
    var localFailed = false;
    for (var i = 0; i < changedIds.length; i += concurrency) {
      if (!_isCurrent(token)) {
        return false;
      }
      final end = (i + concurrency < changedIds.length)
          ? i + concurrency
          : changedIds.length;
      final chunk = changedIds.sublist(i, end);
      await Future.wait(chunk.map((conversationId) {
        return _enqueueOp(conversationId, () async {
          if (!_isCurrent(token)) {
            return;
          }
          final nextWeight = nextWeights[conversationId]!;
          final localOk =
              await _persistLocalWeight(conversationId, nextWeight, token);
          if (!_isCurrent(token)) {
            return;
          }
          if (!localOk) {
            localFailed = true;
          }
          final cloudOk =
              await _persistCloudWeight(conversationId, nextWeight, token);
          if (localOk && cloudOk) {
            _pendingPersistWeight.remove(conversationId);
            _cloudRetryCount.remove(conversationId);
          } else {
            _scheduleRetry(conversationId);
          }
        });
      }));
    }
    await _savePendingToDisk(token.accountId);
    return !localFailed && _isCurrent(token);
  }

  Map<String, int>? buildReorderWeights(List<String> orderedIds) {
    if (orderedIds.isEmpty) {
      return <String, int>{};
    }
    final current = <int>[
      for (final id in orderedIds) getWeight(id),
    ];
    final needsFullRewrite = current.any((weight) => weight <= 0) ||
        current.toSet().length != current.length;
    if (!needsFullRewrite) {
      var unchanged = true;
      for (var i = 0; i < orderedIds.length - 1; i++) {
        if (current[i] <= current[i + 1]) {
          unchanged = false;
          break;
        }
      }
      if (unchanged) {
        return {
          for (var i = 0; i < orderedIds.length; i++) orderedIds[i]: current[i],
        };
      }

      final movedId = _findSingleMovedId(orderedIds);
      if (movedId != null) {
        final index = orderedIds.indexOf(movedId);
        final above = index == 0 ? null : getWeight(orderedIds[index - 1]);
        final below = index == orderedIds.length - 1
            ? null
            : getWeight(orderedIds[index + 1]);
        final ranked = rankBetween(above, below);
        if (ranked != null) {
          return {
            for (final id in orderedIds)
              id: id == movedId ? ranked : getWeight(id),
          };
        }
      }
    }

    final assigned = <String, int>{};
    var cursor = (orderedIds.length + 1) * step;
    for (final id in orderedIds) {
      assigned[id] = cursor;
      cursor -= step;
    }
    return assigned;
  }

  String? _findSingleMovedId(List<String> orderedIds) {
    final currentOrder = List<String>.from(orderedIds)
      ..sort((a, b) => getWeight(b).compareTo(getWeight(a)));
    String? moved;
    var matches = 0;
    for (final id in orderedIds) {
      final withoutMoved = List<String>.from(orderedIds)..remove(id);
      final withoutCurrent = List<String>.from(currentOrder)..remove(id);
      if (withoutMoved.join(',') == withoutCurrent.join(',')) {
        moved ??= id;
        matches++;
      }
    }
    if (matches == 1 || matches == 2) {
      return moved;
    }
    return null;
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
    if (!_isCurrent(token) || !_ownsConversation(conversationId, token)) {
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
    _pendingPersistWeight[conversationId] = next;
    _cloudRetryCount[conversationId] = 0;
    await _savePendingToDisk(token.accountId);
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
    if (!_isCurrent(token) || !_ownsConversation(conversationId, token)) {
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
    _pendingPersistWeight[conversationId] = 0;
    _cloudRetryCount[conversationId] = 0;
    await _savePendingToDisk(token.accountId);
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
      _pendingPersistWeight.remove(conversationId);
      _cloudRetryCount.remove(conversationId);
      await _savePendingToDisk(token.accountId);
      return;
    }
    _scheduleRetry(conversationId);
  }

  Future<void> _flushPendingWeightsInternal() async {
    final token = _captureToken();
    if (!_isCurrent(token) || _pendingPersistWeight.isEmpty) {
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
        final cloudOk =
            await _persistCloudWeight(entry.key, entry.value, token);
        if (!_isCurrent(token)) {
          return;
        }
        if (_pendingPersistWeight[entry.key] != entry.value) {
          return;
        }
        if (localOk && cloudOk) {
          _pendingPersistWeight.remove(entry.key);
          _cloudRetryCount.remove(entry.key);
        } else {
          _logW('flush pending pin weight failed: ${entry.key}');
          _scheduleRetry(entry.key);
        }
      });
    }
    if (_isCurrent(token)) {
      await _savePendingToDisk(token.accountId);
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
          changed = await _applyFriendWeight(friend, notify: false) || changed;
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
              notify: false,
            ) ||
            changed;
      }
    }
    return changed;
  }

  Future<bool> _applyFriendWeight(
    NIMFriend friend, {
    bool notify = true,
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
    return _applyRemoteWeight(conversationId, cloudWeight, notify: notify);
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
      changed = await _applyTeamMemberWeight(member, notify: false) || changed;
    }
    if (changed) {
      _notifyChanged();
    }
  }

  Future<bool> _applyTeamMemberWeight(
    NIMTeamMember member, {
    String? conversationId,
    bool notify = true,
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
    return _applyRemoteWeight(
      resolvedConversationId,
      cloudWeight,
      notify: notify,
    );
  }

  Future<bool> _applyRemoteWeight(
    String conversationId,
    int cloudWeight, {
    required bool notify,
  }) async {
    final token = _captureToken();
    if (!_isCurrent(token)) {
      return false;
    }
    if (_pendingPersistWeight.containsKey(conversationId)) {
      return false;
    }
    final current = getWeight(conversationId);
    if (cloudWeight <= 0) {
      if (current == 0) {
        return false;
      }
      setWeight(conversationId, 0);
      await _persistLocalWeight(conversationId, 0, token);
      if (!_isCurrent(token)) {
        return false;
      }
      if (notify) {
        _notifyChanged();
      }
      return true;
    }
    if (current == cloudWeight) {
      return false;
    }
    setWeight(conversationId, cloudWeight);
    await _persistLocalWeight(conversationId, cloudWeight, token);
    if (!_isCurrent(token)) {
      return false;
    }
    if (notify) {
      _notifyChanged();
    }
    return true;
  }

  void _scheduleRetry(String conversationId) {
    final retryCount = (_cloudRetryCount[conversationId] ?? 0) + 1;
    _cloudRetryCount[conversationId] = retryCount;
    if (retryCount > _maxCloudRetry) {
      _logW('persist pin weight failed after retries: $conversationId');
      unawaited(_savePendingToDisk(_boundAccountId));
      _retryTimer?.cancel();
      _retryTimer = Timer(const Duration(seconds: 15), () {
        unawaited(flushPendingWeights());
      });
      return;
    }
    const delays = <int>[1000, 3000, 10000];
    final delayMs = delays[(retryCount - 1).clamp(0, delays.length - 1)] +
        Random().nextInt(250);
    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(milliseconds: delayMs), () {
      unawaited(flushPendingWeights());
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

  Future<void> _savePendingToDisk(String? accountId) {
    return _savePendingSnapshot(
      accountId,
      Map<String, int>.from(_pendingPersistWeight),
    );
  }

  Future<void> _savePendingSnapshot(
    String? accountId,
    Map<String, int> snapshot,
  ) {
    if (accountId == null || accountId.isEmpty) {
      return Future.value();
    }
    final previous = _diskChains[accountId] ?? Future.value();
    final next = previous.catchError((_) {}).then((_) async {
      try {
        final file = await _pendingFile(accountId);
        if (file == null) {
          return;
        }
        if (snapshot.isEmpty) {
          if (await file.exists()) {
            await file.delete();
          }
          return;
        }
        final tmp = File('${file.path}.tmp');
        await tmp.writeAsString(jsonEncode(snapshot), flush: true);
        if (await file.exists()) {
          await file.delete();
        }
        await tmp.rename(file.path);
      } catch (error) {
        _logW('save pending pin weights failed: $error');
      }
    });
    _diskChains[accountId] = next;
    return next;
  }

  Future<void> _restorePendingFromDisk(String? accountId) async {
    final token = _captureToken();
    try {
      final file = await _pendingFile(accountId);
      if (file == null || !await file.exists()) {
        return;
      }
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) {
        return;
      }
      if (!_isCurrent(token) || token.accountId != accountId) {
        return;
      }
      decoded.forEach((key, value) {
        final conversationId = key.toString();
        final weight = value is int ? value : int.tryParse('$value');
        if (conversationId.isEmpty ||
            weight == null ||
            !_ownsConversation(conversationId, token)) {
          return;
        }
        _pendingPersistWeight[conversationId] = weight;
        setWeight(conversationId, weight);
      });
    } catch (error) {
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

  /// 云端明确资料更新：合法 JSON 但没有 pin 时视为 0，兼容旧版本删除字段。
  /// 空字段或解析失败返回 null，避免误清本地权重。
  static int? readRemotePinWeight(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final map = decodeExtension(raw);
    if (map == null) {
      return null;
    }
    if (!map.containsKey(pinField)) {
      return 0;
    }
    return _parsePinValue(map[pinField]) ?? 0;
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

class _ConfirmedStickTop {
  const _ConfirmedStickTop(this.stickTop, this.until);

  final bool stickTop;
  final DateTime until;
}
