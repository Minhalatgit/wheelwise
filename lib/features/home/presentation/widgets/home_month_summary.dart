import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/home_dashboard.dart';

/// This month's total spent, litres and distance. Trips join in phase 2.
class HomeMonthSummary extends StatelessWidget {
  const HomeMonthSummary({super.key, required this.dashboard});

  final HomeDashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final spacing = context.spacing;
    final distance = dashboard.distanceKm;

    Widget tile(String label, String value) => Card(
      child: Padding(
        padding: EdgeInsets.all(spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: spacing.xs),
            Text(value, style: theme.textTheme.titleLarge),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tile(l10n.homeTotalSpent, l10n.amountRupees(dashboard.totalSpent)),
        Row(
          children: [
            Expanded(
              child: tile(
                l10n.homeFuel,
                l10n.volumeLitres(dashboard.fuelLitres),
              ),
            ),
            Expanded(
              child: tile(
                l10n.homeDistance,
                distance == null ? l10n.homeNoValue : l10n.distanceKm(distance),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
