import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/data/models/picked_image_model.dart';
import 'package:wheelwise/core/media/data/repositories/media_repository_impl.dart';
import 'package:wheelwise/core/media/domain/entities/image_source_type.dart';
import 'package:wheelwise/core/media/domain/entities/picked_image.dart';
import 'package:wheelwise/core/result/result.dart';

import '../../../../helpers/mocks.dart';

void main() {
  late MockImagePickerDataSource dataSource;
  late MediaRepositoryImpl repository;

  final bytes = Uint8List.fromList([5, 6]);

  setUp(() {
    dataSource = MockImagePickerDataSource();
    repository = MediaRepositoryImpl(dataSource);
  });

  test('returns the picked image as an entity', () async {
    when(() => dataSource.pickImage(ImageSourceType.camera)).thenAnswer(
      (_) async => PickedImageModel(
        bytes: bytes,
        fileName: 'a.jpg',
        mimeType: 'image/jpeg',
      ),
    );

    final result = await repository.pickImage(ImageSourceType.camera);

    expect(
      (result as Success<PickedImage?>).data,
      PickedImage(bytes: bytes, fileName: 'a.jpg', mimeType: 'image/jpeg'),
    );
  });

  test('returns Success(null) when cancelled', () async {
    when(() => dataSource.pickImage(ImageSourceType.gallery))
        .thenAnswer((_) async => null);

    final result = await repository.pickImage(ImageSourceType.gallery);

    expect((result as Success<PickedImage?>).data, isNull);
  });

  test('maps PermissionException to PermissionFailure', () async {
    when(() => dataSource.pickImage(ImageSourceType.camera))
        .thenThrow(const PermissionException('denied'));

    final result = await repository.pickImage(ImageSourceType.camera);

    expect(
      (result as Err<PickedImage?>).failure,
      const PermissionFailure('denied'),
    );
  });

  test('maps unknown platform errors to UnexpectedFailure', () async {
    when(() => dataSource.pickImage(ImageSourceType.camera))
        .thenThrow(PlatformException(code: 'invalid_image'));

    final result = await repository.pickImage(ImageSourceType.camera);

    expect((result as Err<PickedImage?>).failure, isA<UnexpectedFailure>());
  });
}
