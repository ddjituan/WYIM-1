import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:laicai_chat/src/mine/switch_account/quick_account_model.dart';
import 'package:laicai_chat/src/mine/switch_account/quick_account_storage.dart';

class QuickAccountStore extends ChangeNotifier {
  QuickAccountStore() {
    _subscription = QuickAccountStorage.watchSnapshots().listen(
      _handleSnapshot,
    );
  }

  List<QuickAccount> _accounts = const [];
  List<QuickAccountGroup> _groups = const [];
  bool _initialized = false;
  StreamSubscription<QuickAccountSnapshot>? _subscription;

  List<QuickAccount> get accounts => _accounts;
  List<QuickAccountGroup> get groups => _groups;
  bool get isReady => _initialized;

  Future<void> refresh() async {
    final snapshot = QuickAccountSnapshot(
      accounts: await QuickAccountStorage.loadAccounts(),
      groups: await QuickAccountStorage.loadGroups(),
    );
    _handleSnapshot(snapshot);
  }

  void _handleSnapshot(QuickAccountSnapshot snapshot) {
    _accounts = snapshot.accounts;
    _groups = snapshot.groups;
    _initialized = true;
    notifyListeners();
  }

  Future<void> deleteAccount(String account) {
    return QuickAccountStorage.removeAccount(account);
  }

  Future<void> setRemark(String account, String? remark) {
    return QuickAccountStorage.setAccountRemark(account, remark);
  }

  Future<void> addGroup(String name) {
    return QuickAccountStorage.addGroup(name);
  }

  Future<void> renameGroup(String groupId, String name) {
    return QuickAccountStorage.renameGroup(groupId, name);
  }

  Future<void> removeGroup(String groupId) {
    return QuickAccountStorage.removeGroup(groupId);
  }

  Future<void> moveAccount({
    required String account,
    required String? targetGroupId,
    String? beforeAccount,
  }) async {
    if (_accounts.isEmpty) {
      return;
    }
    final list = List<QuickAccount>.from(_accounts);
    final movingIndex =
        list.indexWhere((element) => element.account == account);
    if (movingIndex == -1) {
      return;
    }
    int insertIndex;
    if (beforeAccount != null) {
      insertIndex = list.indexWhere((e) => e.account == beforeAccount);
      if (insertIndex == -1) {
        insertIndex = _sectionEndIndex(list, targetGroupId);
      }
    } else {
      insertIndex = _sectionEndIndex(list, targetGroupId);
    }
    if (insertIndex > movingIndex) {
      insertIndex -= 1;
    }
    if (insertIndex < 0) {
      insertIndex = 0;
    }
    await QuickAccountStorage.placeAccount(
      account,
      groupId: targetGroupId,
      insertIndex: insertIndex,
    );
  }

  Future<void> waitForAccount(
    String account, {
    Duration timeout = const Duration(seconds: 2),
  }) async {
    if (_accounts.any((element) => element.account == account)) {
      return;
    }
    final completer = Completer<void>();
    late VoidCallback listener;
    Timer? timer;
    listener = () {
      if (_accounts.any((element) => element.account == account)) {
        removeListener(listener);
        if (!completer.isCompleted) {
          completer.complete();
        }
      }
    };
    addListener(listener);
    timer = Timer(timeout, () {
      removeListener(listener);
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    await completer.future;
    timer.cancel();
  }

  int _sectionEndIndex(List<QuickAccount> list, String? groupId) {
    int lastIndex = -1;
    for (var i = 0; i < list.length; i++) {
      if (list[i].groupId == groupId) {
        lastIndex = i;
      }
    }
    if (lastIndex != -1) {
      return lastIndex + 1;
    }
    if (groupId == null) {
      final firstGrouped =
          list.indexWhere((element) => element.groupId != null);
      return firstGrouped == -1 ? list.length : firstGrouped;
    }
    final order = groups.indexWhere((element) => element.id == groupId);
    if (order == -1) {
      return list.length;
    }
    for (var i = order + 1; i < groups.length; i++) {
      final nextId = groups[i].id;
      final idx = list.indexWhere((element) => element.groupId == nextId);
      if (idx != -1) {
        return idx;
      }
    }
    return list.length;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
