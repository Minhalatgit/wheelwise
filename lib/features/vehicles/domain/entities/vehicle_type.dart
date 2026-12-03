/// Kind of vehicle. Stored as `car` / `bike`.
enum VehicleType {
  car(defaultOilIntervalKm: 3000),
  bike(defaultOilIntervalKm: 1000);

  const VehicleType({required this.defaultOilIntervalKm});

  /// Oil change interval the add form suggests for this type, in km.
  final int defaultOilIntervalKm;
}
