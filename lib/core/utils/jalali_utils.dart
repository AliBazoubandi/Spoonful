import 'package:shamsi_date/shamsi_date.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';

/// Comprehensive Jalali calendar utility for Spoonful
/// Built on top of `shamsi_date`.
class JalaliUtils {
  JalaliUtils._();

  static const List<String> monthNames = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  static const List<String> weekDayNames = [
    'شنبه',
    'یکشنبه',
    'دوشنبه',
    'سه‌شنبه',
    'چهارشنبه',
    'پنجشنبه',
    'جمعه',
  ];

  static const List<String> weekDayShortNames = [
    'ش',
    'ی',
    'د',
    'س',
    'چ',
    'پ',
    'ج',
  ];

  /// Returns current date as Jalali
  static Jalali now() => Jalali.now();

  /// Returns yesterday's date as Jalali
  static Jalali yesterday() => now().addDays(-1);

  /// Formats date to standard day, month, year
  static String formatDate(Jalali j) => formatDayMonthYear(j);

  /// Converts a [DateTime] (Gregorian) to [Jalali]
  static Jalali fromDateTime(DateTime dt) {
    return Jalali.fromDateTime(dt);
  }

  /// Converts a [Jalali] date to [DateTime] (Gregorian)
  static DateTime toDateTime(Jalali j) {
    return j.toDateTime();
  }

  /// Formats a date into ISO standard Gregorian string: "YYYY-MM-DD"
  /// This is stored in SQLite for indexed searching and ordering.
  static String toIsoDate(DateTime dt) {
    final year = dt.year.toString().padLeft(4, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Formats a [Jalali] date into ISO standard Gregorian string: "YYYY-MM-DD"
  static String toIsoDateFromJalali(Jalali j) {
    return toIsoDate(j.toDateTime());
  }

  /// Parses an ISO standard Gregorian string ("YYYY-MM-DD") to [Jalali].
  /// Throws [FormatException] if the string is invalid or cannot be parsed.
  static Jalali fromIsoDate(String isoString) {
    final result = tryFromIsoDate(isoString);
    if (result == null) {
      throw FormatException('Invalid ISO date string: $isoString');
    }
    return result;
  }

  /// Tries to parse an ISO standard Gregorian string ("YYYY-MM-DD") to [Jalali].
  /// Returns null on invalid format or null/empty input.
  static Jalali? tryFromIsoDate(String? isoString) {
    if (isoString == null || isoString.isEmpty) return null;
    final parts = isoString.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    try {
      final dt = DateTime(year, month, day);
      if (dt.year != year || dt.month != month || dt.day != day) return null;
      return Jalali.fromDateTime(dt);
    } catch (_) {
      return null;
    }
  }

  /// Returns Persian month name (1-indexed: 1 = فروردین, 12 = اسفند)
  static String getMonthName(int month) {
    if (month < 1 || month > 12) return '';
    return monthNames[month - 1];
  }

  /// Returns Persian weekday name from Jalali day of week
  /// `shamsi_date` Jalali.weekDay: 1 is Saturday (شنبه) to 7 is Friday (جمعه).
  static String getWeekDayName(int weekDay) {
    if (weekDay < 1 || weekDay > 7) return '';
    return weekDayNames[weekDay - 1];
  }

  /// Formats full date with weekday, day, month and year:
  /// e.g. "شنبه، ۲۹ شهریور ۱۴۰۵"
  static String formatFullDate(Jalali j) {
    final weekDay = getWeekDayName(j.weekDay);
    final day = PersianDigits.toPersian(j.day);
    final month = getMonthName(j.month);
    final year = PersianDigits.toPersian(j.year);
    return '$weekDay، $day $month $year';
  }

  /// Formats date without weekday:
  /// e.g. "۲۹ شهریور ۱۴۰۵"
  static String formatDayMonthYear(Jalali j) {
    final day = PersianDigits.toPersian(j.day);
    final month = getMonthName(j.month);
    final year = PersianDigits.toPersian(j.year);
    return '$day $month $year';
  }

  /// Formats month and year:
  /// e.g. "شهریور ۱۴۰۵"
  static String formatMonthYear(Jalali j) {
    final month = getMonthName(j.month);
    final year = PersianDigits.toPersian(j.year);
    return '$month $year';
  }

  /// Formats short numerical Jalali date:
  /// e.g. "۱۴۰۵/۰۶/۲۹"
  static String formatShortDate(Jalali j) {
    final year = PersianDigits.toPersian(j.year);
    final month = PersianDigits.toPersian(j.month.toString().padLeft(2, '0'));
    final day = PersianDigits.toPersian(j.day.toString().padLeft(2, '0'));
    return '$year/$month/$day';
  }

  /// Formats relative date: "امروز", "دیروز", "فردا", or full date
  static String formatRelativeDate(Jalali j, {Jalali? reference}) {
    final ref = reference ?? Jalali.now();
    final diffDays = j.toDateTime().difference(ref.toDateTime()).inDays;

    if (isSameDay(j, ref)) {
      return AppStrings.today;
    } else if (diffDays == -1 || isSameDay(j, ref.addDays(-1))) {
      return AppStrings.yesterday;
    } else if (diffDays == 1 || isSameDay(j, ref.addDays(1))) {
      return AppStrings.tomorrow;
    } else {
      return formatFullDate(j);
    }
  }

  /// Checks if two Jalali dates represent the same day
  static bool isSameDay(Jalali a, Jalali b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
