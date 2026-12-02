import 'package:material_ui/material_ui.dart';

import '../../app/theme/theme_extensions.dart';
import '../error/failures.dart';
import '../utils/failure_message.dart';
import '../utils/l10n_extension.dart';

/// Full-area error for a screen that failed to load, with a Retry button.
///
/// Save and delete failures use a snackbar instead (see `docs/PATTERNS.md`).
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.failure, required this.onRetry});

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spacing = context.spacing;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              failure is NetworkFailure
                  ? Icons.wifi_off_rounded
                  : Icons.error_outline_rounded,
              size: 48,
              color: scheme.onSurfaceVariant,
            ),
            SizedBox(height: spacing.md),
            Text(
              failure.localizedMessage(context.l10n),
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: spacing.lg),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(minimumSize: const Size(160, 48)),
              child: Text(context.l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}
