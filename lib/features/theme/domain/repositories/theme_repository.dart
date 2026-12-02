import '../../../../core/result/result.dart';
import '../entities/app_theme_mode.dart';

abstract interface class ThemeRepository {
  /// Returns the saved theme mode, or [AppThemeMode.system] if none is saved.
  Future<Result<AppThemeMode>> getThemeMode();

  Future<Result<void>> setThemeMode(AppThemeMode mode);
}
