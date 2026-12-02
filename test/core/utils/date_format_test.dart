import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wheelwise/core/utils/date_format.dart';

void main() {
  final date = DateTime(2026, 12, 3, 16, 5);

  // In the app, flutter_localizations loads locale data; plain tests must.
  setUpAll(() => initializeDateFormatting('en'));

  group('AppDateFormat', () {
    test('day', () => expect(AppDateFormat.day(date, 'en'), 'Dec 3, 2026'));
    test('month', () => expect(AppDateFormat.month(date, 'en'), 'Dec 2026'));
    test('time', () {
      expect(AppDateFormat.time(date, 'en'), matches(RegExp(r'^4:05\sPM$')));
    });
  });

  group('DateOnly', () {
    test('of drops the time', () {
      expect(DateOnly.of(date), DateTime(2026, 12, 3));
    });

    test('monthOf returns the first day of the month', () {
      expect(DateOnly.monthOf(date), DateTime(2026, 12));
    });

    test('toIso and parse round-trip', () {
      expect(DateOnly.toIso(DateTime(2026, 1, 9)), '2026-01-09');
      expect(DateOnly.parse('2026-01-09'), DateTime(2026, 1, 9));
    });
  });
}
