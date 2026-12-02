import 'package:equatable/equatable.dart';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/app_theme_mode.dart';
import '../repositories/theme_repository.dart';

class SetThemeMode implements UseCase<void, SetThemeModeParams> {
  const SetThemeMode(this._repository);

  final ThemeRepository _repository;

  @override
  Future<Result<void>> call(SetThemeModeParams params) =>
      _repository.setThemeMode(params.mode);
}

final class SetThemeModeParams extends Equatable {
  const SetThemeModeParams(this.mode);

  final AppThemeMode mode;

  @override
  List<Object?> get props => [mode];
}
