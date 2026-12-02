import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/app_theme_mode.dart';
import '../../domain/repositories/theme_repository.dart';
import '../datasources/theme_local_data_source.dart';
import '../models/theme_mode_model.dart';

final class ThemeRepositoryImpl implements ThemeRepository {
  const ThemeRepositoryImpl(this._localDataSource);

  final ThemeLocalDataSource _localDataSource;

  @override
  Future<Result<AppThemeMode>> getThemeMode() async {
    try {
      final model = await _localDataSource.getThemeMode();
      return Success(model?.toEntity() ?? AppThemeMode.system);
    } on CacheException catch (e) {
      return Err(CacheFailure(e.message));
    }
  }

  @override
  Future<Result<void>> setThemeMode(AppThemeMode mode) async {
    try {
      await _localDataSource.cacheThemeMode(ThemeModeModel.fromEntity(mode));
      return const Success<void>(null);
    } on CacheException catch (e) {
      return Err(CacheFailure(e.message));
    }
  }
}
