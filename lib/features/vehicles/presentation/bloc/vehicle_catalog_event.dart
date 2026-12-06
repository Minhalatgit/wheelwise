part of 'vehicle_catalog_bloc.dart';

sealed class VehicleCatalogEvent extends Equatable {
  const VehicleCatalogEvent();

  @override
  List<Object?> get props => [];
}

/// The vehicle form opened and needs its makes and models.
final class VehicleCatalogRequested extends VehicleCatalogEvent {
  const VehicleCatalogRequested();
}
