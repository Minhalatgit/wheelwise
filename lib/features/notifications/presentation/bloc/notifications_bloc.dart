import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/usecases/get_notifications.dart';
import '../../domain/usecases/mark_all_notifications_read.dart';
import '../../domain/usecases/mark_notification_read.dart';

part 'notifications_event.dart';
part 'notifications_state.dart';

/// The notifications inbox.
class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({
    required this._getNotifications,
    required this._markNotificationRead,
    required this._markAllNotificationsRead,
    this._clock = DateTime.now,
  }) : super(const NotificationsInitial()) {
    // One sequential handler, so a refresh can't overwrite a newer "read".
    on<NotificationsEvent>(
      (event, emit) => switch (event) {
        NotificationsRequested() => _onRequested(emit),
        NotificationsRefreshed() => _onRefreshed(emit),
        NotificationOpened(:final id) => _onOpened(id, emit),
        NotificationsAllMarkedRead() => _onAllRead(emit),
      },
      transformer: sequential(),
    );
  }

  final GetNotifications _getNotifications;
  final MarkNotificationRead _markNotificationRead;
  final MarkAllNotificationsRead _markAllNotificationsRead;
  final DateTime Function() _clock;

  Future<void> _onRequested(Emitter<NotificationsState> emit) async {
    emit(const NotificationsLoadInProgress());
    switch (await _getNotifications(const NoParams())) {
      case Success(:final data):
        emit(NotificationsLoadSuccess(data));
      case Err(:final failure):
        emit(NotificationsLoadFailure(failure));
    }
  }

  Future<void> _onRefreshed(Emitter<NotificationsState> emit) async {
    final result = await _getNotifications(const NoParams());
    final current = state;
    switch (result) {
      case Success(:final data):
        emit(NotificationsLoadSuccess(data));
      case Err(:final failure):
        emit(
          current is NotificationsLoaded
              ? NotificationsActionFailure(current.notifications, failure)
              : NotificationsLoadFailure(failure),
        );
    }
  }

  Future<void> _onOpened(String id, Emitter<NotificationsState> emit) async {
    final current = state;
    if (current is! NotificationsLoaded ||
        !current.notifications.any((n) => n.id == id && n.isUnread)) {
      return;
    }
    switch (await _markNotificationRead(MarkNotificationReadParams(id))) {
      case Success():
        final now = _clock();
        emit(
          NotificationsLoadSuccess([
            for (final n in current.notifications)
              n.id == id ? n.markedRead(now) : n,
          ]),
        );
      case Err(:final failure):
        emit(NotificationsActionFailure(current.notifications, failure));
    }
  }

  Future<void> _onAllRead(Emitter<NotificationsState> emit) async {
    final current = state;
    if (current is! NotificationsLoaded || !current.hasUnread) return;
    switch (await _markAllNotificationsRead(const NoParams())) {
      case Success():
        final now = _clock();
        emit(
          NotificationsLoadSuccess([
            for (final n in current.notifications) n.markedRead(now),
          ]),
        );
      case Err(:final failure):
        emit(NotificationsActionFailure(current.notifications, failure));
    }
  }
}
