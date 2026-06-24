import '../models/sign_letter.dart';

class SignConversionService {
  static const _assetPrefix = 'assets/signs/';

  List<SignLetter> convert(String input) {
    final normalized = input.toUpperCase();
    final buffer = StringBuffer();
    final signs = <SignLetter>[];

    for (final char in normalized.runes) {
      final character = String.fromCharCode(char);

      if (character == ' ') {
        if (buffer.isNotEmpty) {
          signs.addAll(_lettersFromWord(buffer.toString()));
          buffer.clear();
        }
        signs.add(const SignLetter(character: ' ', isSpace: true));
        continue;
      }

      if (_isSupportedLetter(character)) {
        buffer.write(character);
      }
    }

    if (buffer.isNotEmpty) {
      signs.addAll(_lettersFromWord(buffer.toString()));
    }

    return signs;
  }

  String sequenceLabel(List<SignLetter> signs) {
    return signs
        .map((sign) => sign.isSpace ? '·' : sign.character)
        .join(' ');
  }

  List<SignLetter> _lettersFromWord(String word) {
    return word.split('').map((char) {
      return SignLetter(
        character: char,
        assetPath: '$_assetPrefix$char.png',
      );
    }).toList();
  }

  bool _isSupportedLetter(String char) {
    if (char.length != 1) return false;
    final code = char.codeUnitAt(0);
    return code >= 65 && code <= 90;
  }
}
