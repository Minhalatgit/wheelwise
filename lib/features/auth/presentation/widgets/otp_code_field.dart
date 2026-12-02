import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';

/// Input for the 6-digit codes Supabase emails (verify email, reset
/// password). Calls [onCompleted] as soon as the sixth digit is entered.
class OtpCodeField extends StatelessWidget {
  const OtpCodeField({
    super.key,
    required this.controller,
    required this.onCompleted,
  });

  final TextEditingController controller;
  final VoidCallback onCompleted;

  static const int length = 6;
  static const double _letterSpacing = 8;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextFormField(
      controller: controller,
      autofocus: true,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      textAlign: TextAlign.center,
      autofillHints: const [AutofillHints.oneTimeCode],
      style: Theme.of(context).textTheme.headlineSmall
          ?.copyWith(letterSpacing: _letterSpacing),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(length),
      ],
      decoration: InputDecoration(labelText: l10n.authCodeLabel),
      onChanged: (value) {
        if (value.length == length) onCompleted();
      },
      onFieldSubmitted: (_) => onCompleted(),
      validator: (value) =>
          (value ?? '').length == length ? null : l10n.authCodeInvalidFormat,
    );
  }
}
