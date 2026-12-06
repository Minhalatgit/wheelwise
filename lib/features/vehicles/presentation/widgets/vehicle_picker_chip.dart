import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/entities/vehicle_type.dart';
import 'vehicle_labels.dart';

/// Shows which vehicle a screen is about. With more than one vehicle in
/// [vehicles] and an [onSelected] callback, tapping it opens a sheet to pick
/// another vehicle; otherwise it is a plain label.
class VehiclePickerChip extends StatelessWidget {
  const VehiclePickerChip({
    super.key,
    required this.vehicle,
    this.vehicles = const [],
    this.onSelected,
  });

  final Vehicle vehicle;
  final List<Vehicle> vehicles;
  final ValueChanged<Vehicle>? onSelected;

  bool get _canPick => onSelected != null && vehicles.length > 1;

  Future<void> _pick(BuildContext context) async {
    final picked = await showModalBottomSheet<Vehicle>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _VehicleSheet(vehicles: vehicles, selected: vehicle),
    );
    if (picked != null && picked.id != vehicle.id) onSelected?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    final avatar = Icon(_icon(vehicle));
    final label = Text(vehicle.displayName(context.l10n));
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: _canPick
          ? ActionChip(
              key: const Key('vehiclePicker.chip'),
              avatar: avatar,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [label, const Icon(Icons.arrow_drop_down_rounded)],
              ),
              side: BorderSide(color: Theme.of(context).colorScheme.outline),
              onPressed: () => _pick(context),
            )
          : Chip(avatar: avatar, label: label),
    );
  }
}

IconData _icon(Vehicle vehicle) => switch (vehicle.type) {
  VehicleType.car => Icons.directions_car_rounded,
  VehicleType.bike => Icons.two_wheeler_rounded,
};

class _VehicleSheet extends StatelessWidget {
  const _VehicleSheet({required this.vehicles, required this.selected});

  final List<Vehicle> vehicles;
  final Vehicle selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 24, bottom: 8),
            child: Text(
              l10n.vehiclePickerTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final vehicle in vehicles)
                  ListTile(
                    key: ValueKey('vehiclePicker.${vehicle.id}'),
                    leading: Icon(_icon(vehicle)),
                    title: Text(vehicle.displayName(l10n)),
                    subtitle: Text(vehicle.registrationNo),
                    trailing: vehicle.id == selected.id
                        ? const Icon(Icons.check_rounded)
                        : null,
                    selected: vehicle.id == selected.id,
                    onTap: () => Navigator.of(context).pop(vehicle),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
