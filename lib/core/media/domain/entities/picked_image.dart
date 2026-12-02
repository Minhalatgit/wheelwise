import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// An image the user picked, already resized and compressed, ready to preview
/// (`Image.memory(bytes)`) and upload. Not uploaded yet.
final class PickedImage extends Equatable {
  const PickedImage({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String fileName;

  /// e.g. `image/jpeg`; sent as the upload's content type.
  final String mimeType;

  @override
  List<Object?> get props => [bytes, fileName, mimeType];
}
