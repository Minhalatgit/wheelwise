part of 'vehicle_catalog_bloc.dart';

sealed class VehicleCatalogState extends Equatable {
  const VehicleCatalogState();

  @override
  List<Object?> get props => [];
}

final class VehicleCatalogInitial extends VehicleCatalogState {
  const VehicleCatalogInitial();
}

final class VehicleCatalogLoadSuccess extends VehicleCatalogState {
  const VehicleCatalogLoadSuccess(this.catalog);

  final VehicleCatalog catalog;

  @override
  List<Object?> get props => [catalog];
}

/// Loading failed; the form falls back to free-text make and model.
final class VehicleCatalogLoadFailure extends VehicleCatalogState {
  const VehicleCatalogLoadFailure();
}
