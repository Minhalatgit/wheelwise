import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/vehicles/domain/entities/fuel_type.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_details.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle_type.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/add_vehicle.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';

void main() {
  late MockVehicleRepository repository;
  late AddVehicle useCase;

  setUpAll(() => registerFallbackValue(hondaDetails));

  setUp(() {
    repository = MockVehicleRepository();
    useCase = AddVehicle(repository);
  });

  test('adds the trimmed details', () async {
    when(() => repository.addVehicle(any()))
        .thenAnswer((_) async => Success(honda));

    final result = await useCase(
      const AddVehicleParams(
        VehicleDetails(
          type: VehicleType.bike,
          make: ' Honda ',
          model: 'CG 125 ',
          year: 2023,
          registrationNo: ' KHI-4567',
          fuelType: FuelType.petrol,
          odometerKm: 5400,
          oilIntervalKm: 1000,
        ),
      ),
    );

    expect(result, Success(honda));
    verify(() => repository.addVehicle(hondaDetails)).called(1);
  });

  test('rejects invalid details without calling the backend', () async {
    final result = await useCase(
      const AddVehicleParams(
        VehicleDetails(
          type: VehicleType.bike,
          make: '   ',
          model: 'CG 125',
          year: 2023,
          registrationNo: 'KHI-4567',
          fuelType: FuelType.petrol,
          odometerKm: 5400,
          oilIntervalKm: 1000,
        ),
      ),
    );

    expect(
      result,
      const Err<Vehicle>(ValidationFailure(ValidationReason.invalidInput)),
    );
    verifyNever(() => repository.addVehicle(any()));
  });

  test('returns the repository failure', () async {
    when(() => repository.addVehicle(any()))
        .thenAnswer((_) async => const Err(ServerFailure()));

    expect(
      await useCase(const AddVehicleParams(hondaDetails)),
      const Err<Vehicle>(ServerFailure()),
    );
  });
}
