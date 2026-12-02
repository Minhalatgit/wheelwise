import 'package:material_ui/material_ui.dart';

import '../utils/l10n_extension.dart';
import 'empty_view.dart';

/// Stand-in for a screen that a later branch builds. Feature branches replace
/// their placeholder routes with real pages.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyView(
        message: context.l10n.commonComingSoonScreen,
        icon: Icons.construction_outlined,
      ),
    );
  }
}
