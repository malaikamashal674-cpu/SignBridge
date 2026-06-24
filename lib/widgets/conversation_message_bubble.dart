import 'package:flutter/material.dart';

import '../models/conversation_message.dart';
import '../utils/app_colors.dart';
import 'sign_sequence_strip.dart';

class ConversationMessageBubble extends StatelessWidget {
  final ConversationMessage message;
  final VoidCallback? onToggleSigns;
  final bool autoShowHearingSigns;
  final bool compact;

  const ConversationMessageBubble({
    super.key,
    required this.message,
    this.onToggleSigns,
    this.autoShowHearingSigns = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDeaf = message.side == ConversationSide.deaf;
    final bubbleColor =
        isDeaf ? AppColors.primary : AppColors.surfaceSecondary;
    final textColor = isDeaf ? Colors.white : AppColors.textPrimary;
    final showSignStrip = message.side == ConversationSide.hearing &&
        message.signs != null &&
        message.signs!.isNotEmpty &&
        (message.showSigns || autoShowHearingSigns);
    final showSignToggle = message.side == ConversationSide.hearing &&
        onToggleSigns != null &&
        !autoShowHearingSigns;

    final sideMargin = compact ? 8.0 : (isDeaf ? 0.0 : 36.0);
    final maxWidth = compact ? double.infinity : MediaQuery.sizeOf(context).width * 0.78;

    return Align(
      alignment: isDeaf ? Alignment.centerLeft : Alignment.centerRight,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        margin: EdgeInsets.only(
          left: isDeaf ? 0 : sideMargin,
          right: isDeaf ? sideMargin : 0,
          bottom: compact ? 6 : 10,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment:
                isDeaf ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 10 : 14,
                  vertical: compact ? 7 : 10,
                ),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(14),
                    topRight: const Radius.circular(14),
                    bottomLeft: Radius.circular(isDeaf ? 4 : 14),
                    bottomRight: Radius.circular(isDeaf ? 14 : 4),
                  ),
                  border: isDeaf ? null : Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message.text,
                      maxLines: compact ? 3 : null,
                      overflow: compact ? TextOverflow.ellipsis : null,
                      style: TextStyle(
                        color: textColor,
                        fontSize: compact ? 12 : 14,
                        fontWeight: message.isLowConfidence
                            ? FontWeight.w500
                            : FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    SizedBox(height: compact ? 4 : 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _inputIcon(message.inputMethod),
                          size: 11,
                          color: isDeaf
                              ? Colors.white70
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatTime(message.timestamp),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: isDeaf
                                ? Colors.white70
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (showSignToggle)
                TextButton(
                  onPressed: onToggleSigns,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    message.showSigns ? 'Hide signs' : 'Show signs',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (showSignStrip)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: SignSequenceStrip(
                    signs: message.signs!,
                    compact: true,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _inputIcon(ConversationInputMethod method) {
    switch (method) {
      case ConversationInputMethod.camera:
        return Icons.videocam_rounded;
      case ConversationInputMethod.mic:
        return Icons.mic_rounded;
      case ConversationInputMethod.keyboard:
        return Icons.keyboard_rounded;
    }
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
