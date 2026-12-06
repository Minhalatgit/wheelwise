import 'package:material_ui/material_ui.dart';

import '../utils/l10n_extension.dart';

/// The Wheelwise icon, in the light or dark artwork to match the theme.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 80});

  static const lightAsset = 'assets/images/logo_icon.png';
  static const darkAsset = 'assets/images/logo_icon_dark.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      isDark ? darkAsset : lightAsset,
      width: size,
      height: size,
      semanticLabel: context.l10n.appLogoSemanticLabel,
    );
  }
}
