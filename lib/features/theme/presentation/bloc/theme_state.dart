part of 'theme_bloc.dart';

/// Every state carries the [mode] to render, so the app always has a theme.
sealed class ThemeState extends Equatable {
  const ThemeState(this.mode);

  final AppThemeMode mode;

  @override
  List<Object?> get props => [mode];
}

/// Before the saved preference is loaded.
final class ThemeInitial extends ThemeState {
  const ThemeInitial() : super(AppThemeMode.system);
}

final class ThemeLoadSuccess extends ThemeState {
  const ThemeLoadSuccess(super.mode);
}

/// Loading the saved preference failed; [mode] keeps the current value.
final class ThemeLoadFailure extends ThemeState {
  const ThemeLoadFailure({required AppThemeMode mode, required this.failure})
    : super(mode);

  final Failure failure;

  @override
  List<Object?> get props => [mode, failure];
}

/// Saving a new preference failed; [mode] is the restored previous value.
final class ThemeUpdateFailure extends ThemeState {
  const ThemeUpdateFailure({required AppThemeMode mode, required this.failure})
    : super(mode);

  final Failure failure;

  @override
  List<Object?> get props => [mode, failure];
}
