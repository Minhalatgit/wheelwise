import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/oil_change/domain/entities/oil_change_details.dart';
import 'package:wheelwise/features/oil_change/domain/usecases/log_oil_change.dart';

import '../../../../helpers/mocks/oil_change_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../oil_change_test_data.dart';

void main() {
  late MockOilChangeRepository changes;
  late MockVehicleRepository vehicles;
  late MockOilReminderRepository reminders;
  late LogOilChange logOilChange;

  setUpAll(() => registerFallbackValue(details));

  setUp(() {
    changes = MockOilChangeRepository();
    vehicles = MockVehicleRepository();
    reminders = MockOilReminderRepository();
    logOilChange = LogOilChange(
      changes,
      vehicles,
      reminders,
      now: () => DateTime(2026, 12, 3, 15),
    );
    when(() => vehicles.getVehicle('v1'))
        .thenAnswer((_) async => Success(corolla));
    when(() => changes.getOverview('v1'))
        .thenAnswer((_) async => Success(overview));
    when(() => changes.logOilChange(any()))
        .thenAnswer((_) async => const Success(null));
    when(reminders.requestPermission)
        .thenAnswer((_) async => const Success(true));
  });

  OilChangeDetails input({DateTime? date, int km = 48250, double cost = 10}) =>
      OilChangeDetails(
        vehicleId: 'v1',
        date: date ?? DateTime(2026, 12, 3),
        odometerKm: km,
        cost: cost,
        oilDescription: '  ',
      );

  test('saves the normalized details and asks for permission', () async {
    final result = await logOilChange(LogOilChangeParams(input(cost: 1.005)));

    expect((result as Success).data, isTrue);
    final saved =
        verify(() => changes.logOilChange(captureAny())).captured.single
            as OilChangeDetails;
    expect(saved.oilDescription, isNull);
    verify(reminders.requestPermission).called(1);
  });

  test('reports a refused permission', () async {
    when(reminders.requestPermission)
        .thenAnswer((_) async => const Success(false));

    final result = await logOilChange(LogOilChangeParams(input()));

    expect((result as Success).data, isFalse);
  });

  test('rejects a future date without saving', () async {
    final result = await logOilChange(
      LogOilChangeParams(input(date: DateTime(2026, 12, 4))),
    );

    expect(
      (result as Err).failure,
      const ValidationFailure(ValidationReason.invalidInput),
    );
    verifyNever(() => changes.logOilChange(any()));
  });

  test("today can't be below the vehicle's odometer", () async {
    final result = await logOilChange(LogOilChangeParams(input(km: 48000)));

    expect(
      (result as Err).failure,
      const ValidationFailure(
        ValidationReason.odometerBelowPrevious,
        limit: 48250,
      ),
    );
  });

  test("can't be below an earlier oil change", () async {
    final result = await logOilChange(
      LogOilChangeParams(input(date: DateTime(2026, 11), km: 45000)),
    );

    expect(
      (result as Err).failure,
      const ValidationFailure(
        ValidationReason.odometerBelowPrevious,
        limit: 46000,
      ),
    );
  });

  test('allows back-filling history', () async {
    final result = await logOilChange(
      LogOilChangeParams(input(date: DateTime(2026, 9), km: 44000)),
    );

    expect(result, isA<Success<bool>>());
  });

  test('passes read and write failures through', () async {
    when(() => changes.logOilChange(any()))
        .thenAnswer((_) async => const Err(ServerFailure()));
    var result = await logOilChange(LogOilChangeParams(input()));
    expect((result as Err).failure, const ServerFailure());

    when(() => changes.getOverview('v1'))
        .thenAnswer((_) async => const Err(NetworkFailure()));
    result = await logOilChange(LogOilChangeParams(input()));
    expect((result as Err).failure, const NetworkFailure());

    when(() => vehicles.getVehicle('v1'))
        .thenAnswer((_) async => const Err(NotFoundFailure()));
    result = await logOilChange(LogOilChangeParams(input()));
    expect((result as Err).failure, const NotFoundFailure());
  });
}
