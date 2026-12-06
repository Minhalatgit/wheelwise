import 'package:material_ui/material_ui.dart';

/// Full-area progress indicator for a screen's first load.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator.adaptive());
  }
}
