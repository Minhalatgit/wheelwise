import 'package:intl/intl.dart';

/// Date helpers shared by every feature. Pass `context.l10n.localeName` as
/// [locale] in the presentation layer.
abstract final class AppDateFormat {
  /// e.g. "Dec 3, 2026".
  static String day(DateTime date, String locale) =>
      DateFormat.yMMMd(locale).format(date);

  /// e.g. "Dec 2026".
  static String month(DateTime date, String locale) =>
      DateFormat.yMMM(locale).format(date);

  /// e.g. "4:05 PM".
  static String time(DateTime date, String locale) =>
      DateFormat.jm(locale).format(date);
}

/// Conversions for Postgres `date` columns, which have no time or time zone.
abstract final class DateOnly {
  static final _iso = DateFormat('yyyy-MM-dd');

  /// [date] at local midnight.
  static DateTime of(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// The first day of [date]'s month, at local midnight.
  static DateTime monthOf(DateTime date) => DateTime(date.year, date.month);

  /// `yyyy-MM-dd`, for sending to Supabase.
  static String toIso(DateTime date) => _iso.format(date);

  /// Parses a `yyyy-MM-dd` value from Supabase as local midnight.
  static DateTime parse(String value) => of(DateTime.parse(value));
}
