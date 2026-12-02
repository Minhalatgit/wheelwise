import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/app_theme_mode.dart';
import '../../domain/usecases/get_theme_mode.dart';
import '../../domain/usecases/set_theme_mode.dart';

part 'theme_event.dart';
part 'theme_state.dart';

/// App-wide theme preference. Provided at the app root.
class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  ThemeBloc({required this._getThemeMode, required this._setThemeMode})
    : super(const ThemeInitial()) {
    on<ThemeStarted>(_onStarted, transformer: droppable());
    on<ThemeModeChanged>(_onModeChanged, transformer: sequential());
  }

  final GetThemeMode _getThemeMode;
  final SetThemeMode _setThemeMode;

  Future<void> _onStarted(ThemeStarted event, Emitter<ThemeState> emit) async {
    final result = await _getThemeMode(const NoParams());
    switch (result) {
      case Success(:final data):
        emit(ThemeLoadSuccess(data));
      case Err(:final failure):
        emit(ThemeLoadFailure(mode: state.mode, failure: failure));
    }
  }

  /// Applies the new mode immediately, then persists it. If saving fails,
  /// the previous mode is restored.
  Future<void> _onModeChanged(
    ThemeModeChanged event,
    Emitter<ThemeState> emit,
  ) async {
    if (event.mode == state.mode) return;
    final previous = state.mode;
    emit(ThemeLoadSuccess(event.mode));

    final result = await _setThemeMode(SetThemeModeParams(event.mode));
    if (result case Err(:final failure)) {
      emit(ThemeUpdateFailure(mode: previous, failure: failure));
    }
  }
}
