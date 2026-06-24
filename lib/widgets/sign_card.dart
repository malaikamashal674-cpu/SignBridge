import 'package:flutter/material.dart';

import '../models/sign_letter.dart';
import '../utils/app_colors.dart';

class SignCard extends StatelessWidget {
  final SignLetter sign;
  final bool highlighted;
  final bool compact;
  final bool micro;

  const SignCard({
    super.key,
    required this.sign,
    this.highlighted = false,
    this.compact = false,
    this.micro = false,
  });

  @override
  Widget build(BuildContext context) {
    final cardWidth = micro ? 62.0 : (compact ? 84.0 : 108.0);
    final imageHeight = micro ? 48.0 : (compact ? 72.0 : 88.0);
    final labelSize = micro ? 9.0 : (compact ? 10.0 : 11.0);
    final pad = micro ? 4.0 : (compact ? 8.0 : 10.0);
    final radius = micro ? 10.0 : 18.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: cardWidth,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: highlighted ? AppColors.primary : AppColors.border,
          width: highlighted ? 1.5 : 1,
        ),
        boxShadow: highlighted
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: imageHeight,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(micro ? 8 : 12),
              child: _buildImage(micro),
            ),
          ),
          SizedBox(height: micro ? 2 : 8),
          Text(
            micro ? sign.character : sign.displayLabel,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: labelSize,
              fontWeight: FontWeight.w700,
              color: highlighted ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage(bool micro) {
    if (sign.isSpace) {
      return Container(
        width: double.infinity,
        color: AppColors.surfaceSecondary,
        child: const Icon(
          Icons.space_bar_rounded,
          color: AppColors.textMuted,
          size: 20,
        ),
      );
    }

    if (!sign.hasImage) {
      return _placeholder();
    }

    return Image.asset(
      sign.assetPath!,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      width: double.infinity,
      color: AppColors.surfaceSecondary,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.back_hand_outlined,
            color: AppColors.textMuted,
            size: 26,
          ),
          const SizedBox(height: 4),
          Text(
            sign.character,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
