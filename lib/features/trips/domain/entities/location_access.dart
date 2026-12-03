/// Whether trips can read the device's location.
enum LocationAccess {
  granted,

  /// Not granted, but the system can still be asked.
  denied,

  /// Only the app's settings page can change it.
  deniedForever,

  /// Only an approximate location is allowed, which can't record a route.
  imprecise,

  /// Location services are switched off on the device.
  serviceOff,
}
