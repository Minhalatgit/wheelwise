import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/utils/l10n_extension.dart';

/// Thumbnail of the attached screenshot with a remove button.
class AttachmentPreview extends StatelessWidget {
  const AttachmentPreview({
    super.key,
    required this.image,
    required this.onRemove,
  });

  final PickedImage image;

  /// `null` disables removing (e.g. while sending).
  final VoidCallback? onRemove;

  static const double _height = 160;
  static const double _radius = 12;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return ClipRRect(
      borderRadius: BorderRadius.circular(_radius),
      child: Stack(
        children: [
          Image.memory(
            image.bytes,
            height: _height,
            width: double.infinity,
            fit: BoxFit.cover,
            semanticLabel: context.l10n.helpSupportScreenshotLabel,
            errorBuilder: (context, _, _) => SizedBox(
              height: _height,
              child: ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Center(child: Icon(Icons.broken_image_outlined)),
              ),
            ),
          ),
          Positioned(
            top: spacing.xs,
            right: spacing.xs,
            child: IconButton.filledTonal(
              tooltip: context.l10n.helpSupportRemoveScreenshot,
              icon: const Icon(Icons.close_rounded),
              onPressed: onRemove,
            ),
          ),
        ],
      ),
    );
  }
}
