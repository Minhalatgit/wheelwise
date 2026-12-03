import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../vehicles/presentation/widgets/vehicle_labels.dart';
import '../../domain/entities/location_access.dart';
import '../bloc/trip_settings_bloc.dart';

/// The default vehicle and the permissions trips need.
class TripSettingsPage extends StatefulWidget {
  const TripSettingsPage({super.key});

  @override
  State<TripSettingsPage> createState() => _TripSettingsPageState();
}

class _TripSettingsPageState extends State<TripSettingsPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<TripSettingsBloc>().add(
        const TripSettingsAccessRefreshed(),
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tripSettingsTitle)),
      body: SafeArea(
        child: BlocConsumer<TripSettingsBloc, TripSettingsState>(
          listener: (context, state) {
            if (state case TripSettingsActionFailure(:final failure)) {
              context.showAppSnackBar(failure.localizedMessage(l10n));
            }
          },
          builder: (context, state) => switch (state) {
            TripSettingsInitial() ||
            TripSettingsLoadInProgress() => const LoadingView(),
            TripSettingsLoadFailure(:final failure) => ErrorView(
              failure: failure,
              onRetry: () => context.read<TripSettingsBloc>().add(
                const TripSettingsRequested(),
              ),
            ),
            TripSettingsLoaded() => _settings(context, state),
          },
        ),
      ),
    );
  }

  Widget _settings(BuildContext context, TripSettingsLoaded state) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final spacing = context.spacing;
    final access = state.access;

    Widget heading(String text) => Padding(
      padding: EdgeInsets.symmetric(vertical: spacing.sm),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    return ListView(
      padding: EdgeInsets.all(spacing.md),
      children: [
        Text(l10n.tripSettingsHowItWorks),
        SizedBox(height: spacing.md),
        heading(l10n.tripSettingsDefaultVehicle),
        if (state.vehicles.isEmpty)
          EmptyView(
            message: l10n.tripNoVehicle,
            actionLabel: l10n.vehicleAddAction,
            onAction: () => context.pushNamed(AppRouteNames.vehicleNew),
          )
        else ...[
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final vehicle in state.vehicles)
                  ListTile(
                    key: ValueKey(vehicle.id),
                    selected: vehicle.isDefault,
                    title: Text(vehicle.displayName(l10n)),
                    subtitle: Text(vehicle.registrationNo),
                    trailing: Icon(
                      vehicle.isDefault
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                    ),
                    onTap: vehicle.isDefault
                        ? null
                        : () => context.read<TripSettingsBloc>().add(
                            TripSettingsDefaultVehicleSelected(vehicle.id),
                          ),
                  ),
              ],
            ),
          ),
          Text(
            l10n.tripSettingsDefaultVehicleHint,
            style: theme.textTheme.bodySmall,
          ),
        ],
        SizedBox(height: spacing.md),
        if (access != null) ...[
          heading(l10n.tripSettingsPermissions),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    access == LocationAccess.granted
                        ? Icons.check_circle_outline_rounded
                        : Icons.error_outline_rounded,
                  ),
                  title: Text(l10n.tripSettingsLocation),
                  subtitle: Text(switch (access) {
                    LocationAccess.granted => l10n.tripSettingsAllowed,
                    LocationAccess.denied ||
                    LocationAccess.deniedForever => l10n.tripSettingsNotAllowed,
                    LocationAccess.imprecise => l10n.tripSettingsImprecise,
                    LocationAccess.serviceOff => l10n.tripSettingsLocationOff,
                  }),
                ),
                if (access != LocationAccess.granted)
                  TextButton(
                    onPressed: () => context.read<TripSettingsBloc>().add(
                      const TripSettingsLocationActionRequested(),
                    ),
                    child: Text(
                      access == LocationAccess.denied
                          ? l10n.tripAllowLocation
                          : l10n.tripOpenSettings,
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (defaultTargetPlatform == TargetPlatform.android) ...[
          SizedBox(height: spacing.md),
          Card(
            child: ListTile(
              leading: const Icon(Icons.battery_saver_outlined),
              title: Text(l10n.tripSettingsBatteryTitle),
              subtitle: Text(l10n.tripSettingsBatteryTip),
            ),
          ),
        ],
      ],
    );
  }
}
