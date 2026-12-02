import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/app_theme_mode.dart';
import '../bloc/theme_bloc.dart';

/// Lets the user pick system, light or dark theme.
class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mode = context.select((ThemeBloc bloc) => bloc.state.mode);

    return SegmentedButton<AppThemeMode>(
      segments: [
        ButtonSegment(
          value: AppThemeMode.system,
          icon: const Icon(Icons.brightness_auto),
          label: Text(l10n.themeModeSystem),
        ),
        ButtonSegment(
          value: AppThemeMode.light,
          icon: const Icon(Icons.light_mode),
          label: Text(l10n.themeModeLight),
        ),
        ButtonSegment(
          value: AppThemeMode.dark,
          icon: const Icon(Icons.dark_mode),
          label: Text(l10n.themeModeDark),
        ),
      ],
      selected: {mode},
      onSelectionChanged: (selection) =>
          context.read<ThemeBloc>().add(ThemeModeChanged(selection.first)),
    );
  }
}
