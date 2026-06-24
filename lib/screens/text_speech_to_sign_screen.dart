import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/sign_letter.dart';
import '../services/history_store.dart';
import '../services/sign_conversion_service.dart';
import '../services/speech_service.dart';
import '../utils/app_colors.dart';
import '../widgets/sign_card.dart';
import '../widgets/slideshow_speed_selector.dart';

class TextSpeechToSignScreen extends StatefulWidget {
  const TextSpeechToSignScreen({super.key});

  @override
  State<TextSpeechToSignScreen> createState() => _TextSpeechToSignScreenState();
}

class _TextSpeechToSignScreenState extends State<TextSpeechToSignScreen> {
  final TextEditingController _textController = TextEditingController();
  final SignConversionService _conversionService = SignConversionService();
  final SpeechService _speechService = SpeechService();
  final HistoryStore _historyStore = HistoryStore.instance;

  List<SignLetter> _generatedSigns = [];
  String? _errorMessage;
  bool _isListening = false;
  bool _isSlideshowPlaying = false;
  bool _isSaved = false;
  int _highlightedIndex = -1;
  SlideshowSpeed _slideshowSpeed = SlideshowSpeed.normal;
  Timer? _slideshowTimer;

  @override
  void dispose() {
    _slideshowTimer?.cancel();
    _speechService.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _convert() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _generatedSigns = [];
        _errorMessage = 'Please enter text';
        _isSaved = false;
        _highlightedIndex = -1;
      });
      _stopSlideshow();
      return;
    }

    final signs = _conversionService.convert(text);
    setState(() {
      _generatedSigns = signs;
      _errorMessage = signs.isEmpty ? 'No supported letters found' : null;
      _isSaved = false;
      _highlightedIndex = -1;
    });
    _stopSlideshow();
  }

  void _clear() {
    _stopSlideshow();
    setState(() {
      _textController.clear();
      _generatedSigns = [];
      _errorMessage = null;
      _isSaved = false;
      _highlightedIndex = -1;
    });
  }

  Future<void> _save() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _generatedSigns.isEmpty) {
      _showSnackBar('Convert text before saving.');
      return;
    }

    await _historyStore.addTextToSign(
      originalText: text,
      signSequence: _conversionService.sequenceLabel(_generatedSigns),
    );

    setState(() => _isSaved = true);
    _showSnackBar('Saved to history.');
  }

  Future<void> _copyText() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      _showSnackBar('Nothing to copy.');
      return;
    }

    await Clipboard.setData(ClipboardData(text: text));
    _showSnackBar('Text copied.');
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speechService.stopListening();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      _showSnackBar('Microphone permission is required for speech input.');
      return;
    }

    setState(() => _isListening = true);
    await _speechService.startListening(
      onResult: (text) {
        if (!mounted) return;
        setState(() {
          _textController.text = text;
          _textController.selection = TextSelection.fromPosition(
            TextPosition(offset: _textController.text.length),
          );
          _isSaved = false;
        });
      },
      onError: (message) {
        if (!mounted) return;
        setState(() => _isListening = false);
        _showSnackBar(message);
      },
    );
  }

  void _toggleSlideshow() {
    if (_generatedSigns.isEmpty) {
      _showSnackBar('Convert text first.');
      return;
    }

    if (_isSlideshowPlaying) {
      _stopSlideshow();
      return;
    }

    setState(() {
      _isSlideshowPlaying = true;
      _highlightedIndex = 0;
    });
    _scheduleNextSlide();
  }

  void _scheduleNextSlide() {
    _slideshowTimer?.cancel();
    _slideshowTimer = Timer(_slideshowSpeed.interval, () {
      if (!mounted || !_isSlideshowPlaying) return;

      final nextIndex = _highlightedIndex + 1;
      if (nextIndex >= _generatedSigns.length) {
        _stopSlideshow();
        return;
      }

      setState(() => _highlightedIndex = nextIndex);
      _scheduleNextSlide();
    });
  }

  void _stopSlideshow() {
    _slideshowTimer?.cancel();
    if (mounted) {
      setState(() {
        _isSlideshowPlaying = false;
        _highlightedIndex = -1;
      });
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Text/Speech to Sign',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInputSection(),
              const SizedBox(height: 16),
              _buildActionButtons(),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                _buildErrorBanner(),
              ],
              const SizedBox(height: 22),
              _buildGeneratedSignsSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your message',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _textController,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              hintText: 'Type your message',
              hintStyle: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
              filled: true,
              fillColor: AppColors.fieldFill,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
              ),
              suffixIcon: IconButton(
                onPressed: _toggleListening,
                icon: Icon(
                  _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                  color: _isListening ? AppColors.error : AppColors.primary,
                ),
                tooltip: 'Speech to text',
              ),
            ),
            onChanged: (_) => setState(() => _isSaved = false),
          ),
          if (_isListening)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Listening… tap mic again to stop',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        FilledButton.icon(
          onPressed: _convert,
          icon: const Icon(Icons.auto_awesome_rounded, size: 18),
          label: const Text('Convert'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: _clear,
          icon: const Icon(Icons.clear_rounded, size: 18),
          label: const Text('Clear'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.border),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: _save,
          icon: Icon(
            _isSaved ? Icons.check_rounded : Icons.bookmark_add_outlined,
            size: 18,
          ),
          label: Text(_isSaved ? 'Saved' : 'Save'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: _copyText,
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Copy Text'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.border),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.accent4,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneratedSignsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Generated Signs',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            FilledButton.tonalIcon(
              onPressed: _toggleSlideshow,
              icon: Icon(
                _isSlideshowPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                size: 18,
              ),
              label: Text(_isSlideshowPlaying ? 'Pause' : 'Play Slideshow'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primarySoft,
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'Speed',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        SlideshowSpeedSelector(
          value: _slideshowSpeed,
          onChanged: (speed) {
            setState(() => _slideshowSpeed = speed);
            if (_isSlideshowPlaying) {
              _scheduleNextSlide();
            }
          },
        ),
        const SizedBox(height: 16),
        if (_generatedSigns.isEmpty)
          _buildEmptySigns()
        else
          _buildSignsGrid(),
      ],
    );
  }

  Widget _buildEmptySigns() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 42),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.back_hand_outlined, size: 42, color: AppColors.border),
          SizedBox(height: 10),
          Text(
            'Converted ASL alphabet signs will appear here',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignsGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520
            ? 4
            : constraints.maxWidth >= 360
                ? 3
                : 2;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.78,
          ),
          itemCount: _generatedSigns.length,
          itemBuilder: (context, index) {
            return SignCard(
              sign: _generatedSigns[index],
              highlighted: index == _highlightedIndex,
            );
          },
        );
      },
    );
  }
}
