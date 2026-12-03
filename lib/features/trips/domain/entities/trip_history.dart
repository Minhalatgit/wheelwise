import 'package:equatable/equatable.dart';

import 'trip.dart';

/// A vehicle's trips with this week's totals.
final class TripHistory extends Equatable {
  const TripHistory({
    required this.days,
    required this.weekTrips,
    required this.weekDistanceM,
    required this.weekDuration,
  });

  /// Newest day first.
  final List<TripDay> days;
  final int weekTrips;
  final int weekDistanceM;
  final Duration weekDuration;

  bool get isEmpty => days.isEmpty;

  @override
  List<Object?> get props => [days, weekTrips, weekDistanceM, weekDuration];
}

/// The trips that started on one day (device time), newest first.
final class TripDay extends Equatable {
  const TripDay(this.date, this.trips);

  /// Local midnight.
  final DateTime date;
  final List<Trip> trips;

  @override
  List<Object?> get props => [date, trips];
}
