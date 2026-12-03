/// Facts about the app build shown to the user.
abstract final class AppInfo {
  /// The marketing version, without the build number. Must match `version:`
  /// in `pubspec.yaml`; `test/app/config/app_info_test.dart` checks it.
  ///
  /// TODO(decision): read it from the platform instead (needs
  /// `package_info_plus`, which is not in PLAN.md section 5).
  static const String version = '0.1.0';
}
