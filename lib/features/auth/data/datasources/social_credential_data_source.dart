import 'dart:developer';

import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/sha256.dart';
import '../../domain/entities/social_provider.dart';
import '../models/social_credential_response.dart';
import 'url_scheme_data_source.dart';

/// Gets an ID token from Google's or Apple's native sign-in sheet.
abstract interface class SocialCredentialDataSource {
  /// Cancelling and a missing setup are normal responses; anything else that
  /// goes wrong throws an [AuthenticationException].
  Future<SocialCredentialResponse> requestCredential(SocialProvider provider);
}

/// The call [SignInWithApple.getAppleIDCredential] makes, injected so tests
/// can replace it.
typedef AppleCredentialRequest =
    Future<AuthorizationCredentialAppleID> Function({
      required List<AppleIDAuthorizationScopes> scopes,
      String? nonce,
    });

/// OAuth client IDs from the env file. Empty means not configured.
final class GoogleClientIds {
  const GoogleClientIds({this.web = '', this.ios = ''});

  final String web;
  final String ios;
}

final class SocialCredentialDataSourceImpl
    implements SocialCredentialDataSource {
  SocialCredentialDataSourceImpl({
    required this._google,
    required this._requestAppleCredential,
    required this._urlSchemes,
    required this._clientIds,
    required this._platform,
    required this._generateNonce,
  });

  final GoogleSignIn _google;
  final AppleCredentialRequest _requestAppleCredential;
  final UrlSchemeDataSource _urlSchemes;
  final GoogleClientIds _clientIds;
  final TargetPlatform _platform;
  final String Function() _generateNonce;

  /// `GoogleSignIn.initialize` may only run once and takes the nonce, so
  /// Google's nonce lives as long as the app process.
  late final String _googleRawNonce = _generateNonce();
  Future<void>? _googleInitialization;

  static const _clientIdSuffix = '.apps.googleusercontent.com';

  @override
  Future<SocialCredentialResponse> requestCredential(SocialProvider provider) =>
      switch (provider) {
        SocialProvider.google => _requestGoogle(),
        SocialProvider.apple => _requestApple(),
      };

  /// Android identifies the app by package name and signing key, and needs
  /// the web client ID. iOS needs its own client ID and that ID's reversed
  /// form as a URL scheme: without the scheme Google's SDK raises a native
  /// exception that ends the app, so it is checked first.
  Future<bool> _isGoogleConfigured() async {
    switch (_platform) {
      case TargetPlatform.android:
        return _clientIds.web.isNotEmpty;
      case TargetPlatform.iOS:
        final id = _clientIds.ios;
        if (!id.endsWith(_clientIdSuffix)) return false;
        final name = id.substring(0, id.length - _clientIdSuffix.length);
        return _urlSchemes.isRegistered('com.googleusercontent.apps.$name');
      case TargetPlatform.fuchsia ||
          TargetPlatform.linux ||
          TargetPlatform.macOS ||
          TargetPlatform.windows:
        return false;
    }
  }

  Future<void> _initializeGoogle() async {
    try {
      await (_googleInitialization ??= _google.initialize(
        clientId: _platform == TargetPlatform.iOS ? _clientIds.ios : null,
        serverClientId: _clientIds.web.isEmpty ? null : _clientIds.web,
        nonce: sha256Hex(_googleRawNonce),
      ));
    } on Exception {
      _googleInitialization = null;
      rethrow;
    }
  }

  Future<SocialCredentialResponse> _requestGoogle() async {
    if (!await _isGoogleConfigured()) {
      return const SocialCredentialUnavailable();
    }
    try {
      await _initializeGoogle();
      final account = await _google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthenticationException('Google returned no ID token');
      }
      await _forgetGoogleAccount();
      final displayName = account.displayName?.trim() ?? '';
      return SocialCredential(
        idToken: idToken,
        rawNonce: _googleRawNonce,
        fullName: displayName.isEmpty ? null : displayName,
      );
    } on GoogleSignInException catch (e) {
      return switch (e.code) {
        GoogleSignInExceptionCode.canceled => const SocialCredentialCancelled(),
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError ||
        GoogleSignInExceptionCode.uiUnavailable => _unavailable(e),
        _ => throw AuthenticationException(e.toString()),
      };
    } on MissingPluginException catch (e) {
      return _unavailable(e);
    } on PlatformException catch (e) {
      throw AuthenticationException(e.toString());
    }
  }

  /// Supabase keeps the session; dropping Google's own lets the next sign-in
  /// pick a different account.
  Future<void> _forgetGoogleAccount() async {
    try {
      await _google.signOut();
    } on Exception catch (e, stackTrace) {
      log('Google sign-out failed', error: e, stackTrace: stackTrace);
    }
  }

  Future<SocialCredentialResponse> _requestApple() async {
    if (_platform != TargetPlatform.iOS) {
      return const SocialCredentialUnavailable();
    }
    final rawNonce = _generateNonce();
    try {
      final credential = await _requestAppleCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: sha256Hex(rawNonce),
      );
      final idToken = credential.identityToken;
      if (idToken == null) {
        throw const AuthenticationException('Apple returned no ID token');
      }
      final fullName = [
        credential.givenName,
        credential.familyName,
      ].nonNulls.join(' ').trim();
      return SocialCredential(
        idToken: idToken,
        rawNonce: rawNonce,
        fullName: fullName.isEmpty ? null : fullName,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      return switch (e.code) {
        AuthorizationErrorCode.canceled => const SocialCredentialCancelled(),
        // `unknown` is what iOS reports when the build lacks the Sign in with
        // Apple entitlement.
        AuthorizationErrorCode.unknown ||
        AuthorizationErrorCode.notHandled ||
        AuthorizationErrorCode.notInteractive => _unavailable(e),
        _ => throw AuthenticationException(e.toString()),
      };
    } on SignInWithAppleNotSupportedException catch (e) {
      return _unavailable(e);
    } on MissingPluginException catch (e) {
      return _unavailable(e);
    } on SignInWithAppleException catch (e) {
      throw AuthenticationException(e.toString());
    }
  }

  SocialCredentialResponse _unavailable(Object error) {
    log('Social sign-in unavailable', error: error);
    return const SocialCredentialUnavailable();
  }
}
