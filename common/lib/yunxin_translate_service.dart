import 'package:nim_core_v2/nim_core.dart';

/// 云信 IM 客户端文本翻译（非 AI），走 SDK `messageService.translateText`。
/// 鉴权依赖当前登录态，无需 AppSecret。
class YunxinTranslateService {
  static final YunxinTranslateService _instance = YunxinTranslateService._();

  factory YunxinTranslateService() => _instance;

  YunxinTranslateService._();

  /// 客户端翻译不依赖额外 Key，登录后即可调用。
  bool get isConfigured => true;

  Future<String?> translate({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    if (text.trim().isEmpty) {
      return text;
    }

    try {
      final result = await NimCore.instance.messageService.translateText(
        params: NIMTextTranslateParams(
          text: text,
          sourceLanguage: (sourceLanguage != null && sourceLanguage.isNotEmpty)
              ? _convertLanguageCode(sourceLanguage)
              : null,
          targetLanguage: _convertLanguageCode(targetLanguage),
        ),
        config: NIMTranslatorConfig(strictMode: true),
      );

      if (!result.isSuccess) {
        throw Exception(
          '翻译失败: ${result.errorDetails ?? ''} (${result.code})',
        );
      }
      return result.data?.translatedText;
    } catch (e) {
      print('Yunxin Translate SDK 错误: $e');
      rethrow;
    }
  }

  String _convertLanguageCode(String language) {
    final Map<String, String> languageMap = {
      '简体中文': 'zh-CHS',
      'english': 'en',
      'tiếng việt': 'vi',
      'zh': 'zh-CHS',
      'zh-cn': 'zh-CHS',
      'zh-hans': 'zh-CHS',
      'zh-cht': 'zh-CHT',
      'zh-hant': 'zh-CHT',
    };

    final lowerCase = language.toLowerCase();
    return languageMap[lowerCase] ?? language;
  }

  String getLanguageDisplayName(String code) {
    final Map<String, String> reverseMap = {
      'zh-CHS': '简体中文',
      'zh': '简体中文',
      'en': 'English',
      'vi': 'Tiếng Việt',
    };

    return reverseMap[code] ?? code;
  }
}
