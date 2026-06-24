import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../services/app_settings_store.dart';
import '../services/history_store.dart';
import '../services/translation_service.dart';
import '../utils/app_colors.dart';

class TranslationScreen extends StatefulWidget {
  const TranslationScreen({super.key});

  @override
  State<TranslationScreen> createState() => _TranslationScreenState();
}

class _TranslationScreenState extends State<TranslationScreen> {
  final HistoryStore _historyStore = HistoryStore.instance;
  final TranslationService _translationService = TranslationService();
  final FlutterTts _tts = FlutterTts();
  final AppSettingsStore _settings = AppSettingsStore.instance;

  AppLanguage _sourceLang = TranslationService.languages.first;
  AppLanguage _targetLang = TranslationService.languages[1];
  String _sourceText = '';
  String _translatedText = '';
  String? _errorMessage;
  bool _isTranslating = false;
  bool _isSpeaking = false;
  bool _isSaved = false;

  List<HistoryEntry> get _cameraEntries {
    return _historyStore.entries
        .where((entry) => entry.type == 'Camera')
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _settings.addListener(_onSettingsChanged);
    _historyStore.addListener(_syncLatestCameraText);
    _initialize();
  }

  void _onSettingsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _initialize() async {
    await _historyStore.load();
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    _syncLatestCameraText();
  }

  void _syncLatestCameraText() {
    final latestText = _cameraEntries.isEmpty ? '' : _cameraEntries.first.text;
    if (latestText == _sourceText) return;

    setState(() {
      _sourceText = latestText;
      _translatedText = '';
      _errorMessage = null;
      _isSaved = false;
    });
    _translate();
  }

