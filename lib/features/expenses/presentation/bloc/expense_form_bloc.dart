import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/media/domain/entities/image_source_type.dart';
import '../../../../core/media/domain/usecases/pick_image.dart';
import '../../../../core/result/result.dart';
import '../../../vehicles/domain/usecases/get_vehicle.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/entities/vehicle_selection.dart';
import '../../../vehicles/domain/usecases/watch_vehicle_selection.dart';
import '../../domain/entities/expense_category.dart';
import '../../domain/entities/expense_details.dart';
import '../../domain/usecases/add_expense.dart';
import '../../domain/usecases/delete_expense.dart';
import '../../domain/usecases/get_expense.dart';
import '../../domain/usecases/update_expense.dart';
import 'expense_form_data.dart';

part 'expense_form_event.dart';
part 'expense_form_state.dart';

/// The add / edit expense form. Field values live in the page; the Bloc
/// holds the receipt photo and loads, saves and deletes the expense.
class ExpenseFormBloc extends Bloc<ExpenseFormEvent, ExpenseFormState> {
  ExpenseFormBloc({
    required this._watchVehicleSelection,
    required this._getVehicle,
    required this._getExpense,
    required this._addExpense,
    required this._updateExpense,
    required this._deleteExpense,
    required this._pickImage,
  }) : super(const ExpenseFormInitial()) {
    on<ExpenseFormStarted>(_onStarted, transformer: restartable());
    on<ExpenseFormVehicleSelected>(_onVehicleSelected);
    on<ExpenseFormPhotoPicked>(_onPhotoPicked, transformer: droppable());
    on<ExpenseFormPhotoRemoved>(_onPhotoRemoved);
    on<ExpenseFormSubmitted>(_onSubmitted, transformer: droppable());
    on<ExpenseFormDeleted>(_onDeleted, transformer: droppable());
  }

  final WatchVehicleSelection _watchVehicleSelection;
  final GetVehicle _getVehicle;
  final GetExpense _getExpense;
  final AddExpense _addExpense;
  final UpdateExpense _updateExpense;
  final DeleteExpense _deleteExpense;
  final PickImage _pickImage;

  /// The vehicle id the new-expense form was opened for.
  String? _openedFor;

  Future<void> _onStarted(
    ExpenseFormStarted event,
    Emitter<ExpenseFormState> emit,
  ) async {
    emit(const ExpenseFormLoadInProgress());
    final id = event.expenseId;
    ExpenseFormState failed(Failure failure) =>
        ExpenseFormLoadFailure(failure: failure, expenseId: id);

    if (id == null) {
      // Retry keeps the vehicle the form was opened for.
      final vehicleId = _openedFor = event.vehicleId ?? _openedFor;
      final result = await _watchVehicleSelection(
        WatchVehicleSelectionParams(vehicleId: vehicleId),
      ).first;
      emit(switch (result) {
        Success(data: VehicleSelection(:final selected?, :final vehicles)) =>
          ExpenseFormReady(
            ExpenseFormData(vehicle: selected, vehicles: vehicles),
          ),
        Success() => const ExpenseFormNoVehicle(),
        Err(:final failure) => failed(failure),
      });
      return;
    }

    switch (await _getExpense(GetExpenseParams(id))) {
      case Err(:final failure):
        emit(failed(failure));
      case Success(data: final expense):
        final vehicle = await _getVehicle(GetVehicleParams(expense.vehicleId));
        emit(switch (vehicle) {
          Success(:final data) => ExpenseFormReady(
            ExpenseFormData(vehicle: data, expense: expense),
          ),
          Err(:final failure) => failed(failure),
        });
    }
  }

  /// Switches a new expense to another vehicle; the field values stay.
  void _onVehicleSelected(
    ExpenseFormVehicleSelected event,
    Emitter<ExpenseFormState> emit,
  ) {
    final current = state;
    if (current is! ExpenseFormLoaded || !current.acceptsActions) return;
    final data = current.data;
    if (data.expense != null || !data.vehicles.contains(event.vehicle)) return;
    emit(ExpenseFormReady(data.withVehicle(event.vehicle)));
  }

  Future<void> _onPhotoPicked(
    ExpenseFormPhotoPicked event,
    Emitter<ExpenseFormState> emit,
  ) async {
    // Clear an earlier failure, so the same one is reported again.
    if (state case ExpenseFormActionFailure(:final data)) {
      emit(ExpenseFormReady(data));
    }
    final result = await _pickImage(PickImageParams(event.source));
    // Read the state after picking, so nothing that happened meanwhile is
    // lost.
    final current = state;
    if (current is! ExpenseFormLoaded || !current.acceptsActions) return;
    switch (result) {
      case Success(:final data?):
        emit(ExpenseFormReady(current.data.withPhoto(data)));
      case Success():
        // Cancelled: keep the current photo.
        break;
      case Err(:final failure):
        emit(ExpenseFormActionFailure(current.data, failure));
    }
  }

  void _onPhotoRemoved(
    ExpenseFormPhotoRemoved event,
    Emitter<ExpenseFormState> emit,
  ) {
    final current = state;
    if (current is! ExpenseFormLoaded || !current.acceptsActions) return;
    emit(ExpenseFormReady(current.data.withoutPhoto()));
  }

  Future<void> _onSubmitted(
    ExpenseFormSubmitted event,
    Emitter<ExpenseFormState> emit,
  ) async {
    final current = state;
    if (current is! ExpenseFormLoaded || !current.acceptsActions) return;
    final data = current.data;
    emit(ExpenseFormSubmitInProgress(data));

    final details = ExpenseDetails(
      vehicleId: data.vehicle.id,
      category: event.category,
      amount: event.amount,
      date: event.date,
      odometerKm: event.odometerKm,
      note: event.note,
    );
    final expense = data.expense;
    final result = expense == null
        ? await _addExpense(
            AddExpenseParams(details: details, receipt: data.newReceipt),
          )
        : await _updateExpense(
            UpdateExpenseParams(
              original: expense,
              details: details,
              newReceipt: data.newReceipt,
              removeReceipt: data.receiptRemoved,
            ),
          );
    emit(switch (result) {
      Success() => ExpenseFormSubmitSuccess(data),
      Err(:final failure) => ExpenseFormActionFailure(data, failure),
    });
  }

  Future<void> _onDeleted(
    ExpenseFormDeleted event,
    Emitter<ExpenseFormState> emit,
  ) async {
    final current = state;
    if (current is! ExpenseFormLoaded || !current.acceptsActions) return;
    final data = current.data;
    final expense = data.expense;
    if (expense == null) return;
    emit(ExpenseFormSubmitInProgress(data));

    final result = await _deleteExpense(DeleteExpenseParams(expense));
    emit(switch (result) {
      Success() => ExpenseFormDeleteSuccess(data),
      Err(:final failure) => ExpenseFormActionFailure(data, failure),
    });
  }
}
