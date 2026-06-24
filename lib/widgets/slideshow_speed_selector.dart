import 'package:flutter/material.dart';

import '../models/sign_letter.dart';
import '../utils/app_colors.dart';

class SlideshowSpeedSelector extends StatelessWidget {
  final SlideshowSpeed value;
  final ValueChanged<SlideshowSpeed> onChanged;

  const SlideshowSpeedSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: SlideshowSpeed.values.map((speed) {
        final selected = speed == value;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(speed.label),
            selected: selected,
            onSelected: (_) => onChanged(speed),
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
            selectedColor: AppColors.primary,
            backgroundColor: AppColors.surface,
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        );
      }).toList(),
    );
  }
}
