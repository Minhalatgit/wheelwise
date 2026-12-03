part of 'oil_reminder_bloc.dart';

sealed class OilReminderEvent extends Equatable {
  const OilReminderEvent();

  @override
  List<Object?> get props => [];
}

/// The user is signed in.
final class OilReminderStarted extends OilReminderEvent {
  const OilReminderStarted();
}

/// The user signed out: their reminders are cancelled.
final class OilReminderStopped extends OilReminderEvent {
  const OilReminderStopped();
}
