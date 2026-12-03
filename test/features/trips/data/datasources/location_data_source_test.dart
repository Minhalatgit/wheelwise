import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/features/trips/data/datasources/location_data_source.dart';
import 'package:wheelwise/features/trips/domain/entities/location_access.dart';

import '../../../../helpers/mocks/trips_mocks.dart';

void main() {
  late MockGeolocatorPlatform geolocator;
  late LocationDataSource dataSource;

  setUp(() {
    geolocator = MockGeolocatorPlatform();
    dataSource = LocationDataSourceImpl(geolocator);
    when(() => geolocator.isLocationServiceEnabled())
        .thenAnswer((_) async => true);
    when(() => geolocator.getLocationAccuracy())
        .thenAnswer((_) async => LocationAccuracyStatus.precise);
  });

  void stubPermission(LocationPermission permission) {
    when(() => geolocator.checkPermission())
        .thenAnswer((_) async => permission);
    when(() => geolocator.requestPermission())
        .thenAnswer((_) async => permission);
  }

  test('maps every permission', () async {
    for (final (permission, access) in [
      (LocationPermission.denied, LocationAccess.denied),
      (LocationPermission.unableToDetermine, LocationAccess.denied),
      (LocationPermission.deniedForever, LocationAccess.deniedForever),
      (LocationPermission.whileInUse, LocationAccess.granted),
      (LocationPermission.always, LocationAccess.granted),
    ]) {
      stubPermission(permission);
      expect(await dataSource.getAccess(), access, reason: '$permission');
      expect(await dataSource.requestAccess(), access, reason: '$permission');
    }
  });

  test('reports approximate-only access and location switched off', () async {
    stubPermission(LocationPermission.whileInUse);
    when(() => geolocator.getLocationAccuracy())
        .thenAnswer((_) async => LocationAccuracyStatus.reduced);
    expect(await dataSource.getAccess(), LocationAccess.imprecise);

    when(() => geolocator.isLocationServiceEnabled())
        .thenAnswer((_) async => false);
    expect(await dataSource.getAccess(), LocationAccess.serviceOff);
    expect(await dataSource.requestAccess(), LocationAccess.serviceOff);
  });

  test('platform errors become PermissionException', () async {
    when(() => geolocator.openAppSettings())
        .thenThrow(PlatformException(code: 'x'));

    await expectLater(
      dataSource.openAppSettings(),
      throwsA(isA<PermissionException>()),
    );
  });

  test('maps positions to points', () async {
    final time = DateTime.utc(2026, 12, 3);
    when(
      () => geolocator.getPositionStream(
        locationSettings: any(named: 'locationSettings'),
      ),
    ).thenAnswer(
      (_) => Stream.value(
        Position(
          latitude: 24.8,
          longitude: 67,
          timestamp: time,
          accuracy: 7,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        ),
      ),
    );

    final point = await dataSource.positions().first;

    expect((point.latitude, point.accuracyM, point.time), (24.8, 7, time));
  });
}
