import 'package:material_ui/material_ui.dart';

import '../media/domain/entities/image_source_type.dart';
import '../utils/l10n_extension.dart';

/// Bottom sheet that asks where a photo should come from. Returns `null` if
/// the sheet is dismissed. The page then sends the choice to its Bloc, which
/// calls the `PickImage` use case.
Future<ImageSourceType?> showImageSourceSheet(BuildContext context) {
  return showModalBottomSheet<ImageSourceType>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(context.l10n.imageSourceCamera),
            onTap: () => Navigator.of(context).pop(ImageSourceType.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(context.l10n.imageSourceGallery),
            onTap: () => Navigator.of(context).pop(ImageSourceType.gallery),
          ),
        ],
      ),
    ),
  );
}
