import 'package:flutter/material.dart';

import '../models/sign_letter.dart';
import '../utils/app_colors.dart';
import 'sign_card.dart';

/// Horizontal strip — ~3 cards visible, scroll for more. Fixed height.
class SignSequenceStrip extends StatelessWidget {
  final List<SignLetter> signs;
  final bool compact;

  const SignSequenceStrip({
    super.key,
    required this.signs,
    this.compact = true,
  });

  static const double _stripHeight = 82;
  static const double _cardWidth = 62;

  @override
  Widget build(BuildContext context) {
    if (signs.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: _stripHeight,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          itemCount: signs.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (context, index) {
            return SizedBox(
              width: _cardWidth,
              child: SignCard(
                sign: signs[index],
                compact: true,
                micro: compact,
              ),
            );
          },
        ),
      ),
    );
  }
}
