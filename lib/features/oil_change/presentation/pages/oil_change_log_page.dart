import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../bloc/oil_change_log_bloc.dart';
import '../widgets/oil_change_form.dart';

/// "Log an oil change".
class OilChangeLogPage extends StatelessWidget {
  const OilChangeLogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.oilChangeLogAction)),
      body: BlocConsumer<OilChangeLogBloc, OilChangeLogState>(
        listener: (context, state) {
          switch (state) {
            case OilChangeLogSubmitSuccess(:final permissionDenied):
              context.showAppSnackBar(
                permissionDenied
                    ? l10n.oilChangeLoggedNoPermission
                    : l10n.oilChangeLogged,
              );
              context.pop(true);
            case OilChangeLogSubmitFailure(:final failure):
              context.showAppSnackBar(failure.localizedMessage(l10n));
            default:
              break;
          }
        },
        // Submit states keep the form (and its values) in place.
        buildWhen: (previous, current) =>
            !(previous is OilChangeLogLoaded && current is OilChangeLogLoaded),
        builder: (context, state) => switch (state) {
          OilChangeLogInitial() ||
          OilChangeLogLoadInProgress() => const LoadingView(),
          OilChangeLogNoVehicle() => EmptyView(
            message: l10n.oilChangeNoVehicle,
            icon: Icons.directions_car_outlined,
            actionLabel: l10n.vehicleAddAction,
            onAction: () async {
              final saved = await context.pushNamed<bool>(
                AppRouteNames.vehicleNew,
              );
              if (saved == true && context.mounted) {
                context.read<OilChangeLogBloc>().add(
                  const OilChangeLogStarted(),
                );
              }
            },
          ),
          OilChangeLogLoadFailure(:final failure) => ErrorView(
            failure: failure,
            onRetry: () => context.read<OilChangeLogBloc>().add(
              const OilChangeLogStarted(),
            ),
          ),
          OilChangeLogLoaded(:final vehicle, :final vehicles) => OilChangeForm(
            vehicle: vehicle,
            vehicles: vehicles,
            onVehicleSelected: (vehicle) => context
                .read<OilChangeLogBloc>()
                .add(OilChangeLogVehicleSelected(vehicle)),
            onSubmit: (event) => context.read<OilChangeLogBloc>().add(event),
          ),
        },
      ),
    );
  }
}
