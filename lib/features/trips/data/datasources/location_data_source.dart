import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/error/exceptions.dart';
import '../../domain/entities/location_access.dart';
import '../models/track_point_model.dart';

/// The device's location and its permission. Only "While using the app"
/// access is ever asked for.
abstract interface class LocationDataSource {
  Future<LocationAccess> getAccess();

  Future<LocationAccess> requestAccess();

  Future<void> openLocationSettings();

  Future<void> openAppSettings();

  /// GPS readings while someone listens.
  Stream<TrackPointModel> positions();
}

final class LocationDataSourceImpl implements LocationDataSource {
  const LocationDataSourceImpl(this._geolocator);

  final GeolocatorPlatform _geolocator;

  /// Metres between readings; none arrive while standing still.
  static const _distanceFilter = 5;

  @override
  Future<LocationAccess> getAccess() => _guard(() async {
    if (!await _geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceOff;
    }
    return _access(await _geolocator.checkPermission());
  });

  @override
  Future<LocationAccess> requestAccess() => _guard(() async {
    if (!await _geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceOff;
    }
    return _access(await _geolocator.requestPermission());
  });

  Future<LocationAccess> _access(LocationPermission permission) async {
    switch (permission) {
      case LocationPermission.denied || LocationPermission.unableToDetermine:
        return LocationAccess.denied;
      case LocationPermission.deniedForever:
        return LocationAccess.deniedForever;
      case LocationPermission.whileInUse || LocationPermission.always:
        return await _geolocator.getLocationAccuracy() ==
                LocationAccuracyStatus.reduced
            ? LocationAccess.imprecise
            : LocationAccess.granted;
    }
  }

  @override
  Future<void> openLocationSettings() =>
      _guard(() async => await _geolocator.openLocationSettings());

  @override
  Future<void> openAppSettings() =>
      _guard(() async => await _geolocator.openAppSettings());

  @override
  Stream<TrackPointModel> positions() => _geolocator
      .getPositionStream(locationSettings: _settings())
      .map(
        (position) => TrackPointModel(
          latitude: position.latitude,
          longitude: position.longitude,
          time: position.timestamp.toUtc(),
          accuracyM: position.accuracy,
        ),
      );

  LocationSettings _settings() => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => AppleSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: _distanceFilter,
      activityType: ActivityType.automotiveNavigation,
      // Keeps recording with the screen locked or the app in the
      // background, with the system's blue indicator.
      allowBackgroundLocationUpdates: true,
      showBackgroundLocationIndicator: true,
      pauseLocationUpdatesAutomatically: false,
    ),
    // No foreground notification here: the app's own service provides it.
    _ => AndroidSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: _distanceFilter,
      intervalDuration: const Duration(seconds: 2),
    ),
  };

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException catch (e) {
      throw PermissionException(e.toString());
    } on PermissionDefinitionsNotFoundException catch (e) {
      throw PermissionException(e.toString());
    } on PermissionRequestInProgressException catch (e) {
      throw PermissionException(e.toString());
    }
  }
}
