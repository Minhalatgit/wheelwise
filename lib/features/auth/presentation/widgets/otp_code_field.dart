import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';

/// PIN-style input for the 6-digit codes Supabase emails (verify email, reset
/// password): one box per digit. Calls [onCompleted] as soon as the sixth digit
/// is entered.
///
/// It takes part in the surrounding [Form]: `validate()` rejects an incomplete
/// code and shows the error under the boxes.
class OtpCodeField extends StatelessWidget {
  const OtpCodeField({
    super.key,
    required this.controller,
    required this.onCompleted,
  });

  final TextEditingController controller;
  final VoidCallback onCompleted;

  static const int length = 6;

  /// Boxes shrink below this width on narrow screens.
  static const double _boxWidth = 48;
  static const double _boxMinHeight = 56;
  static const double _radius = 12;
  static const double _focusedBorderWidth = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    PinTheme box(Color border, {double borderWidth = 1}) => PinTheme(
      width: _boxWidth,
      constraints: const BoxConstraints(minHeight: _boxMinHeight),
      textStyle: theme.textTheme.headlineSmall,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: border, width: borderWidth),
      ),
    );

    return Semantics(
      label: l10n.authCodeLabel,
      child: Pinput(
        length: length,
        controller: controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        // One-time-code autofill is Pinput's default.
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        // The focused box shows where the next digit goes.
        showCursor: false,
        // The keyboard stays up, so a rejected code can be corrected.
        closeKeyboardWhenCompleted: false,
        defaultPinTheme: box(scheme.outline),
        focusedPinTheme: box(scheme.primary, borderWidth: _focusedBorderWidth),
        errorPinTheme: box(scheme.error),
        separatorBuilder: (_) => SizedBox(width: spacing.sm),
        crossAxisAlignment: CrossAxisAlignment.center,
        // The code field has the focus when Verify is pressed.
        showErrorWhenFocused: true,
        errorTextStyle: theme.textTheme.bodySmall?.copyWith(
          color: scheme.error,
        ),
        validator: (value) =>
            (value ?? '').length == length ? null : l10n.authCodeInvalidFormat,
        onCompleted: (_) => onCompleted(),
        onSubmitted: (_) => onCompleted(),
      ),
    );
  }
}
