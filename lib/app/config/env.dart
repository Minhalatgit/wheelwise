import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'flavor.dart';

/// Typed access to the flavor's env file (`.env.dev` / `.env.prod`).
///
/// This is the only place `dotenv` may be read. When adding a key, update
/// `.env.example` too.
abstract final class Env {
  /// Loads `.env.<flavor>` and fails fast if a required key is missing.
  static Future<void> load(Flavor flavor) async {
    await dotenv.load(fileName: '.env.${flavor.name}');
    final missing = _requiredKeys.where((key) => _value(key).isEmpty).toList();
    if (missing.isNotEmpty) {
      throw StateError(
        'Missing ${missing.join(', ')} in .env.${flavor.name}. '
        'Copy .env.example and fill in the values.',
      );
    }
  }

  static const _supabaseUrlKey = 'SUPABASE_URL';
  static const _supabasePublishableKeyKey = 'SUPABASE_PUBLISHABLE_KEY';
  static const _requiredKeys = [_supabaseUrlKey, _supabasePublishableKeyKey];

  /// Google OAuth client IDs. Optional: empty until they exist, and Google
  /// sign-in then says it isn't available.
  static String get googleWebClientId => _value('GOOGLE_WEB_CLIENT_ID');
  static String get googleIosClientId => _value('GOOGLE_IOS_CLIENT_ID');

  /// Firebase values for push on Android. Optional: `null` unless all are
  /// set, and push is then off. `android/app/build.gradle.kts` reads the same
  /// entries.
  static ({String projectId, String senderId, String apiKey, String appId})?
  get firebaseAndroid {
    final projectId = _value('FIREBASE_PROJECT_ID');
    final senderId = _value('FIREBASE_SENDER_ID');
    final apiKey = _value('FIREBASE_ANDROID_API_KEY');
    final appId = _value('FIREBASE_ANDROID_APP_ID');
    if ([projectId, senderId, apiKey, appId].contains('')) return null;
    return (
      projectId: projectId,
      senderId: senderId,
      apiKey: apiKey,
      appId: appId,
    );
  }

  static String get supabaseUrl => _value(_supabaseUrlKey);
  static String get supabasePublishableKey =>
      _value(_supabasePublishableKeyKey);

  static const _mapsKeyAndroid = 'GOOGLE_MAPS_API_KEY_ANDROID';
  static const _mapsKeyIos = 'GOOGLE_MAPS_API_KEY_IOS';

  /// Whether this platform has a Google Maps key (optional). The native side
  /// reads the same entry from the env file: `android/app/build.gradle.kts`
  /// and `ios/Runner/AppDelegate.swift`.
  static bool get hasGoogleMapsKey =>
      dotenv.isInitialized &&
      switch (defaultTargetPlatform) {
        TargetPlatform.android => _value(_mapsKeyAndroid).isNotEmpty,
        TargetPlatform.iOS => _value(_mapsKeyIos).isNotEmpty,
        _ => false,
      };

  static String _value(String key) => dotenv.env[key]?.trim() ?? '';
}
