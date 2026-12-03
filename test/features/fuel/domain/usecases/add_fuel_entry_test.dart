import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/fuel/domain/entities/fuel_entry.dart';
import 'package:wheelwise/features/fuel/domain/entities/fuel_entry_details.dart';
import 'package:wheelwise/features/fuel/domain/usecases/add_fuel_entry.dart';

import '../../../../helpers/mocks/fuel_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../fuel_test_data.dart';

void main() {
  late MockFuelRepository repository;
  late MockVehicleRepository vehicles;
  late AddFuelEntry useCase;

  setUpAll(() {
    registerFallbackValue(fuelDetails());
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    repository = MockFuelRepository();
    vehicles = MockVehicleRepository();
    useCase = AddFuelEntry(repository, vehicles, clock: () => today);
    when(() => vehicles.getVehicle('v1'))
        .thenAnswer((_) async => Success(testVehicle));
    when(() => repository.getEntries('v1', before: any(named: 'before')))
        .thenAnswer((_) async => const Success([]));
    when(() => repository.addEntry('v1', any()))
        .thenAnswer((_) async => Success(fuelEntry()));
  });

  Future<Result<FuelEntry>> add(FuelEntryDetails details) =>
      useCase(AddFuelEntryParams(vehicleId: 'v1', details: details));

  Matcher failsWith(Failure failure) =>
      isA<Err<FuelEntry>>().having((e) => e.failure, 'failure', failure);

  void verifyNotAdded() => verifyNever(() => repository.addEntry(any(), any()));

  test('adds the trimmed details', () async {
    expect(await add(fuelDetails(station: ' Shell ')), isA<Success>());
    verify(() => repository.addEntry('v1', fuelDetails(station: 'Shell')))
        .called(1);
  });

  test('rejects invalid input without calling the backend', () async {
    expect(
      await add(fuelDetails(litres: 0)),
      failsWith(const ValidationFailure(ValidationReason.invalidInput)),
    );
    verifyZeroInteractions(repository);
    verifyZeroInteractions(vehicles);
  });

  test("an entry for today can't be below the vehicle's odometer", () async {
    expect(
      await add(fuelDetails(odometerKm: 48299)),
      failsWith(
        const ValidationFailure(
          ValidationReason.odometerBelowPrevious,
          limit: 48300,
        ),
      ),
    );
    verifyNotAdded();
  });

  test("an older entry may be below the vehicle's odometer", () async {
    final result = await add(
      fuelDetails(date: DateTime(2026, 11, 1), odometerKm: 40000),
    );

    expect(result, isA<Success>());
    verifyNever(() => vehicles.getVehicle(any()));
  });

  test("can't be below an earlier day's fill-up", () async {
    final date = DateTime(2026, 11, 20);
    when(() => repository.getEntries('v1', before: date)).thenAnswer(
      (_) async => Success([
        fuelEntry(id: 'a', odometerKm: 47000),
        fuelEntry(id: 'b', odometerKm: 47520),
      ]),
    );

    expect(
      await add(fuelDetails(date: date, odometerKm: 47500)),
      failsWith(
        const ValidationFailure(
          ValidationReason.odometerBelowPrevious,
          limit: 47520,
        ),
      ),
    );
    verifyNotAdded();
  });

  test('passes on a vehicle failure', () async {
    when(() => vehicles.getVehicle('v1'))
        .thenAnswer((_) async => const Err(NotFoundFailure()));

    expect(await add(fuelDetails()), failsWith(const NotFoundFailure()));
    verifyNotAdded();
  });

  test('passes on an entries failure', () async {
    when(() => repository.getEntries('v1', before: any(named: 'before')))
        .thenAnswer((_) async => const Err(NetworkFailure()));

    expect(await add(fuelDetails()), failsWith(const NetworkFailure()));
    verifyNotAdded();
  });

  test('passes on a save failure', () async {
    when(() => repository.addEntry('v1', any()))
        .thenAnswer((_) async => const Err(ServerFailure()));

    expect(await add(fuelDetails()), failsWith(const ServerFailure()));
  });
}
