import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/entities/vehicle_catalog.dart';
import '../bloc/vehicle_catalog_bloc.dart';
import '../bloc/vehicle_form_bloc.dart';
import '../widgets/vehicle_form.dart';
import '../widgets/vehicle_labels.dart';

/// Add vehicle and Edit vehicle (with Delete). Pops with `true` after a save
/// or delete.
class VehicleFormPage extends StatelessWidget {
  const VehicleFormPage({super.key});

  Future<void> _confirmDelete(BuildContext context) async {
    final bloc = context.read<VehicleFormBloc>();
    final vehicle = switch (bloc.state) {
      VehicleFormLoaded(:final vehicle?) => vehicle,
      _ => null,
    };
    if (vehicle == null) return;
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.vehicleDeleteConfirmTitle(vehicle.displayName(l10n)),
      message: l10n.vehicleDeleteConfirmMessage,
      confirmLabel: l10n.commonDelete,
    );
    if (confirmed) bloc.add(const VehicleFormDeleted());
  }

  Widget _form(
    BuildContext context,
    Vehicle? vehicle,
    VehicleCatalog catalog,
  ) => VehicleForm(
    initial: vehicle,
    catalog: catalog,
    onSubmit: (details) =>
        context.read<VehicleFormBloc>().add(VehicleFormSubmitted(details)),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocListener<VehicleFormBloc, VehicleFormState>(
      listener: (context, state) {
        switch (state) {
          case VehicleFormSubmitSuccess(:final vehicle):
            context.showAppSnackBar(
              vehicle == null ? l10n.vehicleAdded : l10n.vehicleSaved,
            );
            context.pop(true);
          case VehicleFormDeleteSuccess():
            context.showAppSnackBar(l10n.vehicleDeleted);
            context.pop(true);
          case VehicleFormSubmitFailure() when state.isDuplicateRegistration:
            // The form shows this under the registration field.
            break;
          case VehicleFormSubmitFailure(:final failure):
            context.showAppSnackBar(failure.localizedMessage(l10n));
          default:
            break;
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: BlocSelector<VehicleFormBloc, VehicleFormState, String>(
            selector: (state) => switch (state) {
              VehicleFormInitial() => '',
              VehicleFormLoaded(vehicle: null) => l10n.vehicleFormAddTitle,
              _ => l10n.vehicleFormEditTitle,
            },
            builder: (context, title) => Text(title),
          ),
          actions: [
            BlocBuilder<VehicleFormBloc, VehicleFormState>(
              builder: (context, state) => switch (state) {
                VehicleFormLoaded(vehicle: _?) => IconButton(
                  tooltip: l10n.commonDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: state.acceptsActions
                      ? () => _confirmDelete(context)
                      : null,
                ),
                _ => const SizedBox.shrink(),
              },
            ),
          ],
        ),
        body: BlocBuilder<VehicleFormBloc, VehicleFormState>(
          // Submit states don't rebuild the form, so it keeps its values.
          buildWhen: (_, state) =>
              state is VehicleFormInitial ||
              state is VehicleFormLoadInProgress ||
              state is VehicleFormLoadFailure ||
              state is VehicleFormReady,
          builder: (context, state) => switch (state) {
            VehicleFormLoadFailure(:final vehicleId, :final failure) =>
              ErrorView(
                failure: failure,
                onRetry: () => context.read<VehicleFormBloc>().add(
                  VehicleFormStarted(vehicleId: vehicleId),
                ),
              ),
            VehicleFormLoaded(:final vehicle) =>
              BlocBuilder<VehicleCatalogBloc, VehicleCatalogState>(
                // The form reads the catalog once, when it opens.
                buildWhen: (previous, _) => previous is VehicleCatalogInitial,
                builder: (context, catalogState) => switch (catalogState) {
                  VehicleCatalogInitial() => const LoadingView(),
                  VehicleCatalogLoadSuccess(:final catalog) => _form(
                    context,
                    vehicle,
                    catalog,
                  ),
                  VehicleCatalogLoadFailure() => _form(
                    context,
                    vehicle,
                    const VehicleCatalog.empty(),
                  ),
                },
              ),
            VehicleFormInitial() ||
            VehicleFormLoadInProgress() => const LoadingView(),
          },
        ),
      ),
    );
  }
}
