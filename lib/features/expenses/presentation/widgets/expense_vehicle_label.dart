import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/entities/vehicle_type.dart';
import '../../../vehicles/presentation/widgets/vehicle_labels.dart';

/// Shows which vehicle the screen is about.
class ExpenseVehicleLabel extends StatelessWidget {
  const ExpenseVehicleLabel({super.key, required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    // TODO(decision): read-only; the prototype's drop-down would change the
    // default vehicle, which Garage and Home already do. Owner to confirm.
    return Chip(
      avatar: Icon(switch (vehicle.type) {
        VehicleType.car => Icons.directions_car_rounded,
        VehicleType.bike => Icons.two_wheeler_rounded,
      }),
      label: Text(vehicle.displayName(context.l10n)),
    );
  }
}
