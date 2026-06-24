import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/conversation_message.dart';
import '../services/app_settings_store.dart';
import '../services/asl_camera_controller.dart';
import '../services/history_store.dart';
import '../services/sign_conversion_service.dart';
import '../services/speech_service.dart';
import '../utils/app_colors.dart';
import '../utils/responsive_layout.dart';
import '../widgets/asl_camera_panel.dart';
import '../widgets/conversation_input_panel.dart';
import '../widgets/conversation_pending_bar.dart';
import '../widgets/conversation_message_bubble.dart';

class ConversationModeScreen extends StatefulWidget {
  const ConversationModeScreen({super.key});

  @override
  State<ConversationModeScreen> createState() => _ConversationModeScreenState();
}

class _ConversationModeScreenState extends State<ConversationModeScreen> {
  static const _confirmDurationMs = 1750;
  static const _highConfidenceThreshold = 50.0;

  final AslCameraController _cameraController = AslCameraController();
  final SpeechService _speechService = SpeechService();
  final SignConversionService _signConversion = SignConversionService();
  final FlutterTts _tts = FlutterTts();
  final AppSettingsStore _settings = AppSettingsStore.instance;
  final ScrollController _transcriptScroll = ScrollController();

  final List<ConversationMessage> _messages = [];
  String? _pendingPhrase;
  String? _pendingConfidence;
  Timer? _confirmTimer;
  int _confirmElapsedMs = 0;
  bool _mirrorBottom = true;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _settings.addListener(_onSettingsChanged);
    _cameraController.addListener(_onCameraChanged);
    _init();
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  void _onCameraChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _init() async {
    await _settings.load();
    await HistoryStore.instance.load();
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    await _cameraController.initialize();
    if (mounted) setState(() {});
  }

  bool _isHighConfidence(String? confidence) {
    if (confidence == null || confidence.isEmpty) return true;
    final value = double.tryParse(confidence.replaceAll('%', '').trim());
    if (value == null) return true;
    return value >= _highConfidenceThreshold;
  }

  void _sendDeafPhrase() {
    final phrase = _cameraController.confirmedText.trim();
    if (phrase.isEmpty) return;

    final confidence = _cameraController.debugConfidence;
    if (_isHighConfidence(confidence)) {
      _cameraController.takeConfirmedPhrase();
      _commitDeafMessage(phrase, confidence);
      return;
    }

    setState(() {
      _pendingPhrase = phrase;
      _pendingConfidence = confidence;
      _confirmElapsedMs = 0;
    });
    _startConfirmTimer();
  }

