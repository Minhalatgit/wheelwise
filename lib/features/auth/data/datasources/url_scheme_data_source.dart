import 'package:flutter/services.dart';

/// Asks iOS which URL schemes `Info.plist` registers.
abstract interface class UrlSchemeDataSource {
  Future<bool> isRegistered(String scheme);
}

/// Backed by the channel in `ios/Runner/AppDelegate.swift`.
final class UrlSchemeDataSourceImpl implements UrlSchemeDataSource {
  const UrlSchemeDataSourceImpl(this._channel);

  static const channelName = 'com.wheelwise.app/url_schemes';

  final MethodChannel _channel;

  @override
  Future<bool> isRegistered(String scheme) async {
    try {
      final schemes = await _channel.invokeListMethod<String>('registered');
      return schemes?.contains(scheme) ?? false;
    } on MissingPluginException {
      return false;
    }
  }
}
