import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/oil_change_repository.dart';

class DeleteOilChange implements UseCase<void, DeleteOilChangeParams> {
  const DeleteOilChange(this._repository);

  final OilChangeRepository _repository;

  @override
  Future<Result<void>> call(DeleteOilChangeParams params) =>
      _repository.deleteOilChange(params.id);
}

final class DeleteOilChangeParams extends Equatable {
  const DeleteOilChangeParams(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}
