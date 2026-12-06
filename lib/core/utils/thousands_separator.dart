import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Formatting and parsing of numbers typed with thousands separators
/// ("1,234,567.50"). Always uses commas and a dot, so what the user types
/// matches what the keyboard offers, whatever the app language.
abstract final class GroupedNumber {
  static final _integer = NumberFormat('#,##0', 'en');

  /// 45000 -> "45,000".
  static String formatInt(int value) => _integer.format(value);

  /// 1234.5 -> "1,234.5", 1234.0 -> "1,234". At most [maxDecimals] decimals,
  /// without trailing zeros.
  static String formatDecimal(double value, {int maxDecimals = 2}) {
    final text = value.toStringAsFixed(maxDecimals);
    final trimmed = text.contains('.')
        ? text.replaceFirst(RegExp(r'\.?0+$'), '')
        : text;
    return group(trimmed);
  }

  /// Adds separators to a plain number string such as "1234567.5".
  static String group(String plain) {
    final dot = plain.indexOf('.');
    final integer = dot == -1 ? plain : plain.substring(0, dot);
    final fraction = dot == -1 ? '' : plain.substring(dot);
    final buffer = StringBuffer();
    for (var i = 0; i < integer.length; i++) {
      if (i > 0 && (integer.length - i) % 3 == 0) buffer.write(',');
      buffer.write(integer[i]);
    }
    return '$buffer$fraction';
  }

  /// "45,000" -> 45000; `null` when it is not a whole number.
  static int? tryParseInt(String? text) =>
      int.tryParse((text ?? '').replaceAll(',', ''));

  /// "1,234.50" -> 1234.5; `null` when it is not a number.
  static double? tryParseDouble(String? text) =>
      double.tryParse((text ?? '').replaceAll(',', ''));
}

/// Inserts thousands separators while the user types.
///
/// With [maxDecimals] of 0 only whole numbers are accepted; otherwise one
/// dot and up to that many decimals. [maxIntegerDigits] caps the digits
/// before the dot. Read the value back with [GroupedNumber].
class ThousandsSeparatorFormatter extends TextInputFormatter {
  const ThousandsSeparatorFormatter({
    this.maxDecimals = 0,
    this.maxIntegerDigits,
  });

  final int maxDecimals;
  final int? maxIntegerDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    final cursor = newValue.selection.baseOffset.clamp(0, raw.length);

    // Keep digits and the first dot, remembering how many kept characters
    // precede the cursor.
    final kept = StringBuffer();
    var keptBeforeCursor = 0;
    var seenDot = false;
    for (var i = 0; i < raw.length; i++) {
      final char = raw[i];
      final isDigit = char.codeUnitAt(0) >= 0x30 && char.codeUnitAt(0) <= 0x39;
      final isDot = char == '.' && maxDecimals > 0 && !seenDot;
      if (!isDigit && !isDot) continue;
      if (isDot) seenDot = true;
      kept.write(char);
      if (i < cursor) keptBeforeCursor++;
    }

    var plain = kept.toString();
    final dot = plain.indexOf('.');
    var integer = dot == -1 ? plain : plain.substring(0, dot);
    final fraction = dot == -1 ? null : plain.substring(dot + 1);
    final maxInteger = maxIntegerDigits;
    if (maxInteger != null && integer.length > maxInteger) {
      return oldValue;
    }
    if (fraction != null && fraction.length > maxDecimals) {
      return oldValue;
    }
    // "007" -> "7", but keep a lone "0".
    integer = integer.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    plain = fraction == null ? integer : '$integer.$fraction';
    final removedZeros = kept.length - plain.length;
    if (removedZeros > 0) {
      keptBeforeCursor = (keptBeforeCursor - removedZeros).clamp(
        0,
        plain.length,
      );
    }

    final formatted = GroupedNumber.group(plain);

    // Place the cursor after the same number of digits/dot as before.
    var offset = 0;
    var counted = 0;
    while (offset < formatted.length && counted < keptBeforeCursor) {
      if (formatted[offset] != ',') counted++;
      offset++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
