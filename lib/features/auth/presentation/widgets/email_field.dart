import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';

/// Email input with a required + format check.
class EmailField extends StatelessWidget {
  const EmailField({
    super.key,
    required this.controller,
    this.textInputAction = TextInputAction.next,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onFieldSubmitted;

  /// Loose on purpose: Supabase does the real check.
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      textInputAction: textInputAction,
      autocorrect: false,
      autofillHints: const [AutofillHints.email],
      inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
      decoration: InputDecoration(
        labelText: l10n.authEmailLabel,
        hintText: l10n.authEmailHint,
      ),
      onFieldSubmitted: onFieldSubmitted,
      validator: (value) {
        final email = value?.trim() ?? '';
        if (email.isEmpty) return l10n.authEmailRequired;
        if (!_emailPattern.hasMatch(email)) return l10n.authEmailInvalid;
        return null;
      },
    );
  }
}
