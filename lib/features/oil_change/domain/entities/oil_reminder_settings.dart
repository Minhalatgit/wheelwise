import 'package:equatable/equatable.dart';

/// A vehicle's oil change reminder choices.
final class OilReminderSettings extends Equatable {
  const OilReminderSettings({
    required this.kmReminder,
    required this.notifyBeforeKm,
    required this.timeReminder,
    required this.timeIntervalMonths,
  });

  /// Notify when [notifyBeforeKm] or less is left.
  final bool kmReminder;
  final int notifyBeforeKm;

  /// Also remind [timeIntervalMonths] after the last change.
  final bool timeReminder;
  final int timeIntervalMonths;

  bool get anyEnabled => kmReminder || timeReminder;

  OilReminderSettings copyWith({bool? kmReminder, bool? timeReminder}) =>
      OilReminderSettings(
        kmReminder: kmReminder ?? this.kmReminder,
        notifyBeforeKm: notifyBeforeKm,
        timeReminder: timeReminder ?? this.timeReminder,
        timeIntervalMonths: timeIntervalMonths,
      );

  @override
  List<Object?> get props => [
    kmReminder,
    notifyBeforeKm,
    timeReminder,
    timeIntervalMonths,
  ];
}
