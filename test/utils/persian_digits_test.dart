import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/core/utils/persian_digits.dart';

void main() {
  group('PersianDigits Tests', () {
    test('Converts English digits to Persian digits correctly', () {
      expect(PersianDigits.toPersian('1234567890'), '۱۲۳۴۵۶۷۸۹۰');
      expect(PersianDigits.toPersian(42), '۴۲');
      expect(PersianDigits.toPersian(1500), '۱۵۰۰');
      expect(PersianDigits.toPersian(12.5), '۱۲٫۵');
    });

    test('Normalizes Persian and Arabic input digits to ASCII float', () {
      // Persian digits ۰-۹
      expect(PersianDigits.normalizeInput('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
      expect(PersianDigits.normalizeInput('۸۹'), '89');
      expect(PersianDigits.normalizeInput('۱۲۳٫۴۵'), '123.45');
      // Arabic digits ٠-٩
      expect(PersianDigits.normalizeInput('٠١٢٣٤٥٦٧٨٩'), '0123456789');
      expect(PersianDigits.normalizeInput('٨٩'), '89');
      expect(PersianDigits.normalizeInput('١٢٣.٤٥'), '123.45');
      // Comma separator
      expect(PersianDigits.normalizeInput('۱,۵'), '1.5');
      // Mixed input with whitespace
      expect(PersianDigits.normalizeInput('  ۲۵۰  '), '250');
    });

    test('Parses Persian double accurately', () {
      expect(PersianDigits.parseDouble('۰۱۲۳۴۵۶۷۸۹'), 123456789.0);
      expect(PersianDigits.parseDouble('۸۹'), 89.0);
      expect(PersianDigits.parseDouble('۸۹٫۵'), 89.5);
      expect(PersianDigits.parseDouble('٨٩.٥'), 89.5);
      expect(PersianDigits.parseDouble('۱۲۳٫۵'), 123.5);
      expect(PersianDigits.parseDouble('۰٫۷۵'), 0.75);
      expect(PersianDigits.parseDouble('۱,۵'), 1.5);
      expect(PersianDigits.parseDouble('150.25'), 150.25);
      expect(PersianDigits.parseDouble('abc'), isNull);
    });

    test('Parses Persian int accurately', () {
      expect(PersianDigits.parseInt('۱۵۰۰'), 1500);
      expect(PersianDigits.parseInt('۰'), 0);
      expect(PersianDigits.parseInt('٤٢'), 42);
    });

    test('Formats calories cleanly', () {
      expect(PersianDigits.formatCalories(2150.3), '۲۱۵۰');
      expect(PersianDigits.formatCalories(2150, showUnit: true), '۲۱۵۰ کالری');
    });

    test('Formats macros cleanly', () {
      expect(PersianDigits.formatMacro(25.0), '۲۵');
      expect(PersianDigits.formatMacro(25.5), '۲۵٫۵');
      expect(PersianDigits.formatMacro(25.5, showUnit: true), '۲۵٫۵ گرم');
    });

    test('Formats quantities without trailing decimals', () {
      expect(PersianDigits.formatQuantity(1.0), '۱');
      expect(PersianDigits.formatQuantity(1.5), '۱٫۵');
      expect(PersianDigits.formatQuantity(2.25), '۲٫۲۵');
    });
  });
}
