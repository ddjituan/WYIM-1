import 'dart:convert';
import 'package:http/http.dart' as http;

class GoogleTranslateService {
  static final GoogleTranslateService _instance = GoogleTranslateService._();

  factory GoogleTranslateService() => _instance;

  GoogleTranslateService._();
  String? _apiKey;

  String? _projectId;

  static const String _baseUrl =
      'https://translation.googleapis.com/language/translate/v2';

  void setApiKey(String apiKey) {
    _apiKey = apiKey;
  }

  void setProjectId(String projectId) {
    _projectId = projectId;
  }

  String? get apiKey => _apiKey;

  bool get isConfigured => _apiKey != null && _apiKey!.isNotEmpty;

  Future<String?> translate({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    if (!isConfigured) {
      throw Exception('Google Translate API Key 未配置');
    }

    if (text.trim().isEmpty) {
      return text;
    }

    try {
      final queryParams = {
        'key': _apiKey!,
        'q': text,
        'target': _convertLanguageCode(targetLanguage),
      };

      if (sourceLanguage != null && sourceLanguage.isNotEmpty) {
        queryParams['source'] = _convertLanguageCode(sourceLanguage);
      }

      final uri = Uri.parse(_baseUrl).replace(queryParameters: queryParams);

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final translations = jsonResponse['data']['translations'] as List;
        if (translations.isNotEmpty) {
          return translations[0]['translatedText'] as String?;
        }
      } else {
        final error = json.decode(response.body);
        throw Exception(
          '翻译失败: ${error['error']['message']} (${response.statusCode})',
        );
      }
    } catch (e) {
      print('Google Translate API 错误: $e');
      rethrow;
    }

    return null;
  }

  Future<List<String?>> translateBatch({
    required List<String> texts,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    if (!isConfigured) {
      throw Exception('Google Translate API Key 未配置');
    }

    if (texts.isEmpty) {
      return [];
    }

    try {
      final body = {'q': texts, 'target': _convertLanguageCode(targetLanguage)};

      if (sourceLanguage != null && sourceLanguage.isNotEmpty) {
        body['source'] = _convertLanguageCode(sourceLanguage);
      }

      final uri = Uri.parse(
        _baseUrl,
      ).replace(queryParameters: {'key': _apiKey!});

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final translations = jsonResponse['data']['translations'] as List;
        return translations.map((t) => t['translatedText'] as String?).toList();
      } else {
        final error = json.decode(response.body);
        throw Exception(
          '批量翻译失败: ${error['error']['message']} (${response.statusCode})',
        );
      }
    } catch (e) {
      print('Google Translate Batch API 错误: $e');
      rethrow;
    }
  }

  Future<String?> detectLanguage(String text) async {
    if (!isConfigured) {
      throw Exception('Google Translate API Key 未配置');
    }

    if (text.trim().isEmpty) {
      return null;
    }

    try {
      final uri = Uri.parse(
        '$_baseUrl/detect',
      ).replace(queryParameters: {'key': _apiKey!, 'q': text});

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final detections = jsonResponse['data']['detections'] as List;
        if (detections.isNotEmpty && detections[0] is List) {
          final firstDetection = (detections[0] as List).first;
          return firstDetection['language'] as String?;
        }
      } else {
        final error = json.decode(response.body);
        throw Exception(
          '语言检测失败: ${error['error']['message']} (${response.statusCode})',
        );
      }
    } catch (e) {
      print('Google Translate Detect API 错误: $e');
      rethrow;
    }

    return null;
  }

  Future<Map<String, String>?> getSupportedLanguages({
    String? targetLanguage,
  }) async {
    if (!isConfigured) {
      throw Exception('Google Translate API Key 未配置');
    }

    try {
      final queryParams = {'key': _apiKey!};

      if (targetLanguage != null && targetLanguage.isNotEmpty) {
        queryParams['target'] = _convertLanguageCode(targetLanguage);
      }

      final uri = Uri.parse(
        '$_baseUrl/languages',
      ).replace(queryParameters: queryParams);

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final languages = jsonResponse['data']['languages'] as List;
        final result = <String, String>{};
        for (var lang in languages) {
          final code = lang['language'] as String;
          final name = lang['name'] as String? ?? code;
          result[code] = name;
        }
        return result;
      } else {
        final error = json.decode(response.body);
        throw Exception(
          '获取语言列表失败: ${error['error']['message']} (${response.statusCode})',
        );
      }
    } catch (e) {
      print('Google Translate Languages API 错误: $e');
      rethrow;
    }
  }

  String _convertLanguageCode(String language) {
    final Map<String, String> languageMap = {
      '简体中文': 'zh',
      'english': 'en',
      'tiếng việt': 'vi',
    };

    final lowerCase = language.toLowerCase();
    return languageMap[lowerCase] ?? language;
  }

  String getLanguageDisplayName(String code) {
    final Map<String, String> reverseMap = {
      'zh': '简体中文',
      'en': 'English',
      'vi': 'Tiếng Việt',
    };

    return reverseMap[code] ?? code;
  }
}