  Future<void> _translate() async {
    final text = _sourceText.trim();
    if (text.isEmpty) return;

    setState(() {
      _isTranslating = true;
      _errorMessage = null;
      _isSaved = false;
    });

    try {
      final translated = await _translationService.translate(
        text: text,
        source: _sourceLang,
        target: _targetLang,
      );
      if (!mounted) return;
      setState(() => _translatedText = translated);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _translatedText = '';
        _errorMessage =
            'Could not translate right now. Check internet and try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isTranslating = false);
      }
    }
  }

  Future<void> _speak() async {
    final text = _translatedText.trim();
    if (text.isEmpty || _isSpeaking || !_settings.textToSpeechEnabled) return;

    setState(() => _isSpeaking = true);
    try {
      final available = await _tts.isLanguageAvailable(_targetLang.ttsCode);
      if (available == false && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '${_targetLang.name} voice is not installed on this device.'),
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }

      await _tts.setLanguage(_targetLang.ttsCode);
      await _tts.speak(text);
    } finally {
      if (mounted) {
        setState(() => _isSpeaking = false);
      }
    }
  }

  void _swap() {
    setState(() {
      final source = _sourceLang;
      _sourceLang = _targetLang;
      _targetLang = source;
      final text = _sourceText;
      _sourceText = _translatedText;
      _translatedText = text;
      _isSaved = false;
    });
    _translate();
  }

  void _showLangPicker(bool isSource) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Select Language',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
            ...TranslationService.languages.map(
              (language) => ListTile(
                title: Text(language.label),
                onTap: () {
                  setState(() {
                    if (isSource) {
                      _sourceLang = language;
                    } else {
                      _targetLang = language;
                    }
                    _translatedText = '';
                    _isSaved = false;
                  });
                  Navigator.pop(context);
                  _translate();
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _copyTranslation() async {
    if (_translatedText.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _translatedText));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied to clipboard'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _saveTranslation() async {
    if (_sourceText.trim().isEmpty || _translatedText.trim().isEmpty) return;

    await _historyStore.addTranslation(
      sourceText: _sourceText,
      translatedText: _translatedText,
      sourceLanguage: _sourceLang.name,
      targetLanguage: _targetLang.name,
    );
    if (!mounted) return;
    setState(() => _isSaved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Translation saved to history'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  void dispose() {
    _historyStore.removeListener(_syncLatestCameraText);
    _settings.removeListener(_onSettingsChanged);
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  children: [
                    _buildLangBar(),
                    const SizedBox(height: 14),
                    _buildSourceBox(),
                    const SizedBox(height: 10),
                    _buildArrowDivider(),
                    const SizedBox(height: 10),
                    _buildTargetBox(),
                    const SizedBox(height: 16),
                    _buildActions(),
                    const SizedBox(height: 20),
                    _buildHistoryChips(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.translate_rounded,
              color: AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'Translation',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLangBar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(child: _langPill(_sourceLang, true)),
          GestureDetector(
            onTap: _swap,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.swap_horiz_rounded,
                color: AppColors.primary,
                size: 18,
              ),
            ),
          ),
          Expanded(child: _langPill(_targetLang, false)),
        ],
      ),
    );
  }

  Widget _langPill(AppLanguage language, bool isSource) {
    return GestureDetector(
      onTap: () => _showLangPicker(isSource),
      child: Container(
        margin: const EdgeInsets.all(2),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: isSource ? AppColors.primary : AppColors.surfaceSecondary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                language.label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSource ? Colors.white : AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 14,
              color: isSource ? Colors.white70 : AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSourceBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _sourceText.isEmpty
                ? 'Save detected letters from Camera first.'
                : _sourceText,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _sourceText.isEmpty
                  ? AppColors.textSecondary
                  : AppColors.textPrimary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _sourceText.isEmpty
                ? 'The latest camera phrase will appear here.'
                : 'Latest saved camera phrase',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArrowDivider() {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.border, thickness: 0.5)),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.surfaceSecondary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: _isTranslating
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                )
              : const Icon(
                  Icons.arrow_downward_rounded,
                  color: AppColors.primary,
                  size: 16,
                ),
        ),
        const Expanded(child: Divider(color: AppColors.border, thickness: 0.5)),
      ],
    );
  }

  Widget _buildTargetBox() {
    final isRtl = _targetLang.isRtl;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment:
            isRtl ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(
            _targetTextDisplay,
            textAlign: isRtl ? TextAlign.right : TextAlign.left,
            textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _translatedText.isEmpty
                  ? AppColors.textSecondary
                  : AppColors.textPrimary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_sourceLang.name} → ${_targetLang.name}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  String get _targetTextDisplay {
    if (_isTranslating) return 'Translating...';
    if (_errorMessage != null) return _errorMessage!;
    if (_translatedText.isEmpty) return 'Translated phrase will appear here.';
    return _translatedText;
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: _actBtn(
            _isSpeaking ? Icons.stop_circle_outlined : Icons.volume_up_rounded,
            'Speak',
            true,
            _speak,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _actBtn(
            Icons.copy_rounded,
            'Copy',
            false,
            _copyTranslation,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _actBtn(
            _isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            'Save',
            false,
            _saveTranslation,
          ),
        ),
      ],
    );
  }

  Widget _actBtn(
      IconData icon, String label, bool primary, VoidCallback onTap) {
    final disabled = (_translatedText.trim().isEmpty && label != 'Save') ||
        (label == 'Speak' && !_settings.textToSpeechEnabled);
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Opacity(
        opacity: disabled ? 0.45 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: primary ? AppColors.primary : AppColors.surfaceSecondary,
            borderRadius: BorderRadius.circular(14),
            border: primary ? null : Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: primary ? Colors.white : AppColors.primary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: primary ? Colors.white : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryChips() {
    final recent = _cameraEntries.take(4).toList();
    if (recent.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'RECENT CAMERA PHRASES',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: recent.map((entry) {
            return GestureDetector(
              onTap: () {
                setState(() {
                  _sourceText = entry.text;
                  _translatedText = '';
                  _errorMessage = null;
                  _isSaved = false;
                });
                _translate();
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border, width: 0.5),
                ),
                child: Text(
                  entry.text,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
