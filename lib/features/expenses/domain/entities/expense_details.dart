import 'package:equatable/equatable.dart';

import '../../../../core/utils/date_format.dart';
import 'expense_category.dart';

/// What the expense form sends, for both add and edit.
final class ExpenseDetails extends Equatable {
  const ExpenseDetails({
    required this.vehicleId,
    required this.category,
    required this.amount,
    required this.date,
    this.odometerKm,
    this.note,
  });

  /// The largest value `numeric(12,2)` holds.
  static const double maxAmount = 9999999999.99;
  static const int maxOdometerKm = 9999999;

  /// Counted in code points, like Postgres `char_length`.
  static const int maxNoteLength = 500;

  /// The earliest date the form offers.
  static final DateTime firstDate = DateTime(2000);

  final String vehicleId;
  final ExpenseCategory category;
  final double amount;
  final DateTime date;
  final int? odometerKm;
  final String? note;

  /// Ready to save: amount in whole paisa, date without a time, note trimmed
  /// and `null` when blank.
  ExpenseDetails normalized() {
    final text = note?.trim() ?? '';
    return ExpenseDetails(
      vehicleId: vehicleId,
      category: category,
      amount: amount.isFinite ? (amount * 100).round() / 100 : amount,
      date: DateOnly.of(date),
      odometerKm: odometerKm,
      note: text.isEmpty ? null : text,
    );
  }

  /// Whether a [normalized] value is within the limits. Future dates are not
  /// allowed relative to [today].
  bool isValid({required DateTime today}) {
    final km = odometerKm;
    return amount > 0 &&
        amount <= maxAmount &&
        !date.isBefore(firstDate) &&
        !date.isAfter(DateOnly.of(today)) &&
        (km == null || (km >= 0 && km <= maxOdometerKm)) &&
        (note?.runes.length ?? 0) <= maxNoteLength;
  }

  @override
  List<Object?> get props => [
    vehicleId,
    category,
    amount,
    date,
    odometerKm,
    note,
  ];
}
