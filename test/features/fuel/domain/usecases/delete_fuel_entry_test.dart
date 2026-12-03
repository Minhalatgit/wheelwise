import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/fuel/domain/usecases/delete_fuel_entry.dart';

import '../../../../helpers/mocks/fuel_mocks.dart';

void main() {
  late MockFuelRepository repository;

  setUp(() => repository = MockFuelRepository());

  test('deletes through the repository and returns its result', () async {
    const failure = Err<void>(ServerFailure());
    when(() => repository.deleteEntry('f1')).thenAnswer((_) async => failure);

    final result = await DeleteFuelEntry(repository)(
      const DeleteFuelEntryParams('f1'),
    );

    expect(result, same(failure));
    verify(() => repository.deleteEntry('f1')).called(1);
  });
}
