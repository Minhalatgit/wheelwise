import 'package:material_ui/material_ui.dart';

/// Full-width primary button for forms. While [isLoading] it shows a spinner
/// and ignores taps.
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  static const double _spinnerSize = 20;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      child: isLoading
          ? SizedBox.square(
              dimension: _spinnerSize,
              child: CircularProgressIndicator.adaptive(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(
                  Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            )
          : Text(label),
    );
  }
}
