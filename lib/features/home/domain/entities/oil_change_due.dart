import 'package:equatable/equatable.dart';

/// An oil change that needs attention.
final class OilChangeDue extends Equatable {
  const OilChangeDue({required this.kmLeft, required this.intervalKm});

  /// Km to go; zero or negative once the distance is reached. Positive and
  /// outside the "due soon" range when only the time reminder is due.
  final int kmLeft;
  final int intervalKm;

  /// How much of the interval has been driven, from 0 to 1.
  double get progress => intervalKm <= 0
      ? 1
      : ((intervalKm - kmLeft) / intervalKm).clamp(0, 1).toDouble();

  @override
  List<Object?> get props => [kmLeft, intervalKm];
}
