import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/fuel_month_summary.dart';

/// The month's litres, spend and average.
class FuelStatsCard extends StatelessWidget {
  const FuelStatsCard({super.key, required this.summary});

  final FuelMonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final average = summary.averageKmPerLitre;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.spacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Stat(
              label: l10n.fuelStatLitres,
              value: l10n.volumeLitres(summary.totalLitres),
            ),
            _Stat(
              label: l10n.fuelStatSpent,
              value: l10n.amountRupees(summary.totalSpent),
            ),
            _Stat(
              label: l10n.fuelStatAverage,
              value: average == null
                  ? l10n.fuelStatNoAverage
                  : l10n.fuelEconomyKmPerLitre(average),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: context.spacing.xs),
          Text(value, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}
