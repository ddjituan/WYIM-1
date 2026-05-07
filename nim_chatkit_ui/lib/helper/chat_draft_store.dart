import 'dart:convert';

import 'package:nim_chatkit/im_kit_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatDraftData {
  ChatDraftData({required this.text, required this.title});

  final String text;
  final String title;

  bool get isEmpty => text.trim().isEmpty && title.trim().isEmpty;

  String get preview {
    final normalizedTitle = title.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    final normalizedText = text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    if (normalizedTitle.isNotEmpty && normalizedText.isNotEmpty) {
      return '$normalizedTitle $normalizedText';
    }
    if (normalizedTitle.isNotEmpty) {
      return normalizedTitle;
    }
    return normalizedText;
  }

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'title': title,
    };
  }

  static ChatDraftData? fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return ChatDraftData(
          text: (decoded['text'] ?? '').toString(),
          title: (decoded['title'] ?? '').toString(),
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}

class ChatDraftStore {
  ChatDraftStore._();

  static final ChatDraftStore instance = ChatDraftStore._();
  static const String _prefix = 'desktop_chat_draft_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _ensurePrefs() async {
    if (_prefs != null) {
      return _prefs!;
    }
    _prefs = await SharedPreferences.getInstance();
    return _prefs!;
  }

  String _accountScope() {
    final account = IMKitClient.account();
    if (account == null || account.isEmpty) {
      return 'anonymous';
    }
    return account;
  }

  String _key(String conversationId) {
    return '$_prefix:${_accountScope()}:$conversationId';
  }

  Future<ChatDraftData?> loadDraft(String conversationId) async {
    if (conversationId.isEmpty) {
      return null;
    }
    final prefs = await _ensurePrefs();
    return ChatDraftData.fromJsonString(prefs.getString(_key(conversationId)));
  }

  Future<String?> loadDraftPreview(String conversationId) async {
    final draft = await loadDraft(conversationId);
    if (draft == null || draft.isEmpty) {
      return null;
    }
    final preview = draft.preview;
    return preview.isEmpty ? null : preview;
  }

  Future<void> saveDraft(
    String conversationId, {
    required String text,
    required String title,
  }) async {
    if (conversationId.isEmpty) {
      return;
    }
    final prefs = await _ensurePrefs();
    final draft = ChatDraftData(text: text, title: title);
    if (draft.isEmpty) {
      await prefs.remove(_key(conversationId));
      return;
    }
    await prefs.setString(_key(conversationId), jsonEncode(draft.toJson()));
  }

  Future<void> clearDraft(String conversationId) async {
    if (conversationId.isEmpty) {
      return;
    }
    final prefs = await _ensurePrefs();
    await prefs.remove(_key(conversationId));
  }
}
