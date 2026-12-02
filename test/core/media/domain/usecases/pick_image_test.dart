import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/domain/entities/image_source_type.dart';
import 'package:wheelwise/core/media/domain/entities/picked_image.dart';
import 'package:wheelwise/core/media/domain/usecases/pick_image.dart';
import 'package:wheelwise/core/result/result.dart';

import '../../../../helpers/mocks.dart';

void main() {
  late MockMediaRepository repository;
  late PickImage pickImage;

  final image = PickedImage(
    bytes: Uint8List.fromList([1, 2, 3]),
    fileName: 'photo.jpg',
    mimeType: 'image/jpeg',
  );

  setUp(() {
    repository = MockMediaRepository();
    pickImage = PickImage(repository);
  });

  test('returns the picked image from the repository', () async {
    when(() => repository.pickImage(ImageSourceType.camera))
        .thenAnswer((_) async => Success(image));

    final result = await pickImage(
      const PickImageParams(ImageSourceType.camera),
    );

    expect(result, isA<Success<PickedImage?>>());
    expect((result as Success<PickedImage?>).data, image);
    verify(() => repository.pickImage(ImageSourceType.camera)).called(1);
  });

  test('returns Success(null) when the user cancels', () async {
    when(() => repository.pickImage(ImageSourceType.gallery))
        .thenAnswer((_) async => const Success(null));

    final result = await pickImage(
      const PickImageParams(ImageSourceType.gallery),
    );

    expect((result as Success<PickedImage?>).data, isNull);
  });

  test('passes failures through', () async {
    when(() => repository.pickImage(ImageSourceType.camera))
        .thenAnswer((_) async => const Err(PermissionFailure()));

    final result = await pickImage(
      const PickImageParams(ImageSourceType.camera),
    );

    expect((result as Err<PickedImage?>).failure, const PermissionFailure());
  });
}
