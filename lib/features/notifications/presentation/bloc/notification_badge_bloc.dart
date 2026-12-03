import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/get_unread_notification_count.dart';

part 'notification_badge_event.dart';
part 'notification_badge_state.dart';

/// The unread count shown next to "Notifications".
class NotificationBadgeBloc
    extends Bloc<NotificationBadgeEvent, NotificationBadgeState> {
  NotificationBadgeBloc({required this._getUnreadNotificationCount})
    : super(const NotificationBadgeInitial()) {
    on<NotificationBadgeRequested>(_onRequested, transformer: restartable());
  }

  final GetUnreadNotificationCount _getUnreadNotificationCount;

  Future<void> _onRequested(
    NotificationBadgeRequested event,
    Emitter<NotificationBadgeState> emit,
  ) async {
    switch (await _getUnreadNotificationCount(const NoParams())) {
      case Success(:final data):
        emit(NotificationBadgeLoadSuccess(data));
      // A badge isn't worth an error message: keep the last count.
      case Err():
        break;
    }
  }
}
