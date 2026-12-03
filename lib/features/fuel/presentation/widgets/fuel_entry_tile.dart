import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/fuel_entry.dart';

/// One entry in the Fuel log. Tapping it edits it.
class FuelEntryTile extends StatelessWidget {
  const FuelEntryTile({super.key, required this.entry, required this.onTap});

  final FuelEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Card(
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
                  Expanded(
                    child: Text(
                      entry.station ?? l10n.fuelEntryNoStation,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  SizedBox(width: spacing.sm),
                  Text(
                    l10n.amountRupees(entry.totalAmount),
                    style: theme.textTheme.titleSmall,
                  ),
                ],
              ),
              SizedBox(height: spacing.xs),
              Text(
                l10n.fuelEntryDateAndOdometer(
                  AppDateFormat.day(entry.date, l10n.localeName),
                  l10n.distanceKm(entry.odometerKm),
                ),
                style: muted,
              ),
              SizedBox(height: spacing.sm),
              Wrap(
                spacing: spacing.md,
                children: [
                  Text(l10n.volumeLitres(entry.litres), style: muted),
                  Text(
                    l10n.fuelPricePerLitre(entry.pricePerLitre),
                    style: muted,
                  ),
                  if (!entry.isFullTank)
                    Text(l10n.fuelEntryPartialFill, style: muted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
