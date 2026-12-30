import 'dart:async';
import 'dart:convert';

import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/extension.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/repo/conversation_repo.dart';
import 'package:nim_core_v2/nim_core.dart';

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

  final Map<String, int> _weights = {};
  final StreamController<void> _changedController =
      StreamController<void>.broadcast();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  bool _started = false;
  Future<void>? _readyFuture;
  Future<void>? _calibrateFuture;

  Stream<void> get onChanged => _changedController.stream;

  int getWeight(String conversationId) => _weights[conversationId] ?? 0;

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
    _weights.clear();
    _readyFuture = null;
    _calibrateFuture = null;
    _notifyChanged();
  }

  /// 从会话对象恢复权重。列表查询和会话变更时调用，不额外访问好友/群成员。
  void hydrateConversation(NIMConversation conversation) {
    final conversationId = conversation.conversationId;
    if (!conversation.stickTop) {
      _weights.remove(conversationId);
      return;
    }
    final localWeight = readPinWeight(conversation.localExtension);
    if (localWeight != null && localWeight > 0) {
      _weights[conversationId] = localWeight;
    }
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
    return _readyFuture ??= _ensureReadyInternal();
  }

  Future<NIMResult<void>> pin(String conversationId) async {
    if (conversationId.isEmpty) {
      return NIMResult.failure(message: 'conversationId is empty');
    }
    await ensureReady();
    final previousWeight = getWeight(conversationId);
    final next = _nextWeight();
    setWeight(conversationId, next);
    _notifyChanged();

    final stickResult = await ConversationRepo.addStickTop(conversationId);
    if (!stickResult.isSuccess) {
      setWeight(conversationId, previousWeight);
      _notifyChanged();
      return stickResult;
    }

    await _persistLocalWeight(conversationId, next);
    unawaited(_persistCloudWeight(conversationId, next));
    return stickResult;
  }

  Future<NIMResult<void>> unpin(String conversationId) async {
    if (conversationId.isEmpty) {
      return NIMResult.failure(message: 'conversationId is empty');
    }
    await ensureReady();
    final previousWeight = getWeight(conversationId);
    setWeight(conversationId, 0);
    _notifyChanged();

    final stickResult = await ConversationRepo.removeStickTop(conversationId);
    if (!stickResult.isSuccess) {
      setWeight(conversationId, previousWeight);
      _notifyChanged();
      return stickResult;
    }

    await _persistLocalWeight(conversationId, 0);
    unawaited(_persistCloudWeight(conversationId, 0));
    return stickResult;
  }

  /// 按当前展示顺序重写置顶权重，index 0 权重最大。
  Future<void> reorderPinned(List<String> conversationIdsInDisplayOrder) async {
    if (conversationIdsInDisplayOrder.isEmpty) {
      return;
    }
    await ensureReady();
    var weight = conversationIdsInDisplayOrder.length * step;
    for (final conversationId in conversationIdsInDisplayOrder) {
      setWeight(conversationId, weight);
      await _persistLocalWeight(conversationId, weight);
      unawaited(_persistCloudWeight(conversationId, weight));
      weight -= step;
    }
    _notifyChanged();
  }

  Future<void> calibrateFromCloud() {
    start();
    return _calibrateFuture ??= _calibrateFromCloudInternal().whenComplete(() {
      _calibrateFuture = null;
    });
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

  Future<void> _ensureReadyInternal() async {
    final stickTopList = await _getStickTopConversationList();
    hydrateConversations(stickTopList);
    final migrated = await _migrateMissingWeights(stickTopList);
    if (migrated) {
      _notifyChanged();
    }
  }

  Future<void> _calibrateFromCloudInternal() async {
    await ensureReady();
    final stickTopList = await _getStickTopConversationList();
    if (stickTopList.isEmpty) {
      return;
    }

    var changed = false;
    final p2pIds = <String>[];
    final teamConversations = <NIMConversation>[];
    for (final conversation in stickTopList) {
      hydrateConversation(conversation);
      if (conversation.type == NIMConversationType.p2p) {
        p2pIds.add(
            ChatKitUtils.getConversationTargetId(conversation.conversationId));
      } else if (conversation.type == NIMConversationType.team ||
          conversation.type == NIMConversationType.superTeam) {
        teamConversations.add(conversation);
      }
    }

    if (p2pIds.isNotEmpty) {
      final friendResult =
          await NimCore.instance.friendService.getFriendByIds(p2pIds);
      final friends = friendResult.data ?? const <NIMFriend>[];
      for (final friend in friends) {
        changed = await _applyFriendWeight(friend, notify: false) || changed;
      }
    }

    final myAccountId = IMKitClient.account();
    if (myAccountId != null && myAccountId.isNotEmpty) {
      for (final conversation in teamConversations) {
        final teamId =
            ChatKitUtils.getConversationTargetId(conversation.conversationId);
        final teamType = conversation.type == NIMConversationType.superTeam
            ? NIMTeamType.typeSuper
            : NIMTeamType.typeNormal;
        final memberResult = await NimCore.instance.teamService
            .getTeamMemberListByIds(teamId, teamType, [myAccountId]);
        final members = memberResult.data ?? const <NIMTeamMember>[];
        if (members.isEmpty) {
          continue;
        }
        changed = await _applyTeamMemberWeight(
              members.first,
              conversationId: conversation.conversationId,
              notify: false,
            ) ||
            changed;
      }
    }

    changed = await _migrateMissingWeights(stickTopList) || changed;
    if (changed) {
      _notifyChanged();
    }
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
    final cloudWeight = readPinWeight(friend.serverExtension);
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
    final cloudWeight = readPinWeight(member.serverExtension);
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
    final current = getWeight(conversationId);
    if (cloudWeight <= 0) {
      if (current == 0) {
        return false;
      }
      setWeight(conversationId, 0);
      await _persistLocalWeight(conversationId, 0);
      if (notify) {
        _notifyChanged();
      }
      return true;
    }
    if (current == cloudWeight) {
      return false;
    }
    setWeight(conversationId, cloudWeight);
    await _persistLocalWeight(conversationId, cloudWeight);
    if (notify) {
      _notifyChanged();
    }
    return true;
  }

  Future<bool> _migrateMissingWeights(
    List<NIMConversation> stickTopList,
  ) async {
    final missing = stickTopList
        .where((conversation) =>
            conversation.stickTop &&
            getWeight(conversation.conversationId) <= 0)
        .toList();
    if (missing.isEmpty) {
      return false;
    }

    missing.sort((a, b) {
      final targetCompare =
          ChatKitUtils.getConversationTargetId(a.conversationId).compareTo(
              ChatKitUtils.getConversationTargetId(b.conversationId));
      if (targetCompare != 0) {
        return targetCompare;
      }
      return a.conversationId.compareTo(b.conversationId);
    });

    var weight = _maxWeight();
    // 没有权重的老置顶会话按原 targetId 顺序接在已有权重后面，避免升级后顺序突变。
    for (final conversation in missing.reversed) {
      weight += step;
      setWeight(conversation.conversationId, weight);
      await _persistLocalWeight(conversation.conversationId, weight);
    }
    return true;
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

  Future<List<NIMConversation>> _getStickTopConversationList() async {
    final enableCloud = await IMKitClient.enableCloudConversation;
    final result = enableCloud
        ? await NimCore.instance.conversationService
            .getStickTopConversationList()
        : await NimCore.instance.localConversationService
            .getStickTopConversationList();
    return result.data ?? const <NIMConversation>[];
  }

  Future<void> _persistLocalWeight(String conversationId, int weight) async {
    final current =
        (await ConversationRepo.getConversation(conversationId)).data;
    final merged = mergePinWeight(current?.localExtension, weight);
    final enableCloud = await IMKitClient.enableCloudConversation;
    if (enableCloud) {
      await NimCore.instance.conversationService
          .updateConversationLocalExtension(conversationId, merged);
    } else {
      await NimCore.instance.localConversationService
          .updateConversationLocalExtension(conversationId, merged);
    }
  }

  Future<void> _persistCloudWeight(String conversationId, int weight) async {
    final conversation =
        (await ConversationRepo.getConversation(conversationId)).data;
    final type = conversation?.type ?? _conversationTypeFromId(conversationId);
    final targetId = ChatKitUtils.getConversationTargetId(conversationId);
    if (targetId.isEmpty) {
      return;
    }
    if (type == NIMConversationType.p2p) {
      await _persistFriendWeight(targetId, weight);
      return;
    }
    if (type == NIMConversationType.team ||
        type == NIMConversationType.superTeam) {
      await _persistTeamMemberWeight(
        targetId,
        type == NIMConversationType.superTeam
            ? NIMTeamType.typeSuper
            : NIMTeamType.typeNormal,
        weight,
      );
    }
  }

  Future<void> _persistFriendWeight(String accountId, int weight) async {
    final friendResult =
        await NimCore.instance.friendService.getFriendByIds([accountId]);
    final friends = friendResult.data ?? const <NIMFriend>[];
    if (friends.isEmpty) {
      return;
    }
    final merged = mergePinWeight(friends.first.serverExtension, weight);
    if (merged.length > _friendExtensionLimit) {
      return;
    }
    await NimCore.instance.friendService.setFriendInfo(
      accountId,
      NIMFriendSetParams(serverExtension: merged),
    );
  }

  Future<void> _persistTeamMemberWeight(
    String teamId,
    NIMTeamType teamType,
    int weight,
  ) async {
    final myAccountId = IMKitClient.account();
    if (myAccountId == null || myAccountId.isEmpty) {
      return;
    }
    final memberResult = await NimCore.instance.teamService
        .getTeamMemberListByIds(teamId, teamType, [myAccountId]);
    final members = memberResult.data ?? const <NIMTeamMember>[];
    final currentExtension =
        members.isEmpty ? null : members.first.serverExtension;
    final merged = mergePinWeight(currentExtension, weight);
    await NimCore.instance.teamService.updateSelfTeamMemberInfo(
      teamId,
      teamType,
      NIMUpdateSelfMemberInfoParams(serverExtension: merged),
    );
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

  void _notifyChanged() {
    if (!_changedController.isClosed) {
      _changedController.add(null);
    }
  }

  static int? readPinWeight(String? raw) {
    final map = decodeExtension(raw);
    if (map == null || !map.containsKey(pinField)) {
      return null;
    }
    final value = map[pinField];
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

  static String mergePinWeight(String? raw, int weight) {
    final map = decodeExtension(raw) ?? <String, dynamic>{};
    if (weight <= 0) {
      map.remove(pinField);
    } else {
      map[pinField] = weight;
    }
    return jsonEncode(map);
  }
}
