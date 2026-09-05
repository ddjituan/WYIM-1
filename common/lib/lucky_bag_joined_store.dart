import 'package:shared_preferences/shared_preferences.dart';

/// 本地缓存已参与过的福袋 id（按账号隔离）。
class LuckyBagJoinedStore {
  LuckyBagJoinedStore._();

  static final LuckyBagJoinedStore instance = LuckyBagJoinedStore._();

  static const String _joinedKeyPrefix = 'lucky_bag_joined_v1';
  static const String _resultShownKeyPrefix = 'lucky_bag_result_shown_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _ensurePrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  String _joinedStorageKey(String accountId) => '$_joinedKeyPrefix:$accountId';

  String _resultShownStorageKey(String accountId) =>
      '$_resultShownKeyPrefix:$accountId';

  Future<Set<String>> loadJoinedIds(String accountId) async {
    if (accountId.isEmpty) {
      return <String>{};
    }
    final prefs = await _ensurePrefs();
    final raw = prefs.getStringList(_joinedStorageKey(accountId));
    if (raw == null || raw.isEmpty) {
      return <String>{};
    }
    return raw.toSet();
  }

  Future<bool> hasJoined(String accountId, String luckyBagId) async {
    if (accountId.isEmpty || luckyBagId.isEmpty) {
      return false;
    }
    final ids = await loadJoinedIds(accountId);
    return ids.contains(luckyBagId);
  }

  Future<void> markJoined(String accountId, String luckyBagId) async {
    if (accountId.isEmpty || luckyBagId.isEmpty) {
      return;
    }
    final prefs = await _ensurePrefs();
    final key = _joinedStorageKey(accountId);
    final ids = prefs.getStringList(key)?.toSet() ?? <String>{};
    if (ids.add(luckyBagId)) {
      await prefs.setStringList(key, ids.toList());
    }
  }

  Future<Set<String>> loadResultShownIds(String accountId) async {
    if (accountId.isEmpty) {
      return <String>{};
    }
    final prefs = await _ensurePrefs();
    final raw = prefs.getStringList(_resultShownStorageKey(accountId));
    if (raw == null || raw.isEmpty) {
      return <String>{};
    }
    return raw.toSet();
  }

  Future<bool> hasResultShown(String accountId, String luckyBagId) async {
    if (accountId.isEmpty || luckyBagId.isEmpty) {
      return false;
    }
    final ids = await loadResultShownIds(accountId);
    return ids.contains(luckyBagId);
  }

  Future<void> markResultShown(String accountId, String luckyBagId) async {
    if (accountId.isEmpty || luckyBagId.isEmpty) {
      return;
    }
    final prefs = await _ensurePrefs();
    final key = _resultShownStorageKey(accountId);
    final ids = prefs.getStringList(key)?.toSet() ?? <String>{};
    if (ids.add(luckyBagId)) {
      await prefs.setStringList(key, ids.toList());
    }
  }
}
