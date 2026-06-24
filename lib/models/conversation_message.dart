import 'sign_letter.dart';

enum ConversationSide { deaf, hearing }

enum ConversationInputMethod { camera, mic, keyboard }

class ConversationMessage {
  final String id;
  final String text;
  final ConversationSide side;
  final ConversationInputMethod inputMethod;
  final DateTime timestamp;
  final String? confidence;
  final List<SignLetter>? signs;
  final bool showSigns;

  const ConversationMessage({
    required this.id,
    required this.text,
    required this.side,
    required this.inputMethod,
    required this.timestamp,
    this.confidence,
    this.signs,
    this.showSigns = false,
  });

  bool get isLowConfidence {
    if (confidence == null || confidence!.isEmpty) return false;
    final value = double.tryParse(confidence!.replaceAll('%', '').trim());
    return value != null && value < 50;
  }

  ConversationMessage copyWith({
    bool? showSigns,
    List<SignLetter>? signs,
  }) {
    return ConversationMessage(
      id: id,
      text: text,
      side: side,
      inputMethod: inputMethod,
      timestamp: timestamp,
      confidence: confidence,
      signs: signs ?? this.signs,
      showSigns: showSigns ?? this.showSigns,
    );
  }
}
