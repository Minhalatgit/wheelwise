import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/push_repository.dart';

class SaveDeviceId implements UseCase<void, SaveDeviceIdParams> {
  const SaveDeviceId(this._repository);

  final PushRepository _repository;

  @override
  Future<Result<void>> call(SaveDeviceIdParams params) =>
      _repository.saveDeviceId(params.deviceId);
}

final class SaveDeviceIdParams extends Equatable {
  const SaveDeviceIdParams(this.deviceId);

  final String deviceId;

  @override
  List<Object?> get props => [deviceId];
}
