import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class LanguageSelector extends StatefulWidget {
  const LanguageSelector({super.key});
  @override
  State<LanguageSelector> createState() => _LanguageSelectorState();
}

class _LanguageSelectorState extends State<LanguageSelector> {
  String _selected = 'EN';
  final languages = ['EN', 'اردو', '한국어'];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: languages.map((lang) {
        final isActive = _selected == lang;
        return GestureDetector(
          onTap: () => setState(() => _selected = lang),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: isActive ? AppColors.primary : const Color(0xFFF0F3FF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isActive ? AppColors.primary : const Color(0xFFC5CEFF),
              ),
            ),
            child: Text(
              lang,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : AppColors.primary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}