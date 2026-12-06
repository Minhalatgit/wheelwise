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
import '../bloc/fuel_form_bloc.dart';
import '../widgets/fuel_form.dart';

/// Add fuel and Edit fuel (with Delete). Pops with `true` after a save or
/// delete.
class FuelFormPage extends StatelessWidget {
  const FuelFormPage({super.key});

  Future<void> _confirmDelete(BuildContext context) async {
    final bloc = context.read<FuelFormBloc>();
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.fuelDeleteConfirmTitle,
      message: l10n.fuelDeleteConfirmMessage,
      confirmLabel: l10n.commonDelete,
    );
    if (confirmed) bloc.add(const FuelFormDeleted());
  }

  /// Adds a vehicle, then opens the form for it.
  Future<void> _addVehicle(BuildContext context) async {
    final bloc = context.read<FuelFormBloc>();
    final saved = await context.pushNamed<bool>(AppRouteNames.vehicleNew);
    if (saved == true && context.mounted) bloc.add(const FuelFormStarted());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocListener<FuelFormBloc, FuelFormState>(
      listener: (context, state) {
        switch (state) {
          case FuelFormSubmitSuccess(:final entry):
            context.showAppSnackBar(
              entry == null ? l10n.fuelAdded : l10n.fuelSaved,
            );
            context.pop(true);
          case FuelFormDeleteSuccess():
            context.showAppSnackBar(l10n.fuelDeleted);
            context.pop(true);
          case FuelFormSubmitFailure(:final failure):
            context.showAppSnackBar(failure.localizedMessage(l10n));
          default:
            break;
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: BlocSelector<FuelFormBloc, FuelFormState, bool>(
            selector: (state) => switch (state) {
              FuelFormLoaded(entry: _?) => true,
              FuelFormLoadFailure(entryId: _?) => true,
              _ => false,
            },
            builder: (context, editing) =>
                Text(editing ? l10n.fuelFormEditTitle : l10n.fuelFormAddTitle),
          ),
          actions: [
            BlocBuilder<FuelFormBloc, FuelFormState>(
              builder: (context, state) => switch (state) {
                FuelFormLoaded(entry: _?) => IconButton(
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
        body: BlocBuilder<FuelFormBloc, FuelFormState>(
          // Submit states don't rebuild the form, so it keeps its values.
          buildWhen: (_, state) =>
              state is! FuelFormSubmitInProgress &&
              state is! FuelFormSubmitSuccess &&
              state is! FuelFormDeleteSuccess &&
              state is! FuelFormSubmitFailure,
          builder: (context, state) => switch (state) {
            FuelFormInitial() ||
            FuelFormLoadInProgress() => const LoadingView(),
            FuelFormLoadFailure(:final entryId, :final failure) => ErrorView(
              failure: failure,
              onRetry: () => context.read<FuelFormBloc>().add(
                FuelFormStarted(entryId: entryId),
              ),
            ),
            FuelFormNoVehicle() => EmptyView(
              message: l10n.fuelNoVehicle,
              icon: Icons.directions_car_outlined,
              actionLabel: l10n.vehicleAddAction,
              onAction: () => _addVehicle(context),
            ),
            FuelFormLoaded(:final vehicle, :final vehicles, :final entry) =>
              FuelForm(
                vehicle: vehicle,
                vehicles: vehicles,
                initial: entry,
                onVehicleSelected: (vehicle) => context
                    .read<FuelFormBloc>()
                    .add(FuelFormVehicleSelected(vehicle)),
                onSubmit: (details) => context.read<FuelFormBloc>().add(
                  FuelFormSubmitted(details),
                ),
              ),
          },
        ),
      ),
    );
  }
}
