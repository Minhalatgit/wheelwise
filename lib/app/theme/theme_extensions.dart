import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Status colors that Material's `ColorScheme` does not cover.
///
/// Read in widgets with `context.statusColors`.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
  });

  static const light = StatusColors(
    success: AppColors.successLight,
    onSuccess: AppColors.onSuccessLight,
    warning: AppColors.warningLight,
    onWarning: AppColors.onWarningLight,
  );

  static const dark = StatusColors(
    success: AppColors.successDark,
    onSuccess: AppColors.onSuccessDark,
    warning: AppColors.warningDark,
    onWarning: AppColors.onWarningDark,
  );

  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;

  @override
  StatusColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
  }) => StatusColors(
    success: success ?? this.success,
    onSuccess: onSuccess ?? this.onSuccess,
    warning: warning ?? this.warning,
    onWarning: onWarning ?? this.onWarning,
  );

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    return StatusColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
    );
  }
}

extension StatusColorsX on BuildContext {
  StatusColors get statusColors => Theme.of(this).extension<StatusColors>()!;
}
