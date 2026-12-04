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
    final mapboxToken = _value(_mapboxTokenKey);
    if (mapboxToken.isNotEmpty && !mapboxToken.startsWith(_publicTokenPrefix)) {
      throw StateError(
        '$_mapboxTokenKey in .env.${flavor.name} must be a public (pk.) '
        'token. Env files ship inside the app.',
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

  static const _mapboxTokenKey = 'MAPBOX_ACCESS_TOKEN';
  static const _publicTokenPrefix = 'pk.';

  /// The public Mapbox token for the trip map. Optional: `null` when unset,
  /// and the map then shows a placeholder. [load] rejects any other kind of
  /// token, because env files ship inside the app.
  static String? get mapboxAccessToken {
    if (!dotenv.isInitialized) return null;
    final token = _value(_mapboxTokenKey);
    return token.startsWith(_publicTokenPrefix) ? token : null;
  }

  /// Pages and address outside the app. Optional: `null` when unset, and the
  /// link then says it is coming soon.
  static Uri? get termsUrl => _webUrl('TERMS_URL');
  static Uri? get privacyUrl => _webUrl('PRIVACY_URL');
  static Uri? get supportEmail {
    final email = _value('SUPPORT_EMAIL');
    return email.isEmpty ? null : Uri(scheme: 'mailto', path: email);
  }

  static Uri? _webUrl(String key) {
    final uri = Uri.tryParse(_value(key));
    return uri != null && uri.isScheme('https') ? uri : null;
  }

  static String _value(String key) => dotenv.env[key]?.trim() ?? '';
}
