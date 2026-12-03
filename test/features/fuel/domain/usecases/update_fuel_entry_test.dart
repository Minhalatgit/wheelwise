import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/fuel/domain/entities/fuel_entry.dart';
import 'package:wheelwise/features/fuel/domain/entities/fuel_entry_details.dart';
import 'package:wheelwise/features/fuel/domain/usecases/update_fuel_entry.dart';

import '../../../../helpers/mocks/fuel_mocks.dart';
import '../../fuel_test_data.dart';

void main() {
  late MockFuelRepository repository;
  late UpdateFuelEntry useCase;
  final original = fuelEntry();

  setUpAll(() {
    registerFallbackValue(fuelDetails());
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    repository = MockFuelRepository();
    useCase = UpdateFuelEntry(repository);
    when(() => repository.getEntries('v1', before: today)).thenAnswer(
      (_) async => Success([
        original, // the entry itself never limits itself
        fuelEntry(id: 'f0', odometerKm: 47905),
      ]),
    );
    when(() => repository.updateEntry('f1', 'v1', any()))
        .thenAnswer((_) async => Success(original));
  });

  Future<Result<FuelEntry>> update(FuelEntryDetails details) =>
      useCase(UpdateFuelEntryParams(original: original, details: details));

  test(
    'skips the odometer check when reading and date are unchanged',
    () async {
      expect(await update(fuelDetails(litres: 30)), isA<Success>());

      verifyNever(
        () => repository.getEntries(any(), before: any(named: 'before')),
      );
      verify(() => repository.updateEntry('f1', 'v1', fuelDetails(litres: 30)))
          .called(1);
    },
  );

  test('saves a reading not below the earlier fill-up', () async {
    expect(await update(fuelDetails(odometerKm: 47905)), isA<Success>());
  });

  test('rejects a reading below the earlier fill-up', () async {
    expect(
      await update(fuelDetails(odometerKm: 47000)),
      isA<Err<FuelEntry>>().having(
        (e) => e.failure,
        'failure',
        const ValidationFailure(
          ValidationReason.odometerBelowPrevious,
          limit: 47905,
        ),
      ),
    );
    verifyNever(() => repository.updateEntry(any(), any(), any()));
  });

  test('rejects invalid input', () async {
    expect(await update(fuelDetails(pricePerLitre: 0)), isA<Err<FuelEntry>>());
    verifyZeroInteractions(repository);
  });
}
