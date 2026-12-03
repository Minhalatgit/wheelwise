import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';

import '../../../../core/error/exceptions.dart';
import '../models/push_message_model.dart';

/// The device's push service. Errors are [ServerException]s.
abstract interface class PushMessagingDataSource {
  bool get isSupported;

  /// Shows the system's notification prompt where one is needed.
  Future<void> requestPermission();

  Future<void> register();

  Future<void> unregister();

  /// Firebase Installation IDs, one for every registration.
  Stream<String> get registrations;

  /// Tapped messages, starting with the one that launched the app.
  Stream<PushMessageModel> openedMessages();

  Stream<PushMessageModel> foregroundMessages();
}

final class FirebasePushMessagingDataSource implements PushMessagingDataSource {
  FirebasePushMessagingDataSource(
    this._messaging, {
    required this._onMessage,
    required this._onMessageOpened,
  });

  final FirebaseMessaging _messaging;
  final Stream<RemoteMessage> _onMessage;
  final Stream<RemoteMessage> _onMessageOpened;

  /// The launch message must open its screen once, not again after a new
  /// sign-in.
  bool _launchMessageRead = false;

  @override
  bool get isSupported => true;

  @override
  Future<void> requestPermission() => _guard(_messaging.requestPermission);

  @override
  Future<void> register() => _guard(_messaging.register);

  @override
  Future<void> unregister() => _guard(_messaging.unregister);

  @override
  Stream<String> get registrations => _messaging.onRegistered;

  @override
  Stream<PushMessageModel> openedMessages() async* {
    if (!_launchMessageRead) {
      _launchMessageRead = true;
      final launch = await _guard(_messaging.getInitialMessage);
      if (launch != null) yield _model(launch);
    }
    yield* _onMessageOpened.map(_model);
  }

  @override
  Stream<PushMessageModel> foregroundMessages() => _onMessage.map(_model);

  PushMessageModel _model(RemoteMessage message) =>
      PushMessageModel.fromJson(message.data);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (e) {
      throw ServerException(e.toString());
    } on PlatformException catch (e) {
      throw ServerException(e.toString());
    } on MissingPluginException catch (e) {
      throw ServerException(e.toString());
    }
  }
}

/// Used where push is off: iOS for now, and builds without Firebase values.
final class DisabledPushMessagingDataSource implements PushMessagingDataSource {
  const DisabledPushMessagingDataSource();

  @override
  bool get isSupported => false;

  @override
  Future<void> requestPermission() async {}

  @override
  Future<void> register() async {}

  @override
  Future<void> unregister() async {}

  @override
  Stream<String> get registrations => const Stream.empty();

  @override
  Stream<PushMessageModel> openedMessages() => const Stream.empty();

  @override
  Stream<PushMessageModel> foregroundMessages() => const Stream.empty();
}
