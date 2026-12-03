import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../theme/presentation/bloc/theme_bloc.dart';
import '../../../theme/presentation/widgets/theme_mode_selector.dart';

/// Placeholder home screen until the first real feature is built.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return BlocListener<ThemeBloc, ThemeState>(
      listenWhen: (_, current) => current is ThemeUpdateFailure,
      listener: (context, state) {
        if (state case ThemeUpdateFailure(:final failure)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(failure.localizedMessage(l10n))),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.homeTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.homePlaceholder,
                  style: textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                Text(l10n.themeModeLabel, style: textTheme.titleMedium),
                const SizedBox(height: 12),
                const ThemeModeSelector(),
                const SizedBox(height: 32),
                // TODO(decision): temporary way into the Fuel log until the
                // dashboard (PLAN.md step 7) replaces this placeholder.
                OutlinedButton.icon(
                  onPressed: () => context.pushNamed(AppRouteNames.fuelLog),
                  icon: const Icon(Icons.local_gas_station_outlined),
                  label: Text(l10n.fuelLogTitle),
                ),
                const SizedBox(height: 12),
                // TODO(decision): temporary way into Oil change until the
                // dashboard (PLAN.md step 7) replaces this placeholder.
                OutlinedButton.icon(
                  onPressed: () => context.pushNamed(AppRouteNames.oilChange),
                  icon: const Icon(Icons.oil_barrel_outlined),
                  label: Text(l10n.oilChangeTitle),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
