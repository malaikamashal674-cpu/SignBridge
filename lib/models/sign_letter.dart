class SignLetter {
  final String character;
  final String? assetPath;
  final bool isSpace;

  const SignLetter({
    required this.character,
    this.assetPath,
    this.isSpace = false,
  });

  bool get hasImage => assetPath != null && !isSpace;

  String get displayLabel =>
      isSpace ? 'Space' : 'Letter: $character';
}

enum SlideshowSpeed {
  slow,
  normal,
  fast;

  Duration get interval {
    switch (this) {
      case SlideshowSpeed.slow:
        return const Duration(milliseconds: 1800);
      case SlideshowSpeed.normal:
        return const Duration(milliseconds: 1000);
      case SlideshowSpeed.fast:
        return const Duration(milliseconds: 500);
    }
  }

  String get label {
    switch (this) {
      case SlideshowSpeed.slow:
        return 'Slow';
      case SlideshowSpeed.normal:
        return 'Normal';
      case SlideshowSpeed.fast:
        return 'Fast';
    }
  }
}
