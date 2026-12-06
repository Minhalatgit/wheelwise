import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/presentation/widgets/vehicle_labels.dart';

/// The default vehicle with its odometer and this month's fuel average.
class HomeVehicleCard extends StatelessWidget {
  const HomeVehicleCard({
    super.key,
    required this.vehicle,
    required this.averageKmPerLitre,
    required this.onSwitch,
  });

  final Vehicle vehicle;
  final double? averageKmPerLitre;
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final spacing = context.spacing;
    final colors = context.statusColors;
    final text = theme.textTheme.apply(
      bodyColor: scheme.onPrimary,
      displayColor: scheme.onPrimary,
    );
    final average = averageKmPerLitre;

    Widget figure(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.bodySmall),
          SizedBox(height: spacing.xs),
          Text(value, style: text.titleMedium),
        ],
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      color: scheme.primary,
      child: Padding(
        padding: EdgeInsets.all(spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.homeDefaultVehicle, style: text.bodySmall),
                      SizedBox(height: spacing.xs),
                      Text(
                        '${vehicle.displayName(l10n)} ${vehicle.year}',
                        style: text.titleLarge,
                      ),
                      SizedBox(height: spacing.sm),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.warning,
                          borderRadius: BorderRadius.circular(spacing.xs),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: spacing.sm,
                            vertical: spacing.xs,
                          ),
                          child: Text(
                            vehicle.registrationNo,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.onWarning,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onSwitch,
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.onPrimary,
                  ),
                  child: Text(l10n.homeSwitchVehicle),
                ),
              ],
            ),
            SizedBox(height: spacing.md),
            Row(
              children: [
                figure(l10n.homeOdometer, l10n.distanceKm(vehicle.odometerKm)),
                figure(
                  l10n.homeAverageThisMonth,
                  average == null
                      ? l10n.homeNoValue
                      : l10n.fuelEconomyKmPerLitre(average),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
