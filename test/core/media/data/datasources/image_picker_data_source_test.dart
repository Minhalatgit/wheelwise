import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/media/data/datasources/image_picker_data_source.dart';
import 'package:wheelwise/core/media/data/models/picked_image_model.dart';
import 'package:wheelwise/core/media/domain/entities/image_source_type.dart';

import '../../../../helpers/mocks.dart';

void main() {
  late MockImagePicker picker;
  late ImagePickerDataSourceImpl dataSource;

  final bytes = Uint8List.fromList([1, 2, 3, 4]);

  setUpAll(() => registerFallbackValue(ImageSource.camera));

  setUp(() {
    picker = MockImagePicker();
    dataSource = ImagePickerDataSourceImpl(picker);
  });

  void stubPick(Future<XFile?> Function() answer) {
    when(
      () => picker.pickImage(
        source: any(named: 'source'),
        maxWidth: any(named: 'maxWidth'),
        imageQuality: any(named: 'imageQuality'),
      ),
    ).thenAnswer((_) => answer());
  }

  test('maps the source and resizes the image', () async {
    stubPick(() async => null);

    await dataSource.pickImage(ImageSourceType.gallery);

    verify(
      () => picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 80,
      ),
    ).called(1);
  });

  test('returns the picked file as a model', () async {
    stubPick(
      () async => XFile.fromData(
        bytes,
        path: '/picked/photo.png',
        mimeType: 'image/png',
      ),
    );

    final model = await dataSource.pickImage(ImageSourceType.camera);

    expect(
      model,
      PickedImageModel(
        bytes: bytes,
        fileName: 'photo.png',
        mimeType: 'image/png',
      ),
    );
  });

  test('infers the mime type from the file name when missing', () async {
    stubPick(() async => XFile.fromData(bytes, path: '/picked/photo.heic'));

    final model = await dataSource.pickImage(ImageSourceType.camera);

    expect(model?.mimeType, 'image/heic');
  });

  test('defaults to image/jpeg for unknown extensions', () async {
    stubPick(() async => XFile.fromData(bytes, path: '/picked/image_123'));

    final model = await dataSource.pickImage(ImageSourceType.camera);

    expect(model?.mimeType, 'image/jpeg');
  });

  test('returns null when the user cancels', () async {
    stubPick(() async => null);

    expect(await dataSource.pickImage(ImageSourceType.camera), isNull);
  });

  for (final code in ['camera_access_denied', 'photo_access_denied']) {
    test('throws PermissionException for $code', () {
      stubPick(() async => throw PlatformException(code: code));

      expect(
        dataSource.pickImage(ImageSourceType.camera),
        throwsA(isA<PermissionException>()),
      );
    });
  }

  test('rethrows other platform errors', () {
    stubPick(() async => throw PlatformException(code: 'invalid_image'));

    expect(
      dataSource.pickImage(ImageSourceType.camera),
      throwsA(isA<PlatformException>()),
    );
  });
}
