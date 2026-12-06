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
import '../../../../core/widgets/image_source_sheet.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../vehicles/presentation/widgets/vehicle_picker_chip.dart';
import '../bloc/expense_form_bloc.dart';
import '../widgets/expense_form.dart';
import '../widgets/receipt_field.dart';

/// Add expense and Edit expense (with Delete). Pops with `true` after a save
/// or delete.
class ExpenseFormPage extends StatelessWidget {
  const ExpenseFormPage({super.key});

  Future<void> _confirmDelete(BuildContext context) async {
    final bloc = context.read<ExpenseFormBloc>();
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.expenseDeleteConfirmTitle,
      message: l10n.expenseDeleteConfirmMessage,
      confirmLabel: l10n.commonDelete,
    );
    if (confirmed) bloc.add(const ExpenseFormDeleted());
  }

  Future<void> _pickPhoto(BuildContext context) async {
    final bloc = context.read<ExpenseFormBloc>();
    final source = await showImageSourceSheet(context);
    if (source != null) bloc.add(ExpenseFormPhotoPicked(source));
  }

  /// A first vehicle added from here lets the form open.
  Future<void> _addVehicle(BuildContext context) async {
    final saved = await context.pushNamed<bool>(AppRouteNames.vehicleNew);
    if (saved == true && context.mounted) {
      context.read<ExpenseFormBloc>().add(const ExpenseFormStarted());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocListener<ExpenseFormBloc, ExpenseFormState>(
      listener: (context, state) {
        switch (state) {
          case ExpenseFormSubmitSuccess(:final data):
            context.showAppSnackBar(
              data.expense == null ? l10n.expenseAdded : l10n.expenseSaved,
            );
            context.pop(true);
          case ExpenseFormDeleteSuccess():
            context.showAppSnackBar(l10n.expenseDeleted);
            context.pop(true);
          case ExpenseFormActionFailure(:final failure):
            context.showAppSnackBar(failure.localizedMessage(l10n));
          default:
            break;
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: BlocSelector<ExpenseFormBloc, ExpenseFormState, bool>(
            selector: (state) =>
                state is ExpenseFormLoaded && state.data.expense != null,
            builder: (context, editing) => Text(
              editing ? l10n.expenseFormEditTitle : l10n.expenseFormAddTitle,
            ),
          ),
          actions: [
            BlocBuilder<ExpenseFormBloc, ExpenseFormState>(
              builder: (context, state) => switch (state) {
                ExpenseFormLoaded(:final data) when data.expense != null =>
                  IconButton(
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
        body: BlocBuilder<ExpenseFormBloc, ExpenseFormState>(
          builder: (context, state) => switch (state) {
            ExpenseFormInitial() ||
            ExpenseFormLoadInProgress() => const LoadingView(),
            ExpenseFormLoadFailure(:final failure, :final expenseId) =>
              ErrorView(
                failure: failure,
                onRetry: () => context.read<ExpenseFormBloc>().add(
                  ExpenseFormStarted(expenseId: expenseId),
                ),
              ),
            ExpenseFormNoVehicle() => EmptyView(
              message: l10n.expenseNoVehicle,
              icon: Icons.directions_car_outlined,
              actionLabel: l10n.vehicleAddAction,
              onAction: () => _addVehicle(context),
            ),
            // The same widget for every loaded state, so the fields keep
            // their values while saving and after a failure.
            ExpenseFormLoaded(:final data) => ExpenseForm(
              initial: data.expense,
              header: VehiclePickerChip(
                vehicle: data.vehicle,
                vehicles: data.vehicles,
                onSelected: state.acceptsActions
                    ? (vehicle) => context.read<ExpenseFormBloc>().add(
                        ExpenseFormVehicleSelected(vehicle),
                      )
                    : null,
              ),
              isBusy: state is ExpenseFormSubmitInProgress,
              receipt: ReceiptField(
                newReceipt: data.newReceipt,
                hasStoredReceipt: data.showsStoredReceipt,
                storedUrl: data.expense?.receiptUrl,
                onPick: state.acceptsActions ? () => _pickPhoto(context) : null,
                onRemove: state.acceptsActions
                    ? () => context.read<ExpenseFormBloc>().add(
                        const ExpenseFormPhotoRemoved(),
                      )
                    : null,
              ),
              onSubmit: (values) => context.read<ExpenseFormBloc>().add(
                ExpenseFormSubmitted(
                  category: values.category,
                  amount: values.amount,
                  date: values.date,
                  odometerKm: values.odometerKm,
                  note: values.note,
                ),
              ),
            ),
          },
        ),
      ),
    );
  }
}
