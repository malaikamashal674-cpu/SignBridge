import 'dart:convert';

import 'package:http/http.dart' as http;

class AppLanguage {
  final String name;
  final String label;
  final String translationCode;
  final String ttsCode;
  final bool isRtl;

  const AppLanguage({
    required this.name,
    required this.label,
    required this.translationCode,
    required this.ttsCode,
    this.isRtl = false,
  });
}

class TranslationService {
  static const languages = <AppLanguage>[
    AppLanguage(
      name: 'English',
      label: 'English',
      translationCode: 'en',
      ttsCode: 'en-US',
    ),
    AppLanguage(
      name: 'Urdu',
      label: 'Urdu 🇵🇰',
      translationCode: 'ur',
      ttsCode: 'ur-PK',
      isRtl: true,
    ),
    AppLanguage(
      name: 'Arabic',
      label: 'Arabic 🇸🇦',
      translationCode: 'ar',
      ttsCode: 'ar-SA',
      isRtl: true,
    ),
    AppLanguage(
      name: 'Korean',
      label: 'Korean 🇰🇷',
      translationCode: 'ko',
      ttsCode: 'ko-KR',
    ),
  ];

  static const Map<String, Map<String, String>> _englishDictionary = {
    'book': {
      'ur': 'کتاب',
      'ar': 'كتاب',
      'ko': '책',
    },
    'hello': {
      'ur': 'ہیلو',
      'ar': 'مرحبا',
      'ko': '안녕하세요',
    },
    'good morning': {
      'ur': 'صبح بخیر',
      'ar': 'صباح الخير',
      'ko': '좋은 아침입니다',
    },
    'thank you': {
      'ur': 'شکریہ',
      'ar': 'شكرا',
      'ko': '감사합니다',
    },
    'water': {
      'ur': 'پانی',
      'ar': 'ماء',
      'ko': '물',
    },
    'food': {
      'ur': 'کھانا',
      'ar': 'طعام',
      'ko': '음식',
    },
    'help': {
      'ur': 'مدد',
      'ar': 'مساعدة',
      'ko': '도움',
    },
    'yes': {
      'ur': 'ہاں',
      'ar': 'نعم',
      'ko': '네',
    },
    'no': {
      'ur': 'نہیں',
      'ar': 'لا',
      'ko': '아니요',
    },
  };

  Future<String> translate({
    required String text,
    required AppLanguage source,
    required AppLanguage target,
  }) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return '';
    if (source.translationCode == target.translationCode) return cleaned;

    final verified = _lookupVerifiedTranslation(
      cleaned,
      source.translationCode,
      target.translationCode,
    );
    if (verified != null) return verified;

    final uri = Uri.https('api.mymemory.translated.net', '/get', {
      'q': cleaned,
      'langpair': '${source.translationCode}|${target.translationCode}',
    });

    final response = await http.get(uri).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('Translation failed (${response.statusCode})');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final responseData = body['responseData'] as Map<String, dynamic>?;
    final translated = responseData?['translatedText'] as String?;
    if (translated == null || translated.trim().isEmpty) {
      throw Exception('Translation API returned an empty result');
    }

    return _decodeHtmlEntities(translated.trim());
  }

  String? _lookupVerifiedTranslation(
    String text,
    String sourceCode,
    String targetCode,
  ) {
    if (sourceCode != 'en') return null;

    final normalized = text
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[.!?]+$'), '')
        .trim();
    return _englishDictionary[normalized]?[targetCode];
  }

  String _decodeHtmlEntities(String value) {
    return value
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
  }
}
