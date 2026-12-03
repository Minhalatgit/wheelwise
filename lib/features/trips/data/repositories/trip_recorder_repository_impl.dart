import 'dart:math';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/location_access.dart';
import '../../domain/entities/trip_session.dart';
import '../../domain/repositories/trip_recorder_repository.dart';
import '../datasources/location_data_source.dart';
import '../datasources/recording_service_data_source.dart';
import '../datasources/trip_buffer_data_source.dart';
import '../models/trip_session_model.dart';

final class TripRecorderRepositoryImpl implements TripRecorderRepository {
  TripRecorderRepositoryImpl(
    this._buffer,
    this._service,
    this._location, {
    required this.currentUserId,
    Random? random,
  }) : _random = random ?? Random.secure();

  final TripBufferDataSource _buffer;
  final RecordingServiceDataSource _service;
  final LocationDataSource _location;
  final String? Function() currentUserId;
  final Random _random;

  /// The buffered trip, if it belongs to the signed-in user.
  Future<TripSessionModel?> _own() async {
    final session = await _buffer.readSession();
    return session?.userId == currentUserId() ? session : null;
  }

  @override
  Future<Result<TripSession?>> getSession() => guardResult(() async {
    final session = await _own();
    if (session == null) return null;
    final points = await _buffer.readPoints();
    return session.toEntity(
      points: [for (final p in points) p.toEntity()],
      isRecording: session.endedAt == null && await _service.isRunning(),
    );
  });

  @override
  Future<Result<void>> start({
    required String vehicleId,
    required String vehicleName,
    required DateTime startedAt,
  }) => guardResult(() async {
    final userId = currentUserId();
    if (userId == null) throw const AuthenticationException('Signed out');
    // Anything left over (e.g. another account's trip) is replaced.
    await _service.stop();
    await _buffer.clear();
    await _buffer.writeSession(
      TripSessionModel(
        id: _uuid(),
        userId: userId,
        vehicleId: vehicleId,
        vehicleName: vehicleName,
        startedAt: startedAt,
      ),
    );
    try {
      await _service.start(vehicleName: vehicleName);
    } on AppException {
      await _buffer.clear();
      rethrow;
    }
  });

  @override
  Future<Result<void>> resume() => guardResult(() async {
    final session = await _own();
    if (session == null) throw const NotFoundException('No trip to resume');
    await _service.start(vehicleName: session.vehicleName);
  });

  @override
  Future<Result<void>> stop() => guardResult(_service.stop);

  @override
  Future<Result<void>> markEnded(DateTime endedAt) => guardResult(() async {
    final session = await _own();
    if (session == null) throw const NotFoundException('No trip to end');
    await _buffer.writeSession(session.ended(endedAt));
  });

  @override
  Future<Result<void>> clear() => guardResult(() async {
    await _service.stop();
    await _buffer.clear();
  });

  @override
  Future<Result<LocationAccess>> getLocationAccess() =>
      guardResult(_location.getAccess);

  @override
  Future<Result<LocationAccess>> requestLocationAccess() =>
      guardResult(_location.requestAccess);

  @override
  Future<Result<void>> openSettings(LocationAccess access) => guardResult(
    () => access == LocationAccess.serviceOff
        ? _location.openLocationSettings()
        : _location.openAppSettings(),
  );

  @override
  Future<Result<bool>> requestNotificationPermission() =>
      guardResult(_service.requestNotificationPermission);

  /// A random (version 4) UUID.
  String _uuid() {
    final bytes = List.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')]
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
