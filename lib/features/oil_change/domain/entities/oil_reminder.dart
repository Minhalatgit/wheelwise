import 'package:equatable/equatable.dart';

enum OilReminderKind { distance, time }

/// A local notification about one vehicle's oil change.
final class OilReminder extends Equatable {
  const OilReminder({
    required this.vehicleId,
    required this.kind,
    required this.cycle,
    required this.title,
    required this.body,
    required this.channelName,
  });

  final String vehicleId;
  final OilReminderKind kind;

  /// Identifies the due cycle, so an immediate reminder shows once per cycle.
  final String cycle;
  final String title;
  final String body;

  /// The Android notification category shown in system settings.
  final String channelName;

  @override
  List<Object?> get props => [vehicleId, kind, cycle, title, body, channelName];
}
