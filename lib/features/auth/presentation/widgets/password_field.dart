import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';

/// Password input with a show / hide toggle.
///
/// For a new password ([isNew]) it checks the minimum length and offers to
/// save the password; for sign in it only checks that something was typed.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label,
    this.isNew = false,
    this.validator,
    this.textInputAction = TextInputAction.done,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;

  /// Defaults to "Password".
  final String? label;
  final bool isNew;

  /// An extra check that runs after the built-in ones (e.g. "passwords
  /// match").
  final FormFieldValidator<String>? validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onFieldSubmitted;

  /// Same as `minimum_password_length` in `supabase/config.toml`.
  static const int minLength = 8;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscured,
      enableSuggestions: false,
      autocorrect: false,
      textInputAction: widget.textInputAction,
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      decoration: InputDecoration(
        labelText: widget.label ?? l10n.authPasswordLabel,
        // Skipped by "Next", which must land on the next field.
        suffixIcon: ExcludeFocusTraversal(
          child: IconButton(
            tooltip: _obscured ? l10n.authPasswordShow : l10n.authPasswordHide,
            icon: Icon(
              _obscured
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
            onPressed: () => setState(() => _obscured = !_obscured),
          ),
        ),
      ),
      onFieldSubmitted: widget.onFieldSubmitted,
      validator: (value) {
        final password = value ?? '';
        if (password.isEmpty) return l10n.authPasswordRequired;
        if (widget.isNew && password.length < PasswordField.minLength) {
          return l10n.authPasswordTooShort(PasswordField.minLength);
        }
        return widget.validator?.call(password);
      },
    );
  }
}
