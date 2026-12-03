import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/fuel/data/models/fuel_entry_details_model.dart';
import 'package:wheelwise/features/fuel/data/models/fuel_entry_model.dart';
import 'package:wheelwise/features/fuel/data/repositories/fuel_repository_impl.dart';

import '../../../../helpers/mocks/fuel_mocks.dart';
import '../../fuel_test_data.dart';

void main() {
  late MockFuelRemoteDataSource remote;
  late FuelRepositoryImpl repository;

  final model = FuelEntryModel(
    id: 'f1',
    vehicleId: 'v1',
    date: today,
    odometerKm: 48300,
    litres: 32,
    pricePerLitre: 285,
    totalAmount: 9120,
    isFullTank: true,
    station: 'Shell Clifton',
  );

  setUpAll(
    () => registerFallbackValue(
      FuelEntryDetailsModel.fromEntity('v1', fuelDetails()),
    ),
  );

  setUp(() {
    remote = MockFuelRemoteDataSource();
    repository = FuelRepositoryImpl(remote);
  });

  Matcher succeedsWith(Object? data) =>
      isA<Success<Object?>>().having((s) => s.data, 'data', data);

  test('maps models to entities', () async {
    when(() => remote.getEntries('v1', before: today))
        .thenAnswer((_) async => [model]);
    when(() => remote.getEntry('f1')).thenAnswer((_) async => model);
    when(() => remote.addEntry(any())).thenAnswer((_) async => model);
    when(() => remote.updateEntry('f1', any())).thenAnswer((_) async => model);
    when(() => remote.deleteEntry('f1')).thenAnswer((_) async {});

    final list = await repository.getEntries('v1', before: today);
    expect((list as Success).data, [fuelEntry()]);
    expect(await repository.getEntry('f1'), succeedsWith(fuelEntry()));
    expect(
      await repository.addEntry('v1', fuelDetails()),
      succeedsWith(fuelEntry()),
    );
    expect(
      await repository.updateEntry('f1', 'v1', fuelDetails()),
      succeedsWith(fuelEntry()),
    );
    expect(await repository.deleteEntry('f1'), isA<Success<void>>());

    final sent =
        verify(() => remote.addEntry(captureAny())).captured.single
            as FuelEntryDetailsModel;
    expect(sent.vehicleId, 'v1');
    expect(sent.totalAmount, 9120);
  });

  for (final (exception, failure) in <(Exception, Type)>[
    (const ServerException(), ServerFailure),
    (const NetworkException(), NetworkFailure),
    (const AuthenticationException(), AuthenticationFailure),
    (const RateLimitException(), RateLimitFailure),
    (const NotFoundException(), NotFoundFailure),
    (const PermissionException(), PermissionFailure),
    (const FormatException(), UnexpectedFailure),
  ]) {
    test('every method maps ${exception.runtimeType} to $failure', () async {
      when(() => remote.getEntries('v1', before: today)).thenThrow(exception);
      when(() => remote.getEntry('f1')).thenThrow(exception);
      when(() => remote.addEntry(any())).thenThrow(exception);
      when(() => remote.updateEntry('f1', any())).thenThrow(exception);
      when(() => remote.deleteEntry('f1')).thenThrow(exception);

      for (final result in [
        await repository.getEntries('v1', before: today),
        await repository.getEntry('f1'),
        await repository.addEntry('v1', fuelDetails()),
        await repository.updateEntry('f1', 'v1', fuelDetails()),
        await repository.deleteEntry('f1'),
      ]) {
        expect((result as Err).failure.runtimeType, failure);
      }
    });
  }
}
