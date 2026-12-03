import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/fuel_entry.dart';
import '../repositories/fuel_repository.dart';

/// One entry by id, to fill the edit form.
class GetFuelEntry implements UseCase<FuelEntry, GetFuelEntryParams> {
  const GetFuelEntry(this._repository);

  final FuelRepository _repository;

  @override
  Future<Result<FuelEntry>> call(GetFuelEntryParams params) =>
      _repository.getEntry(params.id);
}

final class GetFuelEntryParams extends Equatable {
  const GetFuelEntryParams(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}
