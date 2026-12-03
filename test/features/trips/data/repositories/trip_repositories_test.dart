import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/trips/data/models/place_model.dart';
import 'package:wheelwise/features/trips/data/models/trip_model.dart';
import 'package:wheelwise/features/trips/data/models/trip_session_model.dart';
import 'package:wheelwise/features/trips/data/repositories/place_name_repository_impl.dart';
import 'package:wheelwise/features/trips/data/repositories/trip_recorder_repository_impl.dart';
import 'package:wheelwise/features/trips/data/repositories/trip_repository_impl.dart';
import 'package:wheelwise/features/trips/domain/entities/geo_point.dart';
import 'package:wheelwise/features/trips/domain/entities/location_access.dart';
import 'package:wheelwise/features/trips/domain/entities/trip_session.dart';

import '../../../../helpers/mocks/trips_mocks.dart';

const _failures = <(AppException, Type)>[
  (NetworkException(), NetworkFailure),
  (ServerException(), ServerFailure),
  (PermissionException(), PermissionFailure),
  (NotFoundException(), NotFoundFailure),
  (AuthenticationException(), AuthenticationFailure),
  (CacheException(), CacheFailure),
];

void main() {
  final model = TripModel.fromJson(
    jsonDecode(File('test/fixtures/trip.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final stored = TripSessionModel(
    id: 't1',
    userId: 'u1',
    vehicleId: 'v1',
    vehicleName: 'Corolla',
    startedAt: DateTime.utc(2026, 12, 3),
  );

  setUpAll(() {
    registerFallbackValue(model);
    registerFallbackValue(stored);
  });

  group('TripRepositoryImpl', () {
    late MockTripRemoteDataSource remote;
    late TripRepositoryImpl repository;

    setUp(() {
      remote = MockTripRemoteDataSource();
      repository = TripRepositoryImpl(remote);
    });

    test('maps models to entities', () async {
      when(() => remote.getTrips('v1')).thenAnswer((_) async => [model]);
      when(() => remote.getTrip('t1')).thenAnswer((_) async => model);
      when(() => remote.saveTrip(any())).thenAnswer((_) async {});
      when(() => remote.deleteTrip('t1')).thenAnswer((_) async {});

      final list = await repository.getTrips('v1') as Success;
      expect(list.data, [model.toEntity()]);
      final one = await repository.getTrip('t1') as Success;
      expect(one.data, model.toEntity());
      expect(await repository.saveTrip(model.toEntity()), isA<Success>());
      verify(() => remote.saveTrip(model)).called(1);
      expect(await repository.deleteTrip('t1'), isA<Success>());
    });

    test('maps every exception to its failure', () async {
      for (final (exception, failure) in _failures) {
        when(() => remote.getTrips('v1')).thenThrow(exception);
        when(() => remote.getTrip('t1')).thenThrow(exception);
        when(() => remote.saveTrip(any())).thenThrow(exception);
        when(() => remote.deleteTrip('t1')).thenThrow(exception);

        for (final result in [
          await repository.getTrips('v1'),
          await repository.getTrip('t1'),
          await repository.saveTrip(model.toEntity()),
          await repository.deleteTrip('t1'),
        ]) {
          expect((result as Err).failure.runtimeType, failure);
        }
      }
    });
  });

  group('PlaceNameRepositoryImpl', () {
    test('returns the name, or the failure', () async {
      final dataSource = MockPlaceNameDataSource();
      final repository = PlaceNameRepositoryImpl(dataSource);
      when(() => dataSource.getPlace(1, 2))
          .thenAnswer((_) async => const PlaceModel(locality: 'Karachi'));
      expect(
        (await repository.getPlaceName(const GeoPoint(1, 2)) as Success).data,
        'Karachi',
      );

      when(() => dataSource.getPlace(1, 2)).thenThrow(const NetworkException());
      expect(
        await repository.getPlaceName(const GeoPoint(1, 2)),
        isA<Err<String?>>(),
      );
    });
  });

  group('TripRecorderRepositoryImpl', () {
    late MockTripBufferDataSource buffer;
    late MockRecordingServiceDataSource service;
    late MockLocationDataSource location;
    late String? userId;
    late TripRecorderRepositoryImpl repository;

    setUp(() {
      buffer = MockTripBufferDataSource();
      service = MockRecordingServiceDataSource();
      location = MockLocationDataSource();
      userId = 'u1';
      repository = TripRecorderRepositoryImpl(
        buffer,
        service,
        location,
        currentUserId: () => userId,
      );
      when(() => buffer.readSession()).thenAnswer((_) async => stored);
      when(() => buffer.readPoints()).thenAnswer((_) async => []);
      when(() => buffer.writeSession(any())).thenAnswer((_) async {});
      when(() => buffer.clear()).thenAnswer((_) async {});
      when(() => service.isRunning()).thenAnswer((_) async => true);
      when(() => service.stop()).thenAnswer((_) async {});
      when(() => service.start(vehicleName: any(named: 'vehicleName')))
          .thenAnswer((_) async {});
    });

    Future<Result<void>> start() => repository.start(
      vehicleId: 'v1',
      vehicleName: 'Corolla',
      startedAt: stored.startedAt,
    );

    test('reads the buffered trip with its recording state', () async {
      final result = await repository.getSession() as Success<TripSession?>;

      expect(result.data!.isRecording, isTrue);
      expect(result.data!.vehicleName, 'Corolla');
    });

    test('hides another account\'s trip', () async {
      userId = 'u2';

      expect((await repository.getSession() as Success).data, isNull);
      expect(await repository.resume(), isA<Err<void>>());
      expect(await repository.markEnded(stored.startedAt), isA<Err<void>>());
    });

    test('start writes a new trip with a UUID and starts recording', () async {
      expect(await start(), isA<Success<void>>());

      final written =
          verify(() => buffer.writeSession(captureAny())).captured.single
              as TripSessionModel;
      expect(
        written.id,
        matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab]')),
      );
      expect(written.userId, 'u1');
      verify(() => service.start(vehicleName: 'Corolla')).called(1);
    });

    test('start removes the buffer when recording cannot begin', () async {
      when(() => service.start(vehicleName: any(named: 'vehicleName')))
          .thenThrow(const CacheException());

      expect((await start() as Err).failure, isA<CacheFailure>());
      verify(() => buffer.clear()).called(2);
    });

    test('start needs a signed-in user', () async {
      userId = null;

      expect((await start() as Err).failure, isA<AuthenticationFailure>());
    });

    test('resume, end, stop and clear', () async {
      expect(await repository.resume(), isA<Success<void>>());
      expect(
        await repository.markEnded(stored.startedAt),
        isA<Success<void>>(),
      );
      verify(() => buffer.writeSession(stored.ended(stored.startedAt)))
          .called(1);
      expect(await repository.stop(), isA<Success<void>>());
      expect(await repository.clear(), isA<Success<void>>());
      verify(() => buffer.clear()).called(1);
    });

    test('permissions and settings', () async {
      when(() => location.getAccess())
          .thenAnswer((_) async => LocationAccess.denied);
      when(() => location.requestAccess())
          .thenThrow(const PermissionException());
      when(() => location.openAppSettings()).thenAnswer((_) async {});
      when(() => location.openLocationSettings()).thenAnswer((_) async {});
      when(() => service.requestNotificationPermission())
          .thenAnswer((_) async => true);

      expect(
        (await repository.getLocationAccess() as Success).data,
        LocationAccess.denied,
      );
      expect(
        (await repository.requestLocationAccess() as Err).failure,
        isA<PermissionFailure>(),
      );
      await repository.openSettings(LocationAccess.serviceOff);
      verify(() => location.openLocationSettings()).called(1);
      await repository.openSettings(LocationAccess.deniedForever);
      verify(() => location.openAppSettings()).called(1);
      expect(
        (await repository.requestNotificationPermission() as Success).data,
        isTrue,
      );
    });

    test('buffer errors become CacheFailure', () async {
      when(() => buffer.readSession()).thenThrow(const CacheException());

      expect(
        (await repository.getSession() as Err).failure,
        isA<CacheFailure>(),
      );
    });
  });
}
