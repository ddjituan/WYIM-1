import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kQuickReplyImagePrefix = '[image]';

class QuickReplyEntry {
  QuickReplyEntry({
    required this.id,
    required this.title,
    required this.contents,
  });

  factory QuickReplyEntry.create(
      {required String title, required List<String> contents}) {
    return QuickReplyEntry(
      id: DateTime.now().microsecondsSinceEpoch,
      title: title,
      contents: List<String>.from(contents),
    );
  }

  factory QuickReplyEntry.fromJson(Map<String, dynamic> json) {
    final dynamic rawContents = json['contents'];
    final List<String> parsedContents = rawContents is List
        ? rawContents.map((e) => (e ?? '').toString()).toList(growable: false)
        : const <String>[];
    return QuickReplyEntry(
      id: json['id'] is int
          ? json['id'] as int
          : DateTime.now().microsecondsSinceEpoch,
      title: (json['title'] ?? '').toString(),
      contents: parsedContents,
    );
  }

  final int id;
  final String title;
  final List<String> contents;

  QuickReplyEntry copyWith({String? title, List<String>? contents}) {
    return QuickReplyEntry(
      id: id,
      title: title ?? this.title,
      contents: contents != null
          ? List<String>.from(contents)
          : List<String>.from(this.contents),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'contents': contents,
    };
  }
}

class DesktopQuickReplyStore {
  DesktopQuickReplyStore._();

  static final DesktopQuickReplyStore instance = DesktopQuickReplyStore._();

  static const String _entriesKey = 'desktop_quick_reply_entries';
  static const String _panelVisibleKey = 'desktop_quick_reply_panel_visible';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _ensurePrefs() async {
    if (_prefs != null) {
      return _prefs!;
    }
    _prefs = await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<List<QuickReplyEntry>> loadEntries() async {
    final prefs = await _ensurePrefs();
    final raw = prefs.getString(_entriesKey);
    if (raw == null || raw.isEmpty) {
      return const <QuickReplyEntry>[];
    }
    try {
      final decoded = json.decode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(QuickReplyEntry.fromJson)
            .toList(growable: false);
      }
    } catch (_) {
      // corrupted payload, ignore and clear
    }
    return const <QuickReplyEntry>[];
  }

  Future<void> saveEntries(List<QuickReplyEntry> entries) async {
    final prefs = await _ensurePrefs();
    final payload = json.encode(entries.map((e) => e.toJson()).toList());
    await prefs.setString(_entriesKey, payload);
  }

  Future<bool> loadPanelVisible() async {
    final prefs = await _ensurePrefs();
    return prefs.getBool(_panelVisibleKey) ?? false;
  }

  Future<void> savePanelVisible(bool value) async {
    final prefs = await _ensurePrefs();
    await prefs.setBool(_panelVisibleKey, value);
  }
}
