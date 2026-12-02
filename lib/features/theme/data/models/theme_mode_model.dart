import 'package:equatable/equatable.dart';

import '../../domain/entities/app_theme_mode.dart';

/// Storage representation of the theme preference.
final class ThemeModeModel extends Equatable {
  const ThemeModeModel(this.value);

  factory ThemeModeModel.fromEntity(AppThemeMode mode) =>
      ThemeModeModel(mode.name);

  /// The raw value as stored on the device.
  final String value;

  /// Unknown or corrupted values fall back to [AppThemeMode.system].
  AppThemeMode toEntity() =>
      AppThemeMode.values.asNameMap()[value] ?? AppThemeMode.system;

  @override
  List<Object?> get props => [value];
}
