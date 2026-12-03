import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../theme/domain/entities/app_theme_mode.dart';
import '../../../theme/presentation/bloc/theme_bloc.dart';

/// The label of [mode], e.g. "System".
String appThemeModeLabel(AppThemeMode mode, AppLocalizations l10n) =>
    switch (mode) {
      AppThemeMode.system => l10n.themeModeSystem,
      AppThemeMode.light => l10n.themeModeLight,
      AppThemeMode.dark => l10n.themeModeDark,
    };

/// Bottom sheet with System / Light / Dark. The choice goes to the app-wide
/// [ThemeBloc], which applies and saves it, and the sheet closes.
Future<void> showAppearanceSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (_) => const AppearanceSheet(),
  );
}

class AppearanceSheet extends StatelessWidget {
  const AppearanceSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selected = context.select((ThemeBloc bloc) => bloc.state.mode);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(
              l10n.profileAppearance,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final (mode, icon) in [
            (AppThemeMode.system, Icons.brightness_auto_outlined),
            (AppThemeMode.light, Icons.light_mode_outlined),
            (AppThemeMode.dark, Icons.dark_mode_outlined),
          ])
            ListTile(
              leading: Icon(icon),
              title: Text(appThemeModeLabel(mode, l10n)),
              trailing: mode == selected
                  ? const Icon(Icons.check_rounded)
                  : null,
              selected: mode == selected,
              onTap: () {
                context.read<ThemeBloc>().add(ThemeModeChanged(mode));
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
    );
  }
}
