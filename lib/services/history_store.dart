import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class HistoryEntry {
  final String id;
  final String text;
  final String type;
  final String badge;
  final String? sourceText;
  final String? translatedText;
  final String? sourceLanguage;
  final String? targetLanguage;
  final String? signSequence;
  final String? messageSide;
  final String? inputMethod;
  final String? confidence;
  final DateTime createdAt;
  final DateTime updatedAt;

  const HistoryEntry({
    required this.id,
    required this.text,
    required this.type,
    required this.badge,
    this.sourceText,
    this.translatedText,
    this.sourceLanguage,
    this.targetLanguage,
    this.signSequence,
    this.messageSide,
    this.inputMethod,
    this.confidence,
    required this.createdAt,
    required this.updatedAt,
  });

  String get title {
    if (type == 'Camera') return '$text detected';
    if (type == 'TextToSign') return text;
    if (type == 'Conversation') return text;
    if (translatedText != null && translatedText!.trim().isNotEmpty) {
      return translatedText!;
    }
    return text;
  }

  HistoryEntry copyWith({
    String? text,
    String? badge,
    DateTime? updatedAt,
  }) {
    return HistoryEntry(
      id: id,
      text: text ?? this.text,
      type: type,
      badge: badge ?? this.badge,
      sourceText: sourceText,
      translatedText: translatedText,
      sourceLanguage: sourceLanguage,
      targetLanguage: targetLanguage,
      signSequence: signSequence,
      messageSide: messageSide,
      inputMethod: inputMethod,
      confidence: confidence,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'type': type,
      'badge': badge,
      'sourceText': sourceText,
      'translatedText': translatedText,
      'sourceLanguage': sourceLanguage,
      'targetLanguage': targetLanguage,
      'signSequence': signSequence,
      'messageSide': messageSide,
      'inputMethod': inputMethod,
      'confidence': confidence,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory HistoryEntry.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final createdAt =
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now;

    return HistoryEntry(
      id: json['id'] as String? ?? now.microsecondsSinceEpoch.toString(),
      text: json['text'] as String? ?? json['title'] as String? ?? '',
      type: json['type'] as String? ?? 'Camera',
      badge: json['badge'] as String? ?? 'Detected text',
      sourceText: json['sourceText'] as String?,
      translatedText: json['translatedText'] as String?,
      sourceLanguage: json['sourceLanguage'] as String?,
      targetLanguage: json['targetLanguage'] as String?,
      signSequence: json['signSequence'] as String?,
      messageSide: json['messageSide'] as String?,
      inputMethod: json['inputMethod'] as String?,
      confidence: json['confidence'] as String?,
      createdAt: createdAt,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? createdAt,
    );
  }
}

class HistoryStore extends ChangeNotifier {
  HistoryStore._();

  static final HistoryStore instance = HistoryStore._();

  final List<HistoryEntry> _entries = [];
  bool _isLoaded = false;
  String? _activeCameraEntryId;

  List<HistoryEntry> get entries => List.unmodifiable(_entries);

  Future<void> load() async {
    if (_isLoaded) return;

    try {
      final file = await _historyFile();
      if (await file.exists()) {
        final content = await file.readAsString();
        final data = jsonDecode(content) as List<dynamic>;
        _entries
          ..clear()
          ..addAll(
            data
                .whereType<Map<String, dynamic>>()
                .map(HistoryEntry.fromJson)
                .where((entry) => entry.text.trim().isNotEmpty),
          );
      }
    } catch (e) {
      debugPrint('Failed to load history: $e');
    }

    _isLoaded = true;
    notifyListeners();
  }

  Future<void> saveCameraText(String text, {String? confidence}) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;

    await load();

    final now = DateTime.now();
    final badge = confidence == null || confidence.isEmpty
        ? 'Detected text'
        : '$confidence confidence';
    final existingIndex = _activeCameraEntryId == null
        ? -1
        : _entries.indexWhere((entry) => entry.id == _activeCameraEntryId);

    if (existingIndex >= 0) {
      _entries[existingIndex] = _entries[existingIndex].copyWith(
        text: cleaned,
        badge: badge,
        updatedAt: now,
      );
      _moveToTop(existingIndex);
    } else {
      final entry = HistoryEntry(
        id: now.microsecondsSinceEpoch.toString(),
        text: cleaned,
        type: 'Camera',
        badge: badge,
        createdAt: now,
        updatedAt: now,
      );
      _activeCameraEntryId = entry.id;
      _entries.insert(0, entry);
    }

    if (_entries.length > 100) {
      _entries.removeRange(100, _entries.length);
    }

    await _save();
    notifyListeners();
  }

  Future<void> addCameraText(String text, {String? confidence}) {
    finishCameraSession();
    return saveCameraText(text, confidence: confidence);
  }

  Future<void> addTranslation({
    required String sourceText,
    required String translatedText,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    final source = sourceText.trim();
    final translated = translatedText.trim();
    if (source.isEmpty || translated.isEmpty) return;

    await load();

    final now = DateTime.now();
    _entries.insert(
      0,
      HistoryEntry(
        id: now.microsecondsSinceEpoch.toString(),
        text: '$source → $translated',
        type: 'Translate',
        badge: targetLanguage,
        sourceText: source,
        translatedText: translated,
        sourceLanguage: sourceLanguage,
        targetLanguage: targetLanguage,
        createdAt: now,
        updatedAt: now,
      ),
    );

    if (_entries.length > 100) {
      _entries.removeRange(100, _entries.length);
    }

    await _save();
    notifyListeners();
  }

  Future<void> addTextToSign({
    required String originalText,
    required String signSequence,
  }) async {
    final text = originalText.trim();
    final sequence = signSequence.trim();
    if (text.isEmpty || sequence.isEmpty) return;

    await load();

    final now = DateTime.now();
    _entries.insert(
      0,
      HistoryEntry(
        id: now.microsecondsSinceEpoch.toString(),
        text: text,
        type: 'TextToSign',
        badge: 'ASL alphabet',
        signSequence: sequence,
        createdAt: now,
        updatedAt: now,
      ),
    );

    if (_entries.length > 100) {
      _entries.removeRange(100, _entries.length);
    }

    await _save();
    notifyListeners();
  }

  Future<void> addConversationMessage({
    required String text,
    required String messageSide,
    required String inputMethod,
    String? confidence,
    String? signSequence,
  }) async {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;

    await load();

    final now = DateTime.now();
    final sideLabel =
        messageSide == 'deaf' ? 'Deaf side' : 'Hearing side';

    _entries.insert(
      0,
      HistoryEntry(
        id: now.microsecondsSinceEpoch.toString(),
        text: cleaned,
        type: 'Conversation',
        badge: '$sideLabel · $inputMethod',
        messageSide: messageSide,
        inputMethod: inputMethod,
        confidence: confidence,
        signSequence: signSequence,
        createdAt: now,
        updatedAt: now,
      ),
    );

    if (_entries.length > 100) {
      _entries.removeRange(100, _entries.length);
    }

    await _save();
    notifyListeners();
  }

  Future<void> clear() async {
    await load();
    _entries.clear();
    _activeCameraEntryId = null;
    await _save();
    notifyListeners();
  }

  void finishCameraSession() {
    _activeCameraEntryId = null;
  }

  void _moveToTop(int index) {
    if (index == 0) return;
    final entry = _entries.removeAt(index);
    _entries.insert(0, entry);
  }

  Future<File> _historyFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File(
        '${directory.path}${Platform.pathSeparator}signbridge_history.json');
  }

  Future<void> _save() async {
    try {
      final file = await _historyFile();
      await file.writeAsString(
        jsonEncode(_entries.map((entry) => entry.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Failed to save history: $e');
    }
  }
}
