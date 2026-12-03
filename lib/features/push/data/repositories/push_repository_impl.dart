import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/push_message.dart';
import '../../domain/repositories/push_repository.dart';
import '../datasources/device_token_remote_data_source.dart';
import '../datasources/push_messaging_data_source.dart';
import '../datasources/push_prompt_local_data_source.dart';

final class PushRepositoryImpl implements PushRepository {
  PushRepositoryImpl(
    this._messaging,
    this._tokens,
    this._prompt, {
    required this._platform,
    this._unregisterTimeout = const Duration(seconds: 5),
  });

  final PushMessagingDataSource _messaging;
  final DeviceTokenRemoteDataSource _tokens;
  final PushPromptLocalDataSource _prompt;

  /// `android` or `ios`, as stored in `device_tokens.platform`.
  final String _platform;

  /// Signing out waits for this, so it must not hang without a connection.
  final Duration _unregisterTimeout;

  @override
  bool get isSupported => _messaging.isSupported;

  /// The ID last saved, whose row signing out deletes. The device registers
  /// at every start, so it is known whenever a user is signed in.
  String? _deviceId;

  @override
  Future<Result<void>> requestPermissionOnce() => guardResult(() async {
    if (!isSupported || await _prompt.wasAsked()) return;
    await _messaging.requestPermission();
    await _prompt.markAsked();
  });

  @override
  Future<Result<void>> registerDevice() => guardResult(_messaging.register);

  @override
  Stream<String> watchDeviceIds() => _messaging.registrations;

  @override
  Future<Result<void>> saveDeviceId(String deviceId) => guardResult(() async {
    _deviceId = deviceId;
    await _tokens.save(deviceId, platform: _platform);
  });

  @override
  Future<Result<void>> unregisterDevice() => guardResult(() async {
    if (!isSupported) return;
    final id = _deviceId;
    try {
      if (id != null) await _tokens.delete(id).timeout(_unregisterTimeout);
      _deviceId = null;
    } finally {
      // Stops delivery even if the row couldn't be deleted; the server then
      // removes the row on its next send.
      await _messaging.unregister().timeout(_unregisterTimeout);
    }
  });

  @override
  Stream<PushMessage> watchOpenedMessages() =>
      _messaging.openedMessages().map((model) => model.toEntity());

  @override
  Stream<PushMessage> watchForegroundMessages() =>
      _messaging.foregroundMessages().map((model) => model.toEntity());
}
