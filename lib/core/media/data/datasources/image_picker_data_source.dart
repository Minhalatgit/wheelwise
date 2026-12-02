import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../error/exceptions.dart';
import '../../domain/entities/image_source_type.dart';
import '../models/picked_image_model.dart';

abstract interface class ImagePickerDataSource {
  /// Opens the camera or photo library. Returns `null` if the user cancels.
  ///
  /// Throws a [PermissionException] if camera or photo access is denied.
  Future<PickedImageModel?> pickImage(ImageSourceType source);
}

final class ImagePickerDataSourceImpl implements ImagePickerDataSource {
  const ImagePickerDataSourceImpl(this._picker);

  final ImagePicker _picker;

  /// Large enough for a readable receipt, small enough to upload quickly.
  static const double _maxWidth = 1600;
  static const int _imageQuality = 80;

  /// `PlatformException` codes image_picker uses when access is denied.
  static const _accessDeniedCodes = {
    'camera_access_denied',
    'photo_access_denied',
  };

  @override
  Future<PickedImageModel?> pickImage(ImageSourceType source) async {
    try {
      final file = await _picker.pickImage(
        source: switch (source) {
          ImageSourceType.camera => ImageSource.camera,
          ImageSourceType.gallery => ImageSource.gallery,
        },
        maxWidth: _maxWidth,
        imageQuality: _imageQuality,
      );
      if (file == null) return null;

      return PickedImageModel(
        bytes: await file.readAsBytes(),
        fileName: file.name,
        mimeType: file.mimeType ?? _mimeTypeFromName(file.name),
      );
    } on PlatformException catch (e) {
      if (_accessDeniedCodes.contains(e.code)) {
        throw PermissionException(e.message);
      }
      rethrow;
    }
  }

  /// image_picker often leaves `mimeType` empty on mobile; infer it from the
  /// file extension.
  static String _mimeTypeFromName(String name) {
    final extension = name.split('.').last.toLowerCase();
    return switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' || 'heif' => 'image/heic',
      _ => 'image/jpeg',
    };
  }
}
