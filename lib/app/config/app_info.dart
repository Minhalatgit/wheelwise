/// Facts about the app build shown to the user.
abstract final class AppInfo {
  /// The marketing version, without the build number. Must match `version:`
  /// in `pubspec.yaml`; `test/app/config/app_info_test.dart` checks it.
  /// A constant, not read from the platform, because `package_info_plus` is
  /// not an approved package (decided 2026-12-03).
  static const String version = '0.1.0';
}
