import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/vehicles/data/models/vehicle_details_model.dart';
import 'package:wheelwise/features/vehicles/data/models/vehicle_model.dart';
import 'package:wheelwise/features/vehicles/data/repositories/vehicle_repository_impl.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';

import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../vehicle_test_data.dart';

void main() {
  late MockVehicleRemoteDataSource remote;
  late VehicleRepositoryImpl repository;

  VehicleModel modelOf(Vehicle v) => VehicleModel(
    id: v.id,
    type: v.type,
    make: v.make,
    model: v.model,
    year: v.year,
    registrationNo: v.registrationNo,
    fuelType: v.fuelType,
    odometerKm: v.odometerKm,
    oilIntervalKm: v.oilIntervalKm,
    isDefault: v.isDefault,
    createdAt: v.createdAt,
  );

  final exceptionCases = <(AppException, Failure)>[
    (const ServerException('x'), const ServerFailure('x')),
    (const NetworkException('x'), const NetworkFailure('x')),
    (const PermissionException('x'), const PermissionFailure('x')),
    (const NotFoundException('x'), const NotFoundFailure('x')),
    (const RateLimitException('x'), const RateLimitFailure('x')),
    (
      const DuplicateRegistrationException('x'),
      const ValidationFailure(
        ValidationReason.duplicateRegistration,
        message: 'x',
      ),
    ),
  ];

  setUpAll(
    () => registerFallbackValue(VehicleDetailsModel.fromEntity(hondaDetails)),
  );

  setUp(() {
    remote = MockVehicleRemoteDataSource();
    repository = VehicleRepositoryImpl(remote);
  });

  group('watchVehicles', () {
    test('emits the vehicles as entities, and errors as failures', () {
      final controller = StreamController<List<VehicleModel>>();
      when(remote.watchVehicles).thenAnswer((_) => controller.stream);

      expect(
        repository.watchVehicles(),
        emitsInOrder([
          Success([corolla, honda]),
          const Err<List<Vehicle>>(NetworkFailure('offline')),
          isA<Err<List<Vehicle>>>().having(
            (e) => e.failure,
            'failure',
            isA<UnexpectedFailure>(),
          ),
          Success([corolla]),
          emitsDone,
        ]),
      );

      controller
        ..add([modelOf(corolla), modelOf(honda)])
        ..addError(const NetworkException('offline'))
        ..addError(const FormatException('bad row'))
        ..add([modelOf(corolla)])
        ..close();
    });

    test('lets Errors (bugs) through', () {
      when(remote.watchVehicles)
          .thenAnswer((_) => Stream.error(StateError('bug')));

      expect(repository.watchVehicles(), emitsError(isStateError));
    });
  });

  group('getVehicle', () {
    test('returns the entity', () async {
      when(() => remote.getVehicle('v1'))
          .thenAnswer((_) async => modelOf(corolla));

      expect(await repository.getVehicle('v1'), Success(corolla));
    });

    for (final (exception, failure) in exceptionCases) {
      test('maps ${exception.runtimeType} to ${failure.runtimeType}', () async {
        when(() => remote.getVehicle('v1')).thenThrow(exception);

        expect(await repository.getVehicle('v1'), Err<Vehicle>(failure));
      });
    }

    test('maps unknown exceptions to UnexpectedFailure', () async {
      when(() => remote.getVehicle('v1'))
          .thenThrow(const FormatException('bad'));

      final result = await repository.getVehicle('v1');

      expect((result as Err<Vehicle>).failure, isA<UnexpectedFailure>());
    });
  });

  group('addVehicle', () {
    test('sends the details and returns the new vehicle', () async {
      when(() => remote.addVehicle(any()))
          .thenAnswer((_) async => modelOf(honda));

      expect(await repository.addVehicle(hondaDetails), Success(honda));
      final sent =
          verify(() => remote.addVehicle(captureAny())).captured.single
              as VehicleDetailsModel;
      expect(sent.toEntity(), hondaDetails);
    });

    for (final (exception, failure) in exceptionCases) {
      test('maps ${exception.runtimeType} to ${failure.runtimeType}', () async {
        when(() => remote.addVehicle(any())).thenThrow(exception);

        expect(
          await repository.addVehicle(hondaDetails),
          Err<Vehicle>(failure),
        );
      });
    }
  });

  group('updateVehicle', () {
    test('sends the details for the id and returns the vehicle', () async {
      when(() => remote.updateVehicle(any(), any()))
          .thenAnswer((_) async => modelOf(honda));

      expect(
        await repository.updateVehicle('v2', hondaDetails),
        Success(honda),
      );
      final sent =
          verify(() => remote.updateVehicle('v2', captureAny())).captured.single
              as VehicleDetailsModel;
      expect(sent.toEntity(), hondaDetails);
    });

    for (final (exception, failure) in exceptionCases) {
      test('maps ${exception.runtimeType} to ${failure.runtimeType}', () async {
        when(() => remote.updateVehicle(any(), any())).thenThrow(exception);

        expect(
          await repository.updateVehicle('v2', hondaDetails),
          Err<Vehicle>(failure),
        );
      });
    }
  });

  group('deleteVehicle', () {
    test('succeeds', () async {
      when(() => remote.deleteVehicle('v1')).thenAnswer((_) async {});

      expect(await repository.deleteVehicle('v1'), isA<Success<void>>());
      verify(() => remote.deleteVehicle('v1')).called(1);
    });

    for (final (exception, failure) in exceptionCases) {
      test('maps ${exception.runtimeType} to ${failure.runtimeType}', () async {
        when(() => remote.deleteVehicle('v1')).thenThrow(exception);

        expect(await repository.deleteVehicle('v1'), Err<void>(failure));
      });
    }
  });

  group('setDefaultVehicle', () {
    test('succeeds', () async {
      when(() => remote.setDefaultVehicle('v2')).thenAnswer((_) async {});

      expect(await repository.setDefaultVehicle('v2'), isA<Success<void>>());
      verify(() => remote.setDefaultVehicle('v2')).called(1);
    });

    for (final (exception, failure) in exceptionCases) {
      test('maps ${exception.runtimeType} to ${failure.runtimeType}', () async {
        when(() => remote.setDefaultVehicle('v2')).thenThrow(exception);

        expect(await repository.setDefaultVehicle('v2'), Err<void>(failure));
      });
    }
  });
}
