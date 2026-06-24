import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class AppSettingsStore extends ChangeNotifier {
  AppSettingsStore._();

  static final AppSettingsStore instance = AppSettingsStore._();

  bool _isLoaded = false;
  bool textToSpeechEnabled = true;
  bool autoDetectEnabled = true;
  bool showConfidenceEnabled = true;
  bool darkModeEnabled = false;
  bool notificationsEnabled = true;
  String appLanguage = 'English';
  String userId = '';
  String userName = 'Guest User';
  String userEmail = 'guest@signbridge.local';

  static const appLanguages = ['English', 'Urdu', 'Arabic', 'Korean'];
  static const signLanguageModel = 'ASL';

  Future<void> load() async {
    if (_isLoaded) return;

    try {
      final file = await _settingsFile();
      if (await file.exists()) {
        final data =
            jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        textToSpeechEnabled = data['textToSpeechEnabled'] as bool? ?? true;
        autoDetectEnabled = data['autoDetectEnabled'] as bool? ?? true;
        showConfidenceEnabled = data['showConfidenceEnabled'] as bool? ?? true;
        darkModeEnabled = data['darkModeEnabled'] as bool? ?? false;
        notificationsEnabled = data['notificationsEnabled'] as bool? ?? true;
        appLanguage = data['appLanguage'] as String? ?? 'English';
        userId = data['userId'] as String? ?? '';
        userName = data['userName'] as String? ?? 'Guest User';
        userEmail = data['userEmail'] as String? ?? 'guest@signbridge.local';
      }

      if (userId.isEmpty) {
        userId = 'local-${DateTime.now().millisecondsSinceEpoch}';
        await _save();
      }
    } catch (e) {
      debugPrint('Failed to load app settings: $e');
      userId = userId.isEmpty
          ? 'local-${DateTime.now().millisecondsSinceEpoch}'
          : userId;
    }

    _isLoaded = true;
    notifyListeners();
  }

  Future<void> updateTextToSpeech(bool value) async {
    textToSpeechEnabled = value;
    await _saveAndNotify();
  }

  Future<void> updateAutoDetect(bool value) async {
    autoDetectEnabled = value;
    await _saveAndNotify();
  }

  Future<void> updateShowConfidence(bool value) async {
    showConfidenceEnabled = value;
    await _saveAndNotify();
  }

  Future<void> updateDarkMode(bool value) async {
    darkModeEnabled = value;
    await _saveAndNotify();
  }

  Future<void> updateNotifications(bool value) async {
    notificationsEnabled = value;
    await _saveAndNotify();
  }

  Future<void> updateAppLanguage(String value) async {
    appLanguage = value;
    await _saveAndNotify();
  }

  Future<void> updateLocalUser({
    required String email,
    String? name,
  }) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) return;

    userEmail = cleanEmail;
    userName = name?.trim().isNotEmpty == true
        ? name!.trim()
        : _nameFromEmail(cleanEmail);
    userId = userId.isEmpty
        ? 'local-${DateTime.now().millisecondsSinceEpoch}'
        : userId;
    await _saveAndNotify();
  }

  Future<void> updateAuthenticatedUser({
    required String id,
    required String email,
    String? name,
  }) async {
    final cleanEmail = email.trim();
    userId = id.trim().isEmpty ? userId : id.trim();
    userEmail = cleanEmail.isEmpty ? userEmail : cleanEmail;
    userName = name?.trim().isNotEmpty == true
        ? name!.trim()
        : _nameFromEmail(userEmail);
    await _saveAndNotify();
  }

  Future<void> resetLocalUser() async {
    userName = 'Guest User';
    userEmail = 'guest@signbridge.local';
    userId = 'local-${DateTime.now().millisecondsSinceEpoch}';
    await _saveAndNotify();
  }

  String get initials {
    final words =
        userName.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final value = words.take(2).map((w) => w[0].toUpperCase()).join();
    return value.isEmpty ? 'GU' : value;
  }

  Future<void> _saveAndNotify() async {
    await _save();
    notifyListeners();
  }

  Future<File> _settingsFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File(
        '${directory.path}${Platform.pathSeparator}signbridge_settings.json');
  }

  Future<void> _save() async {
    try {
      final file = await _settingsFile();
      await file.writeAsString(jsonEncode({
        'textToSpeechEnabled': textToSpeechEnabled,
        'autoDetectEnabled': autoDetectEnabled,
        'showConfidenceEnabled': showConfidenceEnabled,
        'darkModeEnabled': darkModeEnabled,
        'notificationsEnabled': notificationsEnabled,
        'appLanguage': appLanguage,
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
      }));
    } catch (e) {
      debugPrint('Failed to save app settings: $e');
    }
  }

  String _nameFromEmail(String email) {
    final rawName = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ');
    return rawName
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }
}
