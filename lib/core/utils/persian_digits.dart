import 'package:spoonful/core/l10n/app_strings.dart';

/// Persian digits utility and input normalizer for Spoonful
class PersianDigits {
  PersianDigits._();

  static const Map<String, String> _englishToPersian = {
    '0': '۰',
    '1': '۱',
    '2': '۲',
    '3': '۳',
    '4': '۴',
    '5': '۵',
    '6': '۶',
    '7': '۷',
    '8': '۸',
    '9': '۹',
  };

  static const Map<String, String> _persianToEnglish = {
    '۰': '0',
    '۱': '1',
    '۲': '2',
    '۳': '3',
    '۴': '4',
    '۵': '5',
    '۶': '6',
    '۷': '7',
    '۸': '8',
    '۹': '9',
    // Arabic-Indic digits
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
  };

  /// Converts any string or number to Persian digits (۰-۹).
  /// Replaces '.' with '٫' if [usePersianDecimal] is true.
  static String toPersian(dynamic value, {bool usePersianDecimal = true}) {
    if (value == null) return '';
    String str = value.toString();

    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final char = str[i];
      if (_englishToPersian.containsKey(char)) {
        buffer.write(_englishToPersian[char]);
      } else if (char == '.' && usePersianDecimal) {
        buffer.write('٫');
      } else {
        buffer.write(char);
      }
    }
    return buffer.toString();
  }

  /// Alias for toPersian
  static String format(dynamic value) => toPersian(value);

  /// Formats weight without unit
  static String formatWeightNumber(num? weightKg) =>
      formatWeight(weightKg, showUnit: false);

  /// Formats number with 1 decimal place in Persian digits
  static String formatOneDecimal(num? val) =>
      val == null ? '۰' : toPersian(val.toStringAsFixed(1));

  /// Normalizes user input containing Persian (۰-۹), Arabic (٠-٩) or English digits,
  /// and decimal separators ('٫', ',') into clean ASCII float string ('0-9' with '.').
  static String normalizeInput(String? input) {
    if (input == null) return '';
    String trimmed = input.trim();
    if (trimmed.isEmpty) return '';

    final buffer = StringBuffer();
    for (int i = 0; i < trimmed.length; i++) {
      final char = trimmed[i];
      if (_persianToEnglish.containsKey(char)) {
        buffer.write(_persianToEnglish[char]);
      } else if (char.codeUnitAt(0) >= 48 && char.codeUnitAt(0) <= 57) {
        // ASCII 0-9
        buffer.write(char);
      } else if (char == '٫' || char == ',') {
        buffer.write('.');
      } else if (char == '.') {
        buffer.write('.');
      } else if (char == '-' || char == '−') {
        buffer.write('-');
      }
    }
    return buffer.toString();
  }

  /// Parses input that may contain Persian, Arabic, or English digits and decimal separators
  /// into a [double]. Returns null if invalid.
  static double? parseDouble(String? input) {
    if (input == null) return null;
    final normalized = normalizeInput(input);
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  /// Alias for parseDouble
  static double? parsePersianDouble(String? input) => parseDouble(input);

  /// Parses input into an [int]. Returns null if invalid.
  static int? parseInt(String? input) {
    if (input == null) return null;
    final normalized = normalizeInput(input);
    if (normalized.isEmpty) return null;
    return int.tryParse(normalized);
  }

  /// Formats quantity cleanly (e.g. 1.0 -> "۱", 1.5 -> "۱٫۵", 2.25 -> "۲٫۲۵")
  static String formatQuantity(num? quantity) {
    if (quantity == null) return '۰';
    if (quantity % 1 == 0) {
      return toPersian(quantity.toInt().toString());
    }
    // Limit to 2 decimal places and strip trailing zeros
    String formatted = quantity.toStringAsFixed(2);
    while (formatted.contains('.') && (formatted.endsWith('0') || formatted.endsWith('.'))) {
      formatted = formatted.substring(0, formatted.length - 1);
    }
    return toPersian(formatted);
  }

  /// Formats calorie amount with optional unit. Rounds to nearest whole integer.
  static String formatCalories(num? kcal, {bool showUnit = false}) {
    if (kcal == null) return showUnit ? '۰ ${AppStrings.kcalShort}' : '۰';
    final rounded = kcal.round();
    final persian = toPersian(rounded);
    return showUnit ? '$persian ${AppStrings.kcalShort}' : persian;
  }

  /// Formats macro grams with 1 decimal place if fractional, otherwise integer.
  static String formatMacro(num? grams, {bool showUnit = false}) {
    if (grams == null) return showUnit ? '۰ ${AppStrings.gramUnit}' : '۰';
    String formatted;
    if (grams % 1 == 0) {
      formatted = grams.toInt().toString();
    } else {
      formatted = grams.toStringAsFixed(1);
    }
    final persian = toPersian(formatted);
    return showUnit ? '$persian ${AppStrings.gramUnit}' : persian;
  }

  /// Formats weight in kg with 1 or 2 decimal places.
  static String formatWeight(num? weightKg, {bool showUnit = true}) {
    if (weightKg == null) return showUnit ? '۰ ${AppStrings.weightKgUnit}' : '۰';
    String formatted;
    if (weightKg % 1 == 0) {
      formatted = weightKg.toInt().toString();
    } else {
      formatted = weightKg.toStringAsFixed(1);
    }
    final persian = toPersian(formatted);
    return showUnit ? '$persian ${AppStrings.weightKgUnit}' : persian;
  }
}
