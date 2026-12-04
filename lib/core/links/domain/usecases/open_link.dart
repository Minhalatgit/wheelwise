import 'package:equatable/equatable.dart';

import '../../../result/result.dart';
import '../../../usecase/usecase.dart';
import '../entities/app_link.dart';
import '../repositories/link_repository.dart';

class OpenLink implements UseCase<bool, OpenLinkParams> {
  const OpenLink(this._repository);

  final LinkRepository _repository;

  @override
  Future<Result<bool>> call(OpenLinkParams params) =>
      _repository.open(params.link);
}

final class OpenLinkParams extends Equatable {
  const OpenLinkParams(this.link);

  final AppLink link;

  @override
  List<Object?> get props => [link];
}
