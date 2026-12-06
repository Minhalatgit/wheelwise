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
import '../../../../core/widgets/month_switcher.dart';
import '../../domain/entities/fuel_entry.dart';
import '../bloc/fuel_log_bloc.dart';
import '../widgets/fuel_entry_tile.dart';
import '../widgets/fuel_stats_card.dart';
import '../widgets/fuel_vehicle_chip.dart';

/// The default vehicle's fuel, one month at a time.
class FuelLogPage extends StatelessWidget {
  const FuelLogPage({super.key, this.currentMonth});

  /// The latest month the switcher allows; tests pass a fixed value.
  final DateTime? currentMonth;

  Future<void> _openForm(BuildContext context, {FuelEntry? entry}) async {
    final saved = entry == null
        ? await context.pushNamed<bool>(AppRouteNames.fuelNew)
        : await context.pushNamed<bool>(
            AppRouteNames.fuelEdit,
            pathParameters: {AppRouteParams.id: entry.id},
          );
    if (saved == true && context.mounted) {
      context.read<FuelLogBloc>().add(const FuelLogRefreshed());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.fuelLogTitle)),
      floatingActionButton: BlocSelector<FuelLogBloc, FuelLogState, bool>(
        selector: (state) =>
            state is FuelLogLoaded && state.summary.entries.isNotEmpty,
        builder: (context, hasEntries) => hasEntries
            ? FloatingActionButton.extended(
                onPressed: () => _openForm(context),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.fuelAddAction),
              )
            : const SizedBox.shrink(),
      ),
      body: BlocConsumer<FuelLogBloc, FuelLogState>(
        listener: (context, state) {
          if (state case FuelLogRefreshFailure(:final failure)) {
            context.showAppSnackBar(failure.localizedMessage(l10n));
          }
        },
        builder: (context, state) => SafeArea(
          child: Column(
            children: [
              if (state is! FuelLogNoVehicle)
                MonthSwitcher(
                  month: state.month,
                  currentMonth: currentMonth,
                  onChanged: (month) => context.read<FuelLogBloc>().add(
                    FuelLogMonthChanged(month),
                  ),
                ),
              Expanded(child: _body(context, state)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, FuelLogState state) {
    final l10n = context.l10n;
    return switch (state) {
      FuelLogInitial() || FuelLogLoadInProgress() => const LoadingView(),
      FuelLogLoadFailure(:final failure) => ErrorView(
        failure: failure,
        onRetry: () =>
            context.read<FuelLogBloc>().add(const FuelLogRequested()),
      ),
      // The default vehicle stream brings the new vehicle in by itself.
      FuelLogNoVehicle() => EmptyView(
        message: l10n.fuelNoVehicle,
        icon: Icons.directions_car_outlined,
        actionLabel: l10n.vehicleAddAction,
        onAction: () => context.pushNamed<bool>(AppRouteNames.vehicleNew),
      ),
      FuelLogLoaded(:final vehicle, :final summary) => _Content(
        header: FuelVehicleChip(vehicle: vehicle),
        children: summary.entries.isEmpty
            ? [
                EmptyView(
                  message: l10n.fuelLogEmpty,
                  icon: Icons.local_gas_station_outlined,
                  actionLabel: l10n.fuelAddAction,
                  onAction: () => _openForm(context),
                ),
              ]
            : [
                FuelStatsCard(summary: summary),
                for (final entry in summary.entries)
                  FuelEntryTile(
                    key: ValueKey(entry.id),
                    entry: entry,
                    onTap: () => _openForm(context, entry: entry),
                  ),
              ],
      ),
    };
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.header, required this.children});

  final Widget header;
  final List<Widget> children;

  /// Room at the end so the last entry isn't hidden behind the button.
  static const double _fabClearance = 88;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final items = [header, ...children];

    return RefreshIndicator.adaptive(
      onRefresh: () async =>
          context.read<FuelLogBloc>().add(const FuelLogRefreshed()),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          spacing.md,
          spacing.sm,
          spacing.md,
          _fabClearance,
        ),
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(height: spacing.sm),
        itemBuilder: (_, index) => items[index],
      ),
    );
  }
}
