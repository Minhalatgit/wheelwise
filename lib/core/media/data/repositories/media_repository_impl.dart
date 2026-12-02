import '../../../error/repository_guard.dart';
import '../../../result/result.dart';
import '../../domain/entities/image_source_type.dart';
import '../../domain/entities/picked_image.dart';
import '../../domain/repositories/media_repository.dart';
import '../datasources/image_picker_data_source.dart';

final class MediaRepositoryImpl implements MediaRepository {
  const MediaRepositoryImpl(this._dataSource);

  final ImagePickerDataSource _dataSource;

  @override
  Future<Result<PickedImage?>> pickImage(ImageSourceType source) => guardResult(
    () async => (await _dataSource.pickImage(source))?.toEntity(),
  );
}
