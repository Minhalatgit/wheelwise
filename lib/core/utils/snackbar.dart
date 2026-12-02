import 'package:material_ui/material_ui.dart';

/// The app's single way to show a snackbar. Appearance comes from
/// `SnackBarThemeData` in `AppTheme`.
extension SnackBarX on BuildContext {
  /// Shows [message], replacing any snackbar that is currently visible.
  ///
  /// Call it from a `BlocListener` or a widget callback, never from a Bloc.
  void showAppSnackBar(String message) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
