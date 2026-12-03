import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/notification_repository.dart';

class MarkNotificationRead
    implements UseCase<void, MarkNotificationReadParams> {
  const MarkNotificationRead(this._repository);

  final NotificationRepository _repository;

  @override
  Future<Result<void>> call(MarkNotificationReadParams params) =>
      _repository.markRead(params.id);
}

final class MarkNotificationReadParams extends Equatable {
  const MarkNotificationReadParams(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}
