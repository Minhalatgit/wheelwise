part of 'theme_bloc.dart';

sealed class ThemeEvent extends Equatable {
  const ThemeEvent();

  @override
  List<Object?> get props => [];
}

/// Load the saved theme mode. Dispatched once at app start.
final class ThemeStarted extends ThemeEvent {
  const ThemeStarted();
}

/// The user picked a theme mode.
final class ThemeModeChanged extends ThemeEvent {
  const ThemeModeChanged(this.mode);

  final AppThemeMode mode;

  @override
  List<Object?> get props => [mode];
}
