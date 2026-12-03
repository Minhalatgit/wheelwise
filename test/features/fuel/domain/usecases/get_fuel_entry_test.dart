import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/fuel/domain/usecases/get_fuel_entry.dart';

import '../../../../helpers/mocks/fuel_mocks.dart';
import '../../fuel_test_data.dart';

void main() {
  late MockFuelRepository repository;

  setUp(() => repository = MockFuelRepository());

  test('returns the entry or the failure from the repository', () async {
    final useCase = GetFuelEntry(repository);
    final success = Success(fuelEntry());
    when(() => repository.getEntry('f1')).thenAnswer((_) async => success);
    expect(await useCase(const GetFuelEntryParams('f1')), same(success));

    const failure = Err<Never>(NotFoundFailure());
    when(() => repository.getEntry('x')).thenAnswer((_) async => failure);
    expect(await useCase(const GetFuelEntryParams('x')), same(failure));
  });
}
