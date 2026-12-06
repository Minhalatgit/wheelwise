import 'package:equatable/equatable.dart';

import 'vehicle_type.dart';

/// The makes and models offered when adding a vehicle, per [VehicleType].
/// Lists are ordered most popular first. Vehicles not in the catalog are entered as free
/// text ("Other").
final class VehicleCatalog extends Equatable {
  const VehicleCatalog(this._modelsByMake);

  /// An empty catalog: every vehicle is entered as free text.
  const VehicleCatalog.empty() : _modelsByMake = const {};

  final Map<VehicleType, Map<String, List<String>>> _modelsByMake;

  List<String> makes(VehicleType type) =>
      List.unmodifiable(_modelsByMake[type]?.keys ?? const <String>[]);

  List<String> models(VehicleType type, String make) =>
      List.unmodifiable(_modelsByMake[type]?[make] ?? const <String>[]);

  @override
  List<Object?> get props => [_modelsByMake];
}
