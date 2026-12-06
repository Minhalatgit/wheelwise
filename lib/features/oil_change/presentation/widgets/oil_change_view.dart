import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/presentation/widgets/vehicle_picker_chip.dart';
import '../../domain/entities/oil_change.dart';
import '../../domain/entities/oil_change_overview.dart';

/// The scrollable content of the Oil change screen.
class OilChangeView extends StatelessWidget {
  const OilChangeView({
    super.key,
    required this.vehicle,
    this.vehicles = const [],
    this.onVehicleSelected,
    required this.overview,
    required this.onKmReminderChanged,
    required this.onTimeReminderChanged,
    required this.onLog,
    required this.onDelete,
  });

  final Vehicle vehicle;
  final List<Vehicle> vehicles;
  final ValueChanged<Vehicle>? onVehicleSelected;
  final OilChangeOverview overview;
  final ValueChanged<bool> onKmReminderChanged;
  final ValueChanged<bool> onTimeReminderChanged;
  final VoidCallback onLog;
  final ValueChanged<OilChange> onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final theme = Theme.of(context);
    final settings = overview.settings;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(spacing.md),
      children: [
        VehiclePickerChip(
          vehicle: vehicle,
          vehicles: vehicles,
          onSelected: onVehicleSelected,
        ),
        SizedBox(height: spacing.sm),
        _StatusCard(vehicle: vehicle, overview: overview),
        SizedBox(height: spacing.md),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                key: const Key('oilChange.kmReminder'),
                title: Text(l10n.oilChangeKmReminderTitle),
                subtitle: Text(
                  l10n.oilChangeKmReminderSubtitle(settings.notifyBeforeKm),
                ),
                value: settings.kmReminder,
                onChanged: onKmReminderChanged,
              ),
              SwitchListTile(
                key: const Key('oilChange.timeReminder'),
                title: Text(l10n.oilChangeTimeReminderTitle),
                subtitle: Text(
                  l10n.oilChangeTimeReminderSubtitle(
                    settings.timeIntervalMonths,
                  ),
                ),
                value: settings.timeReminder,
                onChanged: onTimeReminderChanged,
              ),
            ],
          ),
        ),
        SizedBox(height: spacing.md),
        FilledButton.icon(
          onPressed: onLog,
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.oilChangeLogAction),
        ),
        SizedBox(height: spacing.lg),
        Text(l10n.oilChangeHistoryTitle, style: theme.textTheme.titleSmall),
        SizedBox(height: spacing.sm),
        if (overview.history.isEmpty)
          Text(l10n.oilChangeHistoryEmpty)
        else
          for (final change in overview.history)
            Card(
              child: ListTile(
                title: Text(
                  [
                    l10n.distanceKm(change.odometerKm),
                    ?change.oilDescription,
                  ].join(' · '),
                ),
                subtitle: Text(
                  '${AppDateFormat.day(change.date, l10n.localeName)} · '
                  '${l10n.amountRupees(change.cost)}',
                ),
                trailing: IconButton(
                  tooltip: l10n.commonDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => onDelete(change),
                ),
              ),
            ),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.vehicle, required this.overview});

  final Vehicle vehicle;
  final OilChangeOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final textTheme = Theme.of(context).textTheme;
    final last = overview.last;
    final left = overview.kmLeft(
      odometerKm: vehicle.odometerKm,
      intervalKm: vehicle.oilIntervalKm,
    );
    final due = overview.isDueSoon(
      odometerKm: vehicle.odometerKm,
      intervalKm: vehicle.oilIntervalKm,
    );

    return Card(
      color: due ? context.statusColors.warningContainer : null,
      child: Padding(
        padding: EdgeInsets.all(spacing.md),
        child: left == null
            ? Text(l10n.oilChangeNoneLogged)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    left > 0
                        ? l10n.oilChangeKmLeft(left)
                        : l10n.oilChangeKmOverdue(-left),
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),
                  SizedBox(height: spacing.md),
                  LinearProgressIndicator(
                    value: (1 - left / vehicle.oilIntervalKm).clamp(0.0, 1.0),
                  ),
                  SizedBox(height: spacing.md),
                  _row(
                    l10n.oilChangeLastLabel,
                    l10n.distanceKm(last!.odometerKm),
                  ),
                  _row(
                    l10n.oilChangeNowLabel,
                    l10n.distanceKm(vehicle.odometerKm),
                  ),
                  _row(
                    l10n.oilChangeNextLabel,
                    l10n.distanceKm(overview.nextDueKm(vehicle.oilIntervalKm)!),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _row(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [Text(label), Text(value)],
  );
}