  void _startConfirmTimer() {
    _confirmTimer?.cancel();
    _confirmTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      _confirmElapsedMs += 50;
      if (_confirmElapsedMs >= _confirmDurationMs) {
        timer.cancel();
        _commitPendingPhrase();
        return;
      }
      setState(() {});
    });
  }

  void _commitPendingPhrase() {
    _confirmTimer?.cancel();
    if (_pendingPhrase == null) return;

    final phrase = _pendingPhrase!;
    final confidence = _pendingConfidence;
    _cameraController.takeConfirmedPhrase();

    setState(() {
      _pendingPhrase = null;
      _pendingConfidence = null;
      _confirmElapsedMs = 0;
    });
    _commitDeafMessage(phrase, confidence);
  }

  void _discardPendingPhrase() {
    _confirmTimer?.cancel();
    setState(() {
      _pendingPhrase = null;
      _pendingConfidence = null;
      _confirmElapsedMs = 0;
    });
  }

  Future<void> _editPendingPhrase() async {
    if (_pendingPhrase == null) return;
    _confirmTimer?.cancel();

    final controller = TextEditingController(text: _pendingPhrase);
    final edited = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit phrase'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Correct detected text',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (!mounted || edited == null) {
      _startConfirmTimer();
      return;
    }

    if (edited.isEmpty) {
      _discardPendingPhrase();
      _cameraController.takeConfirmedPhrase();
      return;
    }

    _cameraController.takeConfirmedPhrase();
    final confidence = _pendingConfidence;
    setState(() {
      _pendingPhrase = null;
      _pendingConfidence = null;
      _confirmElapsedMs = 0;
    });
    _commitDeafMessage(edited, confidence);
  }

  Future<void> _commitDeafMessage(String text, String? confidence) async {
    final message = ConversationMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      text: text,
      side: ConversationSide.deaf,
      inputMethod: ConversationInputMethod.camera,
      timestamp: DateTime.now(),
      confidence: confidence,
    );

    setState(() => _messages.add(message));
    _scrollToLatest();

    await HistoryStore.instance.addConversationMessage(
      text: text,
      messageSide: 'deaf',
      inputMethod: 'camera',
      confidence: confidence,
    );

    if (_settings.textToSpeechEnabled && _settings.autoDetectEnabled) {
      await _speak(text);
    }
  }

  Future<void> _submitHearingMessage(
    (String text, ConversationInputMethod method) payload,
  ) async {
    final text = payload.$1.trim();
    if (text.isEmpty) return;

    final method = payload.$2;
    final signs = _signConversion.convert(text);
    final message = ConversationMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      text: text,
      side: ConversationSide.hearing,
      inputMethod: method,
      timestamp: DateTime.now(),
      signs: signs,
    );

    setState(() => _messages.add(message));
    _scrollToLatest();

    await HistoryStore.instance.addConversationMessage(
      text: text,
      messageSide: 'hearing',
      inputMethod: method == ConversationInputMethod.mic ? 'mic' : 'keyboard',
      signSequence: _signConversion.sequenceLabel(signs),
    );
  }

  Future<void> _speak(String text) async {
    if (text.isEmpty || _isSpeaking) return;
    _isSpeaking = true;
    try {
      await _tts.setLanguage('en-US');
      await _tts.speak(text);
    } finally {
      _isSpeaking = false;
    }
  }

  void _toggleMessageSigns(String id) {
    setState(() {
      final index = _messages.indexWhere((m) => m.id == id);
      if (index < 0) return;
      _messages[index] = _messages[index].copyWith(
        showSigns: !_messages[index].showSigns,
      );
    });
  }

  void _clearConversation() {
    _confirmTimer?.cancel();
    setState(() {
      _messages.clear();
      _pendingPhrase = null;
      _pendingConfidence = null;
      _confirmElapsedMs = 0;
    });
    _cameraController.clearConfirmedText();
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_transcriptScroll.hasClients) return;
      _transcriptScroll.animateTo(
        _transcriptScroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _confirmTimer?.cancel();
    _settings.removeListener(_onSettingsChanged);
    _cameraController.removeListener(_onCameraChanged);
    _speechService.dispose();
    _cameraController.dispose();
    _transcriptScroll.dispose();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Conversation Mode',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: 'Clear conversation',
            onPressed: _messages.isEmpty && _pendingPhrase == null
                ? null
                : _clearConversation,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final media = MediaQuery.of(context);
          final orientation = media.orientation;
          final keyboardOpen = media.viewInsets.bottom > 80;
          final textScale = media.textScaler.scale(1);
          final layout = AppLayoutInfo.fromConstraints(
            constraints,
            orientation,
            textScale: textScale,
          );

          if (layout.useConversationSideBySide) {
            return _buildSideBySideLayout(layout, keyboardOpen);
          }
          if (layout.useTableModeLayout(_mirrorBottom)) {
            return _buildTableModeLayout(layout, keyboardOpen);
          }
          if (layout.useConversationScroll(soloMode: !_mirrorBottom)) {
            return _buildScrollableSoloLayout(layout, constraints, keyboardOpen);
          }
          return _buildSoloModeLayout(layout, keyboardOpen);
        },
      ),
    );
  }

  Widget _buildTableModeLayout(AppLayoutInfo layout, bool keyboardOpen) {
    final zones = ConversationZoneFlex.table(keyboardOpen: keyboardOpen);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: zones.deaf,
          child: _buildRotatedHalf(
            _buildDeafSection(
              layout,
              minimized: true,
              seatHint: 'Camera toward you',
            ),
          ),
        ),
        if (_pendingPhrase != null && !keyboardOpen) _buildPendingBar(),
        Expanded(
          flex: zones.transcript,
          child: _buildRotatedHalf(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTranscriptDivider(tableMode: true, slim: true),
                Expanded(child: _buildTranscript(deafView: true, compact: true)),
              ],
            ),
          ),
        ),
        Expanded(
          flex: zones.hearing,
          child: _buildRotatedHalf(
            _buildHearingSection(
              layout: layout,
              keyboardOpen: keyboardOpen,
              mirrored: false,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSoloModeLayout(AppLayoutInfo layout, bool keyboardOpen) {
    final zones = ConversationZoneFlex.solo(keyboardOpen: keyboardOpen);

    return Column(
      children: [
        Expanded(
          flex: zones.deaf,
          child: _buildDeafSection(layout, minimized: keyboardOpen),
        ),
        if (_pendingPhrase != null && !keyboardOpen) _buildPendingBar(),
        _buildTranscriptDivider(slim: true),
        Expanded(
          flex: zones.transcript,
          child: _buildTranscript(compact: true),
        ),
        Expanded(
          flex: zones.hearing,
          child: _buildHearingSection(
            layout: layout,
            keyboardOpen: keyboardOpen,
          ),
        ),
      ],
    );
  }

  Widget _buildScrollableSoloLayout(
    AppLayoutInfo layout,
    BoxConstraints constraints,
    bool keyboardOpen,
  ) {
    final h = constraints.maxHeight;
    final deafH = (h * 0.28).clamp(110.0, 200.0);
    final transcriptH = (h * 0.38).clamp(120.0, 260.0);
    final hearingH = (h * 0.22).clamp(100.0, 160.0);

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: Column(
          children: [
            SizedBox(
              height: keyboardOpen ? 100 : deafH,
              child: _buildDeafSection(layout, minimized: true),
            ),
            if (_pendingPhrase != null) _buildPendingBar(),
            _buildTranscriptDivider(slim: true),
            SizedBox(
              height: keyboardOpen ? 100 : transcriptH,
              child: _buildTranscript(compact: true),
            ),
            SizedBox(
              height: keyboardOpen ? 120 : hearingH,
              child: _buildHearingSection(
                layout: layout,
                keyboardOpen: keyboardOpen,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSideBySideLayout(AppLayoutInfo layout, bool keyboardOpen) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 5,
          child: Column(
            children: [
              Expanded(
                child: _buildDeafSection(layout, minimized: keyboardOpen),
              ),
              _buildTranscriptDivider(),
              if (_pendingPhrase != null && !keyboardOpen) _buildPendingBar(),
              Expanded(
                flex: 3,
                child: _buildHearingSection(
                  layout: layout,
                  keyboardOpen: keyboardOpen,
                ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1, color: AppColors.border),
        Expanded(
          flex: 4,
          child: Column(
            children: [
              if (_pendingPhrase != null && !keyboardOpen) _buildPendingBar(),
              Expanded(child: _buildTranscript(compact: true)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRotatedHalf(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ClipRect(
          child: Transform.rotate(
            angle: math.pi,
            alignment: Alignment.center,
            child: SizedBox(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              child: child,
            ),
          ),
        );
      },
    );
  }

  Widget _buildDeafSection(
    AppLayoutInfo layout, {
    bool minimized = false,
    String? seatHint,
  }) {
    return ColoredBox(
      color: AppColors.darkBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.videocam_rounded,
                        color: Colors.white70, size: 16),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Deaf / Mute side',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_settings.showConfidenceEnabled &&
                        _cameraController.debugConfidence.isNotEmpty)
                      Text(
                        _cameraController.debugConfidence,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                if (seatHint != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2, left: 22),
                    child: Text(
                      seatHint,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AslCameraPanel(
              controller: _cameraController,
              compact: minimized || layout.isCompactHeight,
              minimalControls: minimized,
              captionFontSize: minimized
                  ? 20
                  : layout.conversationCaptionSize(
                      layout.useConversationSideBySide,
                    ),
              showControls: true,
              onSendPhrase: _sendDeafPhrase,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTranscriptDivider({bool tableMode = false, bool slim = false}) {
    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: slim ? 4 : 6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tableMode && !slim)
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '↑ Deaf / Camera',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Hearing ↓',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          if (tableMode && slim)
            const Padding(
              padding: EdgeInsets.only(bottom: 2),
              child: Text(
                'Conversation',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Row(
            children: [
              const Expanded(child: Divider(color: AppColors.border, height: 1)),
              const SizedBox(width: 6),
              Material(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _mirrorBottom = !_mirrorBottom),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: slim ? 8 : 10,
                      vertical: slim ? 4 : 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _mirrorBottom
                              ? Icons.screen_rotation_alt_rounded
                              : Icons.vertical_align_center_rounded,
                          size: slim ? 14 : 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _mirrorBottom ? 'Table' : 'Solo',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: slim ? 10 : 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Expanded(child: Divider(color: AppColors.border, height: 1)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPendingBar() {
    final remaining = _confirmDurationMs - _confirmElapsedMs;
    final seconds = (remaining / 1000).clamp(0, 99).toStringAsFixed(1);

    return ConversationPendingBar(
      phrase: _pendingPhrase ?? '',
      progress: _confirmElapsedMs / _confirmDurationMs,
      countdownLabel: '${seconds}s',
      onConfirm: _commitPendingPhrase,
      onDiscard: _discardPendingPhrase,
      onEdit: _editPendingPhrase,
    );
  }

  Widget _buildTranscript({bool deafView = false, bool compact = false}) {
    return Container(
      color: AppColors.background,
      child: _messages.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  deafView
                      ? 'Messages & sign strips appear here'
                      : 'Start signing or speaking to begin',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          : ListView.builder(
              controller: _transcriptScroll,
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 2),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return ConversationMessageBubble(
                  message: message,
                  compact: compact,
                  autoShowHearingSigns: deafView,
                  onToggleSigns: message.side == ConversationSide.hearing
                      ? () => _toggleMessageSigns(message.id)
                      : null,
                );
              },
            ),
    );
  }

  Widget _buildHearingSection({
    required AppLayoutInfo layout,
    bool keyboardOpen = false,
    bool mirrored = false,
  }) {
    final shouldMirror =
        mirrored && _mirrorBottom && !layout.useConversationSideBySide;

    return ConversationInputPanel(
      mirrored: shouldMirror,
      compact: true,
      speechService: _speechService,
      onSubmit: _submitHearingMessage,
    );
  }
}
