import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../domain/entities/picked_image.dart';

/// Raw picker output. It never touches the network, so it has no JSON
/// methods, only [toEntity].
final class PickedImageModel extends Equatable {
  const PickedImageModel({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String fileName;
  final String mimeType;

  PickedImage toEntity() =>
      PickedImage(bytes: bytes, fileName: fileName, mimeType: mimeType);

  @override
  List<Object?> get props => [bytes, fileName, mimeType];
}
