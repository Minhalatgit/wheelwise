import 'package:equatable/equatable.dart';

import '../../../result/result.dart';
import '../../../usecase/usecase.dart';
import '../entities/image_source_type.dart';
import '../entities/picked_image.dart';
import '../repositories/media_repository.dart';

/// Picks an image from the camera or gallery for any feature (avatar, receipt,
/// support screenshot). Returns `Success(null)` when the user cancels.
class PickImage implements UseCase<PickedImage?, PickImageParams> {
  const PickImage(this._repository);

  final MediaRepository _repository;

  @override
  Future<Result<PickedImage?>> call(PickImageParams params) =>
      _repository.pickImage(params.source);
}

final class PickImageParams extends Equatable {
  const PickImageParams(this.source);

  final ImageSourceType source;

  @override
  List<Object?> get props => [source];
}
