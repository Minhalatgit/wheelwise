import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/entities/vehicle_type.dart';
import '../../../vehicles/presentation/widgets/vehicle_labels.dart';

/// Shows which vehicle the fuel screen is about.
class FuelVehicleChip extends StatelessWidget {
  const FuelVehicleChip({super.key, required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Chip(
      avatar: Icon(switch (vehicle.type) {
        VehicleType.car => Icons.directions_car_rounded,
        VehicleType.bike => Icons.two_wheeler_rounded,
      }),
      label: Text(vehicle.displayName(context.l10n)),
    ),
  );
}
