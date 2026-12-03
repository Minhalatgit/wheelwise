import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/media/domain/entities/picked_image.dart';
import '../../../../core/utils/l10n_extension.dart';

/// The receipt photo: an "Add" button, or a preview with Change and Remove.
class ReceiptField extends StatelessWidget {
  const ReceiptField({
    super.key,
    required this.newReceipt,
    required this.hasStoredReceipt,
    required this.storedUrl,
    required this.onPick,
    required this.onRemove,
  });

  /// A photo picked in this session, not uploaded yet.
  final PickedImage? newReceipt;

  /// Whether a saved photo is shown (when [newReceipt] is `null`).
  final bool hasStoredReceipt;

  /// Signed URL of the saved photo; `null` if it couldn't be created.
  final String? storedUrl;

  /// `null` disables the buttons (while saving).
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  static const double _height = 180;
  static const double _radius = 12;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final picked = newReceipt;
    final url = storedUrl;

    if (picked == null && !hasStoredReceipt) {
      return OutlinedButton.icon(
        onPressed: onPick,
        icon: const Icon(Icons.photo_camera_outlined),
        label: Text(l10n.expenseReceiptAdd),
      );
    }

    final placeholder = SizedBox(
      height: _height,
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Center(
          child: Icon(
            Icons.receipt_long_outlined,
            semanticLabel: l10n.expenseReceiptUnavailable,
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: picked != null
              ? Image.memory(
                  picked.bytes,
                  height: _height,
                  fit: BoxFit.cover,
                  semanticLabel: l10n.expenseReceiptLabel,
                  errorBuilder: (_, _, _) => placeholder,
                )
              : url == null
              ? placeholder
              : Image.network(
                  url,
                  height: _height,
                  fit: BoxFit.cover,
                  semanticLabel: l10n.expenseReceiptLabel,
                  errorBuilder: (_, _, _) => placeholder,
                ),
        ),
        SizedBox(height: spacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: onPick,
              child: Text(l10n.expenseReceiptChange),
            ),
            TextButton(
              onPressed: onRemove,
              child: Text(l10n.expenseReceiptRemove),
            ),
          ],
        ),
      ],
    );
  }
}
