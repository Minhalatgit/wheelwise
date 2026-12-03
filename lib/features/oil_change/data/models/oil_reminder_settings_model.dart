import '../../domain/entities/oil_reminder_settings.dart';

/// The oil reminder columns of a `vehicles` row.
final class OilReminderSettingsModel {
  const OilReminderSettingsModel({
    required this.kmReminder,
    required this.notifyBeforeKm,
    required this.timeReminder,
    required this.timeIntervalMonths,
  });

  factory OilReminderSettingsModel.fromJson(Map<String, dynamic> json) =>
      OilReminderSettingsModel(
        kmReminder: json['oil_km_reminder'] as bool,
        notifyBeforeKm: (json['oil_notify_before_km'] as num).toInt(),
        timeReminder: json['oil_time_reminder'] as bool,
        timeIntervalMonths: (json['oil_time_interval_months'] as num).toInt(),
      );

  factory OilReminderSettingsModel.fromEntity(OilReminderSettings settings) =>
      OilReminderSettingsModel(
        kmReminder: settings.kmReminder,
        notifyBeforeKm: settings.notifyBeforeKm,
        timeReminder: settings.timeReminder,
        timeIntervalMonths: settings.timeIntervalMonths,
      );

  final bool kmReminder;
  final int notifyBeforeKm;
  final bool timeReminder;
  final int timeIntervalMonths;

  Map<String, dynamic> toJson() => {
    'oil_km_reminder': kmReminder,
    'oil_notify_before_km': notifyBeforeKm,
    'oil_time_reminder': timeReminder,
    'oil_time_interval_months': timeIntervalMonths,
  };

  OilReminderSettings toEntity() => OilReminderSettings(
    kmReminder: kmReminder,
    notifyBeforeKm: notifyBeforeKm,
    timeReminder: timeReminder,
    timeIntervalMonths: timeIntervalMonths,
  );
}
