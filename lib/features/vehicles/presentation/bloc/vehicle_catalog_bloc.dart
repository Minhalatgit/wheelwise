import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/vehicle_catalog.dart';
import '../../domain/usecases/get_vehicle_catalog.dart';

part 'vehicle_catalog_event.dart';
part 'vehicle_catalog_state.dart';

/// Loads the makes and models the vehicle form offers.
class VehicleCatalogBloc
    extends Bloc<VehicleCatalogEvent, VehicleCatalogState> {
  VehicleCatalogBloc({required this._getVehicleCatalog})
    : super(const VehicleCatalogInitial()) {
    on<VehicleCatalogRequested>(_onRequested, transformer: droppable());
  }

  final GetVehicleCatalog _getVehicleCatalog;

  Future<void> _onRequested(
    VehicleCatalogRequested event,
    Emitter<VehicleCatalogState> emit,
  ) async {
    final result = await _getVehicleCatalog(const NoParams());
    emit(switch (result) {
      Success(:final data) => VehicleCatalogLoadSuccess(data),
      // The form still works: every vehicle is entered as free text.
      Err() => const VehicleCatalogLoadFailure(),
    });
  }
}
