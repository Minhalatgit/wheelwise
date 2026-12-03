import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/oil_change_overview.dart';
import '../repositories/oil_change_repository.dart';

class GetOilChangeOverview
    implements UseCase<OilChangeOverview, GetOilChangeOverviewParams> {
  const GetOilChangeOverview(this._repository);

  final OilChangeRepository _repository;

  @override
  Future<Result<OilChangeOverview>> call(GetOilChangeOverviewParams params) =>
      _repository.getOverview(params.vehicleId);
}

final class GetOilChangeOverviewParams extends Equatable {
  const GetOilChangeOverviewParams(this.vehicleId);

  final String vehicleId;

  @override
  List<Object?> get props => [vehicleId];
}
