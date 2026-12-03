import '../../../../core/result/result.dart';
import '../entities/push_message.dart';

abstract interface class PushRepository {
  /// Whether this build can receive pushes (Android with Firebase set up).
  bool get isSupported;

  /// Asks for notification permission, the first time only.
  Future<Result<void>> requestPermissionOnce();

  /// Asks the push service to register this device; its ID then arrives on
  /// [watchDeviceIds].
  Future<Result<void>> registerDevice();

  /// The ID to send this device's pushes to, on every registration.
  Stream<String> watchDeviceIds();

  /// Saves [deviceId] for the signed-in user.
  Future<Result<void>> saveDeviceId(String deviceId);

  /// Stops this device receiving the user's pushes. Must run while the user
  /// is still signed in to delete the saved row.
  Future<Result<void>> unregisterDevice();

  /// Messages the user tapped, including the one that launched the app.
  Stream<PushMessage> watchOpenedMessages();

  /// Messages that arrive while the app is on screen.
  Stream<PushMessage> watchForegroundMessages();
}
