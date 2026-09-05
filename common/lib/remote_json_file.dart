import 'dart:convert';
import 'dart:io';

import 'package:common/string_offset.dart';
import 'package:http/http.dart' as http;
import 'package:nim_core_v2/nim_core.dart';
import 'package:path_provider/path_provider.dart';

void _dddLog(String message) {
  // ignore: avoid_print
  print('ddd== $message');
}

/// 从远端 JSON 文件加载内容（与关于页上传日志相同的 StringOffset 编码 URL）。
abstract final class RemoteJsonFileLoader {
  RemoteJsonFileLoader._();

  static final Map<String, Future<String?>> _textCache =
      <String, Future<String?>>{};

  static bool looksLikeInlineJson(String raw) {
    final trimmed = raw.trim();
    return trimmed.startsWith('{') || trimmed.startsWith('[');
  }

  static String? resolveDownloadUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (_isHttpUrl(trimmed)) {
      return trimmed;
    }
    try {
      final decoded = StringOffset.decode(trimmed).trim();
      if (_isHttpUrl(decoded)) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> loadText(String? raw) async {
    if (raw == null) {
      return null;
    }
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (looksLikeInlineJson(trimmed)) {
      _dddLog('loadText inline raw=$trimmed');
      return trimmed;
    }
    final url = resolveDownloadUrl(trimmed);
    _dddLog('loadText raw=$trimmed url=$url');
    if (url == null) {
      _dddLog('loadText resolve url failed raw=$trimmed');
      return null;
    }
    return _textCache.putIfAbsent(url, () async {
      final text = await _downloadText(url);
      _dddLog('loadText downloaded url=$url data=$text');
      return text;
    });
  }

  static bool _isHttpUrl(String value) {
    final lower = value.toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

  static Future<String?> _downloadText(String url) async {
    final viaHttp = await _downloadViaHttp(url);
    if (viaHttp != null && viaHttp.isNotEmpty) {
      return viaHttp;
    }
    return _downloadViaNim(url);
  }

  static Future<String?> _downloadViaHttp(String url) async {
    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return utf8.decode(response.bodyBytes);
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> _downloadViaNim(String url) async {
    try {
      final dir = await getTemporaryDirectory();
      final filePath =
          '${dir.path}/remote_json_${url.hashCode.abs()}.json';
      final file = File(filePath);
      if (file.existsSync()) {
        return utf8.decode(await file.readAsBytes());
      }
      final result =
          await NimCore.instance.storageService.downloadFile(url, filePath);
      if (result.isSuccess && file.existsSync()) {
        return utf8.decode(await file.readAsBytes());
      }
    } catch (_) {}
    return null;
  }
}
