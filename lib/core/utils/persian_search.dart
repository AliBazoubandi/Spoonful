/// Utility for Persian search text normalization
/// Normalizes ي→ی, ك→ک, removes diacritics/harakat, tatweel, ZWNJ,
/// and handles case-insensitivity.
class PersianSearch {
  PersianSearch._();

  // Regex to remove Arabic/Persian diacritics (fathah, dammah, kasrah, tanwin, shaddah, sukun)
  static final RegExp _diacriticsRegExp = RegExp(
    r'[\u064B-\u0652\u0656-\u065F\u0670]',
  );

  /// Normalizes a string for Persian search queries and indexed food names.
  static String normalize(String? input) {
    if (input == null) return '';
    String text = input.trim();
    if (text.isEmpty) return '';

    // 1. Lowercase Latin characters
    text = text.toLowerCase();

    // 2. Remove Tatweel / Kashida (ـ)
    text = text.replaceAll('\u0640', '');

    // 3. Remove Zero-Width Non-Joiner (ZWNJ \u200C) and Zero-Width Joiner (\u200D)
    text = text.replaceAll('\u200C', '');
    text = text.replaceAll('\u200D', '');

    // 4. Remove diacritics / harakat
    text = text.replaceAll(_diacriticsRegExp, '');

    // 5. Letter transformations to standard Persian
    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      final char = text[i];
      switch (char) {
        // Arabic Yeh variants to Persian Yeh (ی)
        case '\u064A': // ي
        case '\u0649': // ى
        case '\u0626': // ئ
          buffer.write('\u06CC'); // ی
          break;

        // Arabic Kaf to Persian Keheh (ک)
        case '\u0643': // ك
          buffer.write('\u06A9'); // ک
          break;

        // Alef variants to plain Alef (ا)
        case '\u0622': // آ
        case '\u0623': // أ
        case '\u0625': // إ
        case '\u0671': // ٱ
          buffer.write('\u0627'); // ا
          break;

        // Ta Marbuta to Heh (ه)
        case '\u0629': // ة
          buffer.write('\u0647'); // ه
          break;

        // Arabic Vav with hamza
        case '\u0624': // ؤ
          buffer.write('\u0648'); // و
          break;

        // Persian / Arabic digits to English digits for consistent search
        case '۰':
        case '٠':
          buffer.write('0');
          break;
        case '۱':
        case '١':
          buffer.write('1');
          break;
        case '۲':
        case '٢':
          buffer.write('2');
          break;
        case '۳':
        case '٣':
          buffer.write('3');
          break;
        case '۴':
        case '٤':
          buffer.write('4');
          break;
        case '۵':
        case '٥':
          buffer.write('5');
          break;
        case '۶':
        case '٦':
          buffer.write('6');
          break;
        case '۷':
        case '٧':
          buffer.write('7');
          break;
        case '۸':
        case '٨':
          buffer.write('8');
          break;
        case '۹':
        case '٩':
          buffer.write('9');
          break;

        default:
          buffer.write(char);
      }
    }

    // Collapse multiple whitespace
    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Checks if [target] matches [query] using normalized Persian comparison.
  static bool matches(String target, String query) {
    if (query.trim().isEmpty) return true;
    final normalizedTarget = normalize(target);
    final normalizedQuery = normalize(query);
    return normalizedTarget.contains(normalizedQuery);
  }
}
