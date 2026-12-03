import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/fuel_repository.dart';

/// Deletes a fuel entry.
class DeleteFuelEntry implements UseCase<void, DeleteFuelEntryParams> {
  const DeleteFuelEntry(this._repository);

  final FuelRepository _repository;

  @override
  Future<Result<void>> call(DeleteFuelEntryParams params) =>
      _repository.deleteEntry(params.id);
}

final class DeleteFuelEntryParams extends Equatable {
  const DeleteFuelEntryParams(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}
