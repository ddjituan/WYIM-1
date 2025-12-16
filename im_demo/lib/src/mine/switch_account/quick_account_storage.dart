import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'quick_account_model.dart';

class QuickAccountStorage {
  static const String _accountsKey = 'im_demo_quick_account_list';
  static const String _groupsKey = 'im_demo_quick_account_groups';
  static const int maxAccounts = 5;
  static final StreamController<QuickAccountSnapshot> _snapshotController =
      StreamController<QuickAccountSnapshot>.broadcast();

  static Future<List<QuickAccount>> loadAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((e) {
              if (e is Map) {
                return QuickAccount.fromJson(
                  Map<String, dynamic>.from(e),
                );
              }
              return null;
            })
            .whereType<QuickAccount>()
            .toList();
      }
    } catch (_) {
      // ignore corrupt cache
    }
    return [];
  }

  static Future<List<QuickAccountGroup>> loadGroups() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_groupsKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final groups = decoded
            .map((e) {
              if (e is Map) {
                return QuickAccountGroup.fromJson(
                  Map<String, dynamic>.from(e),
                );
              }
              return null;
            })
            .whereType<QuickAccountGroup>()
            .toList();
        groups.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        return groups;
      }
    } catch (_) {
      // ignore corrupt cache
    }
    return [];
  }

  static Future<void> _persist(List<QuickAccount> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(accounts.map((e) => e.toJson()).toList());
    await prefs.setString(_accountsKey, payload);
    _scheduleSnapshot();
  }

  static Future<void> _persistGroups(List<QuickAccountGroup> groups) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(groups.map((e) => e.toJson()).toList());
    await prefs.setString(_groupsKey, payload);
    _scheduleSnapshot();
  }

  static Future<List<QuickAccount>> upsertAccount(
    QuickAccount account, {
    bool moveToTop = true,
  }) async {
    final accounts = await loadAccounts();
    final existingIndex =
        accounts.indexWhere((element) => element.account == account.account);
    if (existingIndex != -1) {
      accounts.removeAt(existingIndex);
    }
    var insertIndex = 0;
    if (!moveToTop && existingIndex != -1) {
      insertIndex = existingIndex;
      if (insertIndex > accounts.length) {
        insertIndex = accounts.length;
      }
    }
    accounts.insert(insertIndex, account);
    if (accounts.length > maxAccounts) {
      accounts.removeRange(maxAccounts, accounts.length);
    }
    await _persist(accounts);
    return accounts;
  }

  static Future<List<QuickAccount>> removeAccount(String account) async {
    final accounts = await loadAccounts();
    accounts.removeWhere((element) => element.account == account);
    await _persist(accounts);
    return accounts;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accountsKey);
    await prefs.remove(_groupsKey);
    _scheduleSnapshot();
  }

  static Future<List<QuickAccount>> setAccountRemark(
    String account,
    String? remark,
  ) async {
    final accounts = await loadAccounts();
    final index = accounts.indexWhere((element) => element.account == account);
    if (index == -1) {
      return accounts;
    }
    final sanitized = remark?.trim();
    accounts[index] = accounts[index].copyWith(
      remark: sanitized,
      clearRemark: sanitized == null,
    );
    await _persist(accounts);
    return accounts;
  }

  static Future<List<QuickAccount>> setAccountGroup(
    String account,
    String? groupId,
  ) async {
    final accounts = await loadAccounts();
    final index = accounts.indexWhere((element) => element.account == account);
    if (index == -1) {
      return accounts;
    }
    accounts[index] = accounts[index].copyWith(
      groupId: groupId,
      clearGroupId: groupId == null,
    );
    await _persist(accounts);
    return accounts;
  }

  static Future<List<QuickAccount>> placeAccount(
    String account, {
    String? groupId,
    int? insertIndex,
  }) async {
    final accounts = await loadAccounts();
    final oldIndex =
        accounts.indexWhere((element) => element.account == account);
    if (oldIndex == -1) {
      return accounts;
    }
    var item = accounts.removeAt(oldIndex);
    item = item.copyWith(
      groupId: groupId,
      clearGroupId: groupId == null,
    );
    final targetIndex =
        insertIndex == null ? 0 : insertIndex.clamp(0, accounts.length).toInt();
    accounts.insert(targetIndex, item);
    await _persist(accounts);
    return accounts;
  }

  static Future<List<QuickAccountGroup>> addGroup(String name) async {
    final groups = await loadGroups();
    final nextOrder = groups.isEmpty
        ? 0
        : groups.map((e) => e.sortOrder).reduce((a, b) => a > b ? a : b) + 1;
    final newGroup = QuickAccountGroup(
      id: _generateGroupId(),
      name: name.trim(),
      sortOrder: nextOrder,
    );
    groups.add(newGroup);
    await _persistGroups(groups);
    return groups;
  }

  static Future<List<QuickAccountGroup>> renameGroup(
    String groupId,
    String name,
  ) async {
    final groups = await loadGroups();
    final index = groups.indexWhere((element) => element.id == groupId);
    if (index == -1) {
      return groups;
    }
    groups[index] = groups[index].copyWith(name: name.trim());
    await _persistGroups(groups);
    return groups;
  }

  static Future<List<QuickAccountGroup>> reorderGroups(
    List<String> orderedIds,
  ) async {
    final groups = await loadGroups();
    final idToGroup = {for (final g in groups) g.id: g};
    final reordered = <QuickAccountGroup>[];
    for (var i = 0; i < orderedIds.length; i++) {
      final group = idToGroup[orderedIds[i]];
      if (group != null) {
        reordered.add(group.copyWith(sortOrder: i));
      }
    }
    for (final group in groups) {
      if (!orderedIds.contains(group.id)) {
        reordered.add(group.copyWith(sortOrder: reordered.length));
      }
    }
    await _persistGroups(reordered);
    return reordered;
  }

  static Future<void> removeGroup(String groupId) async {
    final groups = await loadGroups();
    groups.removeWhere((element) => element.id == groupId);
    await _persistGroups(groups);
    final accounts = await loadAccounts();
    var changed = false;
    for (var i = 0; i < accounts.length; i++) {
      if (accounts[i].groupId == groupId) {
        accounts[i] = accounts[i].copyWith(
          groupId: null,
          clearGroupId: true,
        );
        changed = true;
      }
    }
    if (changed) {
      await _persist(accounts);
    }
  }

  static void _scheduleSnapshot() {
    if (_snapshotController.isClosed) {
      return;
    }
    unawaited(_emitSnapshot());
  }

  static Future<void> _emitSnapshot() async {
    if (_snapshotController.isClosed) {
      return;
    }
    try {
      _snapshotController.add(await _buildSnapshot());
    } catch (_) {
      // ignore
    }
  }

  static Stream<QuickAccountSnapshot> watchSnapshots() async* {
    yield await _buildSnapshot();
    yield* _snapshotController.stream;
  }

  static Future<QuickAccountSnapshot> _buildSnapshot() async {
    final accounts = await loadAccounts();
    final groups = await loadGroups();
    return QuickAccountSnapshot(accounts: accounts, groups: groups);
  }

  static String _generateGroupId() {
    return DateTime.now().millisecondsSinceEpoch.toString();
  }
}
