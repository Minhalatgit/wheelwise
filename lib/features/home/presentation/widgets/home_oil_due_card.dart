import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/oil_change_due.dart';

/// Warns that an oil change is due; tapping opens the Oil change screen.
class HomeOilDueCard extends StatelessWidget {
  const HomeOilDueCard({super.key, required this.due, required this.onTap});

  final OilChangeDue due;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final spacing = context.spacing;
    final colors = context.statusColors;

    return Card(
      margin: EdgeInsets.zero,
      color: colors.warningContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.oil_barrel_outlined),
                  SizedBox(width: spacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.homeOilDueTitle,
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          due.kmLeft > 0
                              ? l10n.homeOilKmLeft(due.kmLeft)
                              : l10n.homeOilDueNow,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              SizedBox(height: spacing.sm),
              LinearProgressIndicator(
                value: due.progress,
                color: colors.warning,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
