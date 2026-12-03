part of 'oil_reminder_bloc.dart';

sealed class OilReminderState extends Equatable {
  const OilReminderState();

  @override
  List<Object?> get props => [];
}

final class OilReminderIdle extends OilReminderState {
  const OilReminderIdle();
}

final class OilReminderWatching extends OilReminderState {
  const OilReminderWatching();
}
