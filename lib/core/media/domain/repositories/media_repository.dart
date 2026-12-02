import '../../../result/result.dart';
import '../entities/image_source_type.dart';
import '../entities/picked_image.dart';

abstract interface class MediaRepository {
  /// Lets the user pick an image. `Success(null)` when they cancel.
  Future<Result<PickedImage?>> pickImage(ImageSourceType source);
}
