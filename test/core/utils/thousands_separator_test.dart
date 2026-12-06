import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/utils/thousands_separator.dart';

void main() {
  TextEditingValue type(
    ThousandsSeparatorFormatter formatter,
    String text, {
    String old = '',
    int? cursor,
  }) => formatter.formatEditUpdate(
    TextEditingValue(text: old),
    TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor ?? text.length),
    ),
  );

  group('ThousandsSeparatorFormatter (whole numbers)', () {
    const formatter = ThousandsSeparatorFormatter();

    test('groups digits', () {
      expect(type(formatter, '1234567').text, '1,234,567');
      expect(type(formatter, '999').text, '999');
      expect(type(formatter, '1000').text, '1,000');
    });

    test('regroups after a comma is typed over or removed', () {
      expect(type(formatter, '12,3456').text, '123,456');
      expect(type(formatter, '1,23').text, '123');
    });

    test('drops non digits and dots', () {
      expect(type(formatter, '1a2.5').text, '125');
    });

    test('drops leading zeros but keeps a single zero', () {
      expect(type(formatter, '0012').text, '12');
      expect(type(formatter, '0').text, '0');
    });

    test('keeps the cursor at the end when typing at the end', () {
      expect(type(formatter, '1234').selection.baseOffset, 5);
    });

    test('keeps the cursor next to the edited digit', () {
      // "1,234" with a digit typed after the 1: "1x,234" -> "15,234".
      final result = type(formatter, '15,234', cursor: 2);
      expect(result.text, '15,234');
      expect(result.selection.baseOffset, 2);
    });

    test('rejects more integer digits than allowed', () {
      const limited = ThousandsSeparatorFormatter(maxIntegerDigits: 4);
      expect(type(limited, '12345', old: '1,234').text, '1,234');
      expect(type(limited, '1234').text, '1,234');
    });
  });

  group('ThousandsSeparatorFormatter (decimals)', () {
    const formatter = ThousandsSeparatorFormatter(maxDecimals: 2);

    test('groups the integer part and keeps decimals', () {
      expect(type(formatter, '1234567.5').text, '1,234,567.5');
      expect(type(formatter, '1234.').text, '1,234.');
      expect(type(formatter, '.5').text, '.5');
    });

    test('allows one dot and two decimals', () {
      expect(type(formatter, '1.2.3').text, '1.23');
      expect(type(formatter, '1.234', old: '1.23').text, '1.23');
    });
  });

  group('GroupedNumber', () {
    test('formats', () {
      expect(GroupedNumber.formatInt(45000), '45,000');
      expect(GroupedNumber.formatInt(0), '0');
      expect(GroupedNumber.formatDecimal(1234.5), '1,234.5');
      expect(GroupedNumber.formatDecimal(1234), '1,234');
      expect(GroupedNumber.formatDecimal(1234567.25), '1,234,567.25');
      expect(GroupedNumber.formatDecimal(100), '100');
    });

    test('parses without commas', () {
      expect(GroupedNumber.tryParseInt('45,000'), 45000);
      expect(GroupedNumber.tryParseInt(''), isNull);
      expect(GroupedNumber.tryParseInt(null), isNull);
      expect(GroupedNumber.tryParseInt('1.5'), isNull);
      expect(GroupedNumber.tryParseDouble('1,234.50'), 1234.5);
      expect(GroupedNumber.tryParseDouble('abc'), isNull);
    });
  });
}
