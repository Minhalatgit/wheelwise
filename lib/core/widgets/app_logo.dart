import 'package:material_ui/material_ui.dart';

import '../utils/l10n_extension.dart';

/// The Wheelwise icon. One artwork for both themes, identical to the app
/// icon: its near-black tile reads on light and dark backgrounds alike.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 80});

  static const asset = 'assets/images/logo_icon.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      semanticLabel: context.l10n.appLogoSemanticLabel,
    );
  }
}
