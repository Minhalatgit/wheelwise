import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/core/media/data/models/picked_image_model.dart';
import 'package:wheelwise/core/media/domain/entities/picked_image.dart';

void main() {
  test('toEntity copies every field', () {
    final bytes = Uint8List.fromList([9, 8, 7]);
    final model = PickedImageModel(
      bytes: bytes,
      fileName: 'receipt.png',
      mimeType: 'image/png',
    );

    expect(
      model.toEntity(),
      PickedImage(bytes: bytes, fileName: 'receipt.png', mimeType: 'image/png'),
    );
  });
}
