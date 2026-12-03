import 'package:wheelwise/features/fuel/domain/entities/fuel_entry.dart';
import 'package:wheelwise/features/fuel/domain/entities/fuel_entry_details.dart';
import 'package:wheelwise/features/fuel/domain/entities/fuel_month_summary.dart';
import 'package:wheelwise/features/vehicles/domain/entities/fuel_type.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_type.dart';

final december = DateTime(2026, 12);
final today = DateTime(2026, 12, 3);

final testVehicle = Vehicle(
  id: 'v1',
  type: VehicleType.car,
  make: 'Honda',
  model: 'City',
  year: 2020,
  registrationNo: 'ABC-123',
  fuelType: FuelType.petrol,
  odometerKm: 48300,
  oilIntervalKm: 3000,
  isDefault: true,
  createdAt: DateTime.utc(2026),
);

FuelEntry fuelEntry({
  String id = 'f1',
  DateTime? date,
  int odometerKm = 48300,
  double litres = 32,
  double pricePerLitre = 285,
  bool isFullTank = true,
  String? station = 'Shell Clifton',
}) => FuelEntry(
  id: id,
  vehicleId: 'v1',
  date: date ?? today,
  odometerKm: odometerKm,
  litres: litres,
  pricePerLitre: pricePerLitre,
  totalAmount: FuelEntryDetails.totalFor(litres, pricePerLitre),
  isFullTank: isFullTank,
  station: station,
);

FuelEntryDetails fuelDetails({
  DateTime? date,
  int odometerKm = 48300,
  double litres = 32,
  double pricePerLitre = 285,
  bool isFullTank = true,
  String? station = 'Shell Clifton',
}) => FuelEntryDetails(
  date: date ?? today,
  odometerKm: odometerKm,
  litres: litres,
  pricePerLitre: pricePerLitre,
  isFullTank: isFullTank,
  station: station,
);

FuelMonthSummary fuelSummary({
  DateTime? month,
  List<FuelEntry>? entries,
  double? average = 12.4,
}) => FuelMonthSummary(
  month: month ?? december,
  entries: entries ?? [fuelEntry()],
  totalLitres: 32,
  totalSpent: 9120,
  averageKmPerLitre: average,
);
