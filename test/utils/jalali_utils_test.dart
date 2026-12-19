import 'package:flutter_test/flutter_test.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';

void main() {
  group('JalaliUtils Tests', () {
    test('Converts Gregorian to Jalali correctly for Nowruz boundary', () {
      // 2024-03-20 was 1403-01-01 (Nowruz)
      final dtNowruz2024 = DateTime(2024, 3, 20);
      final jalaliNowruz2024 = JalaliUtils.fromDateTime(dtNowruz2024);
      expect(jalaliNowruz2024.year, 1403);
      expect(jalaliNowruz2024.month, 1);
      expect(jalaliNowruz2024.day, 1);

      // And back to Gregorian
      final backToGreg = JalaliUtils.toDateTime(jalaliNowruz2024);
      expect(backToGreg.year, 2024);
      expect(backToGreg.month, 3);
      expect(backToGreg.day, 20);
    });

    test('Converts leap year end of Esfand', () {
      // 1403 is a leap year in Jalali (Esfand has 30 days)
      // 1403-12-30 corresponds to 2025-03-20
      final jLeap = Jalali(1403, 12, 30);
      final gLeap = JalaliUtils.toDateTime(jLeap);
      expect(gLeap.year, 2025);
      expect(gLeap.month, 3);
      expect(gLeap.day, 20);

      final backToJalali = JalaliUtils.fromDateTime(gLeap);
      expect(backToJalali.year, 1403);
      expect(backToJalali.month, 12);
      expect(backToJalali.day, 30);
    });

    test('Formats and parses ISO Gregorian date strings', () {
      final dt = DateTime(2026, 9, 20);
      final iso = JalaliUtils.toIsoDate(dt);
      expect(iso, '2026-09-20');

      final jalaliParsed = JalaliUtils.fromIsoDate(iso);
      expect(jalaliParsed.year, 1405);
      expect(jalaliParsed.month, 6);
      expect(jalaliParsed.day, 29);

      // Throws on bad input
      expect(() => JalaliUtils.fromIsoDate('invalid-date'), throwsFormatException);
      expect(() => JalaliUtils.fromIsoDate('2026-15-40'), throwsFormatException);
      expect(JalaliUtils.tryFromIsoDate('invalid-date'), isNull);
      expect(JalaliUtils.tryFromIsoDate(''), isNull);
      expect(JalaliUtils.tryFromIsoDate('2026-09-20'), isNotNull);
    });

    test('Correct weekday naming starting with Saturday as شنبه', () {
      // 2026-09-19 was Saturday (1405-06-28)
      final dtSat = DateTime(2026, 9, 19);
      final jSat = JalaliUtils.fromDateTime(dtSat);
      expect(jSat.weekDay, 1);
      expect(JalaliUtils.getWeekDayName(jSat.weekDay), 'شنبه');

      // Friday is جمعه (weekDay 7)
      final dtFri = DateTime(2026, 9, 25);
      final jFri = JalaliUtils.fromDateTime(dtFri);
      expect(jFri.weekDay, 7);
      expect(JalaliUtils.getWeekDayName(jFri.weekDay), 'جمعه');
    });

    test('Formats full date in Persian with Persian digits', () {
      final j = Jalali(1405, 6, 29); // 2026-09-20, Sunday (یکشنبه)
      final full = JalaliUtils.formatFullDate(j);
      expect(full, contains('یکشنبه'));
      expect(full, contains('۲۹'));
      expect(full, contains('شهریور'));
      expect(full, contains('۱۴۰۵'));
    });

    test('Handles relative date formatting (today, yesterday, tomorrow)', () {
      final today = Jalali(1405, 6, 29);
      final yesterday = Jalali(1405, 6, 28);
      final tomorrow = Jalali(1405, 6, 30);

      expect(JalaliUtils.formatRelativeDate(today, reference: today), 'امروز');
      expect(JalaliUtils.formatRelativeDate(yesterday, reference: today), 'دیروز');
      expect(JalaliUtils.formatRelativeDate(tomorrow, reference: today), 'فردا');
    });
  });
}
