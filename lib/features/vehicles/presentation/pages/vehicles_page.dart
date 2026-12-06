import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../domain/entities/vehicle.dart';
import '../bloc/vehicles_bloc.dart';
import '../widgets/vehicle_card.dart';
import '../widgets/vehicle_labels.dart';

/// The Garage tab: the user's vehicles. Tapping a card makes it the default
/// vehicle. The list updates live (Realtime), so returning from the form
/// needs no manual refresh.
class VehiclesPage extends StatelessWidget {
  const VehiclesPage({super.key});

  void _openAdd(BuildContext context) =>
      context.pushNamed<bool>(AppRouteNames.vehicleNew);

  void _openEdit(BuildContext context, Vehicle vehicle) =>
      context.pushNamed<bool>(
        AppRouteNames.vehicleEdit,
        pathParameters: {AppRouteParams.id: vehicle.id},
      );

  Future<void> _confirmDelete(BuildContext context, Vehicle vehicle) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.vehicleDeleteConfirmTitle(vehicle.displayName(l10n)),
      message: l10n.vehicleDeleteConfirmMessage,
      confirmLabel: l10n.commonDelete,
    );
    if (confirmed && context.mounted) {
      context.read<VehiclesBloc>().add(VehicleDeleted(vehicle));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.vehicleGarageTitle)),
      floatingActionButton: BlocSelector<VehiclesBloc, VehiclesState, bool>(
        selector: (state) =>
            state is VehiclesLoaded && state.vehicles.isNotEmpty,
        builder: (context, hasVehicles) => hasVehicles
            ? FloatingActionButton.extended(
                onPressed: () => _openAdd(context),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.vehicleAddAction),
              )
            : const SizedBox.shrink(),
      ),
      body: BlocListener<VehiclesBloc, VehiclesState>(
        listener: (context, state) {
          switch (state) {
            case VehiclesActionFailure(:final failure):
              context.showAppSnackBar(failure.localizedMessage(l10n));
            case DefaultVehicleChangeSuccess(:final vehicle):
              context.showAppSnackBar(
                l10n.vehicleDefaultChanged(vehicle.displayName(l10n)),
              );
            case VehicleDeleteSuccess():
              context.showAppSnackBar(l10n.vehicleDeleted);
            default:
              break;
          }
        },
        child: BlocBuilder<VehiclesBloc, VehiclesState>(
          builder: (context, state) => switch (state) {
            VehiclesInitial() ||
            VehiclesLoadInProgress() => const LoadingView(),
            VehiclesLoadFailure(:final failure) => ErrorView(
              failure: failure,
              onRetry: () =>
                  context.read<VehiclesBloc>().add(const VehiclesRequested()),
            ),
            VehiclesLoaded(:final vehicles) when vehicles.isEmpty => EmptyView(
              message: l10n.vehicleGarageEmpty,
              icon: Icons.directions_car_outlined,
              actionLabel: l10n.vehicleAddAction,
              onAction: () => _openAdd(context),
            ),
            VehiclesLoaded(:final vehicles) => RefreshIndicator.adaptive(
              onRefresh: () async =>
                  context.read<VehiclesBloc>().add(const VehiclesRefreshed()),
              child: _VehicleList(
                vehicles: vehicles,
                onSelect: (vehicle) => context.read<VehiclesBloc>().add(
                  DefaultVehicleSelected(vehicle),
                ),
                onEdit: (vehicle) => _openEdit(context, vehicle),
                onDelete: (vehicle) => _confirmDelete(context, vehicle),
              ),
            ),
          },
        ),
      ),
    );
  }
}

class _VehicleList extends StatelessWidget {
  const _VehicleList({
    required this.vehicles,
    required this.onSelect,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Vehicle> vehicles;
  final ValueChanged<Vehicle> onSelect;
  final ValueChanged<Vehicle> onEdit;
  final ValueChanged<Vehicle> onDelete;

  /// Room at the end so the last card isn't hidden behind the button.
  static const double _fabClearance = 88;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final theme = Theme.of(context);

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        spacing.md,
        spacing.sm,
        spacing.md,
        _fabClearance,
      ),
      itemCount: vehicles.length + 1,
      separatorBuilder: (_, _) => SizedBox(height: spacing.sm),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Text(
            context.l10n.vehicleGarageHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          );
        }
        final vehicle = vehicles[index - 1];
        return VehicleCard(
          key: ValueKey(vehicle.id),
          vehicle: vehicle,
          onTap: () => onSelect(vehicle),
          onEdit: () => onEdit(vehicle),
          onDelete: () => onDelete(vehicle),
        );
      },
    );
  }
}
