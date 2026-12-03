import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/entities/fuel_type.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/entities/vehicle_type.dart';

/// Localized names for the vehicle enums and a vehicle's display name.
extension VehicleTypeLabel on VehicleType {
  String label(AppLocalizations l10n) => switch (this) {
    VehicleType.car => l10n.vehicleTypeCar,
    VehicleType.bike => l10n.vehicleTypeBike,
  };
}

extension FuelTypeLabel on FuelType {
  String label(AppLocalizations l10n) => switch (this) {
    FuelType.petrol => l10n.vehicleFuelPetrol,
    FuelType.diesel => l10n.vehicleFuelDiesel,
    FuelType.cng => l10n.vehicleFuelCng,
    FuelType.hybrid => l10n.vehicleFuelHybrid,
  };
}

extension VehicleName on Vehicle {
  /// e.g. "Toyota Corolla".
  String displayName(AppLocalizations l10n) => l10n.vehicleName(make, model);
}
