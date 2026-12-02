import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/error/exceptions.dart';
import '../models/theme_mode_model.dart';

abstract interface class ThemeLocalDataSource {
  /// Returns the stored theme mode, or `null` if none has been saved.
  ///
  /// Throws a [CacheException] if storage cannot be read.
  Future<ThemeModeModel?> getThemeMode();

  /// Throws a [CacheException] if storage cannot be written.
  Future<void> cacheThemeMode(ThemeModeModel model);
}

final class ThemeLocalDataSourceImpl implements ThemeLocalDataSource {
  const ThemeLocalDataSourceImpl(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const _themeModeKey = 'theme_mode';

  @override
  Future<ThemeModeModel?> getThemeMode() async {
    try {
      final value = await _preferences.getString(_themeModeKey);
      return value == null ? null : ThemeModeModel(value);
    } on Exception catch (e) {
      throw CacheException(e.toString());
    }
  }

  @override
  Future<void> cacheThemeMode(ThemeModeModel model) async {
    try {
      await _preferences.setString(_themeModeKey, model.value);
    } on Exception catch (e) {
      throw CacheException(e.toString());
    }
  }
}
