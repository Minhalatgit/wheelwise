import 'package:material_ui/material_ui.dart';

/// Closes the keyboard when the user taps something that doesn't handle taps
/// itself (background, plain text, padding). Wraps the whole app once.
///
/// Buttons, fields and other tappable widgets win the gesture, so tapping them
/// behaves as usual, and dragging to scroll isn't a tap.
class DismissKeyboard extends StatelessWidget {
  const DismissKeyboard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      // Screen readers must not see the whole app as one tappable node.
      excludeFromSemantics: true,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: child,
    );
  }
}
