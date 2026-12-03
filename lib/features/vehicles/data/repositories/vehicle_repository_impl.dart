import 'dart:async';
import 'dart:developer';

import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/entities/vehicle_details.dart';
import '../../domain/repositories/vehicle_repository.dart';
import '../datasources/vehicle_remote_data_source.dart';
import '../models/vehicle_details_model.dart';
import '../models/vehicle_model.dart';

final class VehicleRepositoryImpl implements VehicleRepository {
  const VehicleRepositoryImpl(this._remote);

  final VehicleRemoteDataSource _remote;

  /// Stream errors become [Err] values (the same mapping as `guardResult`),
  /// so listeners never see an exception. Errors (bugs) pass through.
  @override
  Stream<Result<List<Vehicle>>>
  watchVehicles() => _remote.watchVehicles().transform(
    StreamTransformer<List<VehicleModel>, Result<List<Vehicle>>>.fromHandlers(
      handleData: (models, sink) =>
          sink.add(Success([for (final m in models) m.toEntity()])),
      handleError: (error, stackTrace, sink) {
        if (error is AppException) {
          sink.add(Err(error.toFailure()));
        } else if (error is Exception) {
          log(
            'Unexpected vehicles stream error',
            error: error,
            stackTrace: stackTrace,
          );
          sink.add(Err(UnexpectedFailure(error.toString())));
        } else {
          sink.addError(error, stackTrace);
        }
      },
    ),
  );

  @override
  Future<Result<Vehicle>> getVehicle(String id) =>
      guardResult(() async => (await _remote.getVehicle(id)).toEntity());

  @override
  Future<Result<Vehicle>> addVehicle(VehicleDetails details) => guardResult(
    () async =>
        (await _remote.addVehicle(VehicleDetailsModel.fromEntity(details)))
            .toEntity(),
  );

  @override
  Future<Result<Vehicle>> updateVehicle(String id, VehicleDetails details) =>
      guardResult(
        () async => (await _remote.updateVehicle(
          id,
          VehicleDetailsModel.fromEntity(details),
        )).toEntity(),
      );

  @override
  Future<Result<void>> deleteVehicle(String id) =>
      guardResult(() => _remote.deleteVehicle(id));

  @override
  Future<Result<void>> setDefaultVehicle(String id) =>
      guardResult(() => _remote.setDefaultVehicle(id));
}
