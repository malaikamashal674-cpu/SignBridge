import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/conversation_message.dart';
import '../services/speech_service.dart';
import '../utils/app_colors.dart';

enum HearingInputMode { mic, keyboard }

class ConversationInputPanel extends StatefulWidget {
  final bool mirrored;
  final bool compact;
  final ValueChanged<(String text, ConversationInputMethod method)> onSubmit;
  final SpeechService speechService;

  const ConversationInputPanel({
    super.key,
    required this.mirrored,
    required this.onSubmit,
    required this.speechService,
    this.compact = true,
  });

  @override
  State<ConversationInputPanel> createState() => _ConversationInputPanelState();
}

class _ConversationInputPanelState extends State<ConversationInputPanel> {
  final TextEditingController _textController = TextEditingController();
  HearingInputMode _inputMode = HearingInputMode.mic;
  bool _isListening = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _toggleMic() async {
    if (_isListening) {
      await widget.speechService.stopListening();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      _showSnack('Microphone permission is required.');
      return;
    }

    setState(() => _isListening = true);
    await widget.speechService.startListening(
      onResult: (text) {
        if (!mounted) return;
        setState(() {
          _textController.text = text;
          _textController.selection = TextSelection.fromPosition(
            TextPosition(offset: _textController.text.length),
          );
        });
      },
      onError: (message) {
        if (!mounted) return;
        setState(() => _isListening = false);
        _showSnack(message);
      },
    );
  }

  void _submit() async {
    if (_isListening) {
      await widget.speechService.stopListening();
      _isListening = false;
    }

    final text = _textController.text.trim();
    if (text.isEmpty) return;

    if (!mounted) return;
    FocusScope.of(context).unfocus();
    widget.onSubmit((
      text,
      _inputMode == HearingInputMode.mic
          ? ConversationInputMethod.mic
          : ConversationInputMethod.keyboard,
    ));
    _textController.clear();
    if (mounted) setState(() {});
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  void _setMode(HearingInputMode mode) async {
    if (_isListening) await widget.speechService.stopListening();
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _inputMode = mode;
      _isListening = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final panel = ColoredBox(
      color: AppColors.surface,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tight = constraints.maxHeight < 130;
          if (tight) {
            return _buildTightPanel(constraints);
          }
          return _buildStandardPanel();
        },
      ),
    );

    if (!widget.mirrored) return panel;

    return LayoutBuilder(
      builder: (context, constraints) {
        return ClipRect(
          child: Transform.rotate(
            angle: math.pi,
            alignment: Alignment.center,
            child: SizedBox(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              child: panel,
            ),
          ),
        );
      },
    );
  }

  Widget _buildTightPanel(BoxConstraints constraints) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              const Text(
                'Hearing',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              _modeIcon(Icons.mic_rounded, HearingInputMode.mic, size: 28),
              const SizedBox(width: 4),
              _modeIcon(Icons.keyboard_rounded, HearingInputMode.keyboard, size: 28),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              if (_inputMode == HearingInputMode.mic)
                SizedBox(
                  width: 34,
                  height: 34,
                  child: IconButton.filled(
                    onPressed: _toggleMic,
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                      size: 18,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: _isListening
                          ? AppColors.error
                          : AppColors.primarySoft,
                      foregroundColor:
                          _isListening ? Colors.white : AppColors.primary,
                    ),
                  ),
                ),
              if (_inputMode == HearingInputMode.mic) const SizedBox(width: 6),
              Expanded(child: _buildInputField(dense: true)),
              const SizedBox(width: 6),
              SizedBox(
                height: 34,
                child: FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: Size.zero,
                  ),
                  child: const Icon(Icons.send_rounded, size: 16),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStandardPanel() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text(
                  'Hearing',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                _modeIcon(Icons.mic_rounded, HearingInputMode.mic),
                const SizedBox(width: 4),
                _modeIcon(Icons.keyboard_rounded, HearingInputMode.keyboard),
              ],
            ),
            const SizedBox(height: 6),
            _buildInputField(dense: false),
            const SizedBox(height: 6),
            Row(
              children: [
                if (_inputMode == HearingInputMode.mic)
                  SizedBox(
                    width: 38,
                    height: 38,
                    child: IconButton.filled(
                      onPressed: _toggleMic,
                      icon: Icon(
                        _isListening
                            ? Icons.mic_rounded
                            : Icons.mic_none_rounded,
                        size: 20,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: _isListening
                            ? AppColors.error
                            : AppColors.primarySoft,
                        foregroundColor:
                            _isListening ? Colors.white : AppColors.primary,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                if (_isListening) ...[
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Listening…',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ] else
                  const Spacer(),
                FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 34),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.send_rounded, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Send',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField({required bool dense}) {
    if (_inputMode == HearingInputMode.keyboard) {
      return TextField(
        controller: _textController,
        textInputAction: TextInputAction.send,
        onSubmitted: (_) => _submit(),
        maxLines: 1,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: dense ? 13 : 14,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: 'Message',
          hintStyle: TextStyle(
            color: AppColors.textSecondary,
            fontSize: dense ? 12 : 13,
          ),
          isDense: true,
          filled: true,
          fillColor: AppColors.fieldFill,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 10,
            vertical: dense ? 8 : 10,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
          ),
        ),
      );
    }

    return Container(
      height: dense ? 34 : 40,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        _textController.text.isEmpty
            ? 'Tap mic, then send'
            : _textController.text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: _textController.text.isEmpty
              ? AppColors.textSecondary
              : AppColors.textPrimary,
          fontSize: dense ? 12 : 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _modeIcon(IconData icon, HearingInputMode mode, {double size = 34}) {
    final selected = _inputMode == mode;
    return Material(
      color: selected ? AppColors.primary : AppColors.fieldFill,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _setMode(mode),
        child: SizedBox(
          width: size,
          height: size * 0.88,
          child: Icon(
            icon,
            size: size * 0.47,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
