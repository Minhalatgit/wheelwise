import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/month_switcher.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/presentation/widgets/vehicle_picker_chip.dart';
import '../../domain/entities/expense.dart';
import '../bloc/expenses_bloc.dart';
import '../widgets/expense_month_view.dart';

/// A vehicle's expenses (the default vehicle at first), one month at a time.
class ExpensesPage extends StatelessWidget {
  const ExpensesPage({super.key});

  Future<void> _openForm(BuildContext context, [Expense? expense]) async {
    // A new expense opens for the vehicle shown here.
    final state = context.read<ExpensesBloc>().state;
    final saved = expense == null
        ? await context.pushNamed<bool>(
            AppRouteNames.expenseNew,
            queryParameters: {
              if (state is ExpensesLoaded)
                AppRouteParams.vehicle: state.vehicle.id,
            },
          )
        : await context.pushNamed<bool>(
            AppRouteNames.expenseEdit,
            pathParameters: {AppRouteParams.id: expense.id},
          );
    if (saved == true && context.mounted) {
      context.read<ExpensesBloc>().add(const ExpensesRefreshed());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;

    return BlocConsumer<ExpensesBloc, ExpensesState>(
      listener: (context, state) {
        if (state case ExpensesRefreshFailure(:final failure)) {
          context.showAppSnackBar(failure.localizedMessage(l10n));
        }
      },
      builder: (context, state) {
        final (vehicle, vehicles) = switch (state) {
          ExpensesLoaded(:final vehicle, :final vehicles) => (
            vehicle,
            vehicles,
          ),
          ExpensesLoadInProgress(:final vehicle, :final vehicles) ||
          ExpensesLoadFailure(
            :final vehicle,
            :final vehicles,
          ) => (vehicle, vehicles),
          ExpensesInitial() || ExpensesNoVehicle() => (null, const <Vehicle>[]),
        };

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.expenseListTitle),
            actions: [
              if (vehicle != null)
                IconButton(
                  tooltip: l10n.expenseAddAction,
                  icon: const Icon(Icons.add_rounded),
                  onPressed: () => _openForm(context),
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (state is! ExpensesNoVehicle)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: spacing.md),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (vehicle != null)
                          VehiclePickerChip(
                            vehicle: vehicle,
                            vehicles: vehicles,
                            onSelected: (vehicle) => context
                                .read<ExpensesBloc>()
                                .add(ExpensesVehicleSelected(vehicle.id)),
                          ),
                        IntrinsicWidth(
                          child: MonthSwitcher(
                            month: state.month,
                            onChanged: (month) => context
                                .read<ExpensesBloc>()
                                .add(ExpensesMonthChanged(month)),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: switch (state) {
                    ExpensesInitial() ||
                    ExpensesLoadInProgress() => const LoadingView(),
                    ExpensesNoVehicle() => EmptyView(
                      message: l10n.expenseNoVehicle,
                      icon: Icons.directions_car_outlined,
                      actionLabel: l10n.vehicleAddAction,
                      // The vehicle stream picks the new vehicle up.
                      onAction: () =>
                          context.pushNamed<bool>(AppRouteNames.vehicleNew),
                    ),
                    ExpensesLoadFailure(:final failure) => ErrorView(
                      failure: failure,
                      onRetry: () => context.read<ExpensesBloc>().add(
                        const ExpensesRequested(),
                      ),
                    ),
                    ExpensesLoaded(:final summary)
                        when summary.entries.isEmpty =>
                      EmptyView(
                        message: l10n.expenseEmpty(
                          AppDateFormat.month(summary.month, l10n.localeName),
                        ),
                        icon: Icons.receipt_long_outlined,
                        actionLabel: l10n.expenseAddAction,
                        onAction: () => _openForm(context),
                      ),
                    ExpensesLoaded(:final summary) => RefreshIndicator.adaptive(
                      onRefresh: () async => context.read<ExpensesBloc>().add(
                        const ExpensesRefreshed(),
                      ),
                      child: ExpenseMonthView(
                        summary: summary,
                        onTapExpense: (expense) => _openForm(context, expense),
                      ),
                    ),
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
