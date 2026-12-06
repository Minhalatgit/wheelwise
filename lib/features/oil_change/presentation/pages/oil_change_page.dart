import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../domain/entities/oil_change.dart';
import '../bloc/oil_change_bloc.dart';
import '../widgets/oil_change_view.dart';

/// A vehicle's oil change status, reminders and history (the default vehicle
/// at first).
class OilChangePage extends StatelessWidget {
  const OilChangePage({super.key});

  Future<void> _openLog(BuildContext context) async {
    // The form opens for the vehicle shown here.
    final state = context.read<OilChangeBloc>().state;
    final saved = await context.pushNamed<bool>(
      AppRouteNames.oilChangeLog,
      queryParameters: {
        if (state is OilChangeLoaded) AppRouteParams.vehicle: state.vehicle.id,
      },
    );
    if (saved == true && context.mounted) {
      context.read<OilChangeBloc>().add(const OilChangeRefreshed());
    }
  }

  Future<void> _delete(BuildContext context, OilChange change) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.oilChangeDeleteConfirmTitle,
      message: l10n.oilChangeDeleteConfirmMessage,
      confirmLabel: l10n.commonDelete,
    );
    if (confirmed && context.mounted) {
      context.read<OilChangeBloc>().add(OilChangeDeleted(change.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.oilChangeTitle)),
      body: SafeArea(
        child: BlocConsumer<OilChangeBloc, OilChangeState>(
          listener: (context, state) {
            switch (state) {
              case OilChangeActionFailure(:final failure):
                context.showAppSnackBar(failure.localizedMessage(l10n));
              case OilChangePermissionDenied():
                context.showAppSnackBar(l10n.oilChangePermissionDenied);
              case OilChangeDeleteSuccess():
                context.showAppSnackBar(l10n.oilChangeDeleted);
              default:
                break;
            }
          },
          builder: (context, state) => switch (state) {
            OilChangeInitial() ||
            OilChangeLoadInProgress() => const LoadingView(),
            OilChangeNoVehicle() => EmptyView(
              message: l10n.oilChangeNoVehicle,
              icon: Icons.directions_car_outlined,
              actionLabel: l10n.vehicleAddAction,
              // The vehicle stream picks the new vehicle up.
              onAction: () => context.pushNamed<bool>(AppRouteNames.vehicleNew),
            ),
            OilChangeLoadFailure(:final failure) => ErrorView(
              failure: failure,
              onRetry: () =>
                  context.read<OilChangeBloc>().add(const OilChangeRequested()),
            ),
            OilChangeLoaded(:final vehicle, :final vehicles, :final overview) =>
              RefreshIndicator.adaptive(
                onRefresh: () async => context.read<OilChangeBloc>().add(
                  const OilChangeRefreshed(),
                ),
                child: OilChangeView(
                  vehicle: vehicle,
                  vehicles: vehicles,
                  onVehicleSelected: (vehicle) => context
                      .read<OilChangeBloc>()
                      .add(OilChangeVehicleSelected(vehicle.id)),
                  overview: overview,
                  onKmReminderChanged: (value) => context
                      .read<OilChangeBloc>()
                      .add(OilChangeKmReminderToggled(value)),
                  onTimeReminderChanged: (value) => context
                      .read<OilChangeBloc>()
                      .add(OilChangeTimeReminderToggled(value)),
                  onLog: () => _openLog(context),
                  onDelete: (change) => _delete(context, change),
                ),
              ),
          },
        ),
      ),
    );
  }
}
