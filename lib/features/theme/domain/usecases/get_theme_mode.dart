import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/app_theme_mode.dart';
import '../repositories/theme_repository.dart';

class GetThemeMode implements UseCase<AppThemeMode, NoParams> {
  const GetThemeMode(this._repository);

  final ThemeRepository _repository;

  @override
  Future<Result<AppThemeMode>> call(NoParams params) =>
      _repository.getThemeMode();
}
