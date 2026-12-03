/// Keeps a trip recording while the app is in the background, with the
/// "Recording trip" notification. Errors are `CacheException`s.
abstract interface class RecordingServiceDataSource {
  Future<bool> isRunning();

  /// Starts recording the buffered trip.
  Future<void> start({required String vehicleName});

  Future<void> stop();

  /// Asks for notification permission; `true` when allowed.
  Future<bool> requestNotificationPermission();
}
