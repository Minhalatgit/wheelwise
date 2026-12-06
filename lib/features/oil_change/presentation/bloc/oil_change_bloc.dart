import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/entities/vehicle_selection.dart';
import '../../../vehicles/domain/usecases/watch_vehicle_selection.dart';
import '../../domain/entities/oil_change_overview.dart';
import '../../domain/entities/oil_reminder_settings.dart';
import '../../domain/usecases/delete_oil_change.dart';
import '../../domain/usecases/get_oil_change_overview.dart';
import '../../domain/usecases/sync_oil_reminders.dart';
import '../../domain/usecases/update_oil_reminder_settings.dart';

part 'oil_change_event.dart';
part 'oil_change_state.dart';

/// The Oil change screen of one vehicle: the default vehicle until the user
/// picks another, for as long as the screen is open.
class OilChangeBloc extends Bloc<OilChangeEvent, OilChangeState> {
  OilChangeBloc({
    required this._watchVehicleSelection,
    required this._getOverview,
    required this._deleteOilChange,
    required this._updateSettings,
    required this._syncReminders,
  }) : super(const OilChangeInitial()) {
    on<OilChangeSubscriptionEvent>(_onSubscription, transformer: restartable());
    on<OilChangeReloadEvent>(_onReload, transformer: restartable());
    on<OilChangeActionEvent>(_onAction, transformer: droppable());
  }

  final WatchVehicleSelection _watchVehicleSelection;
  final GetOilChangeOverview _getOverview;
  final DeleteOilChange _deleteOilChange;
  final UpdateOilReminderSettings _updateSettings;
  final SyncOilReminders _syncReminders;

  /// The vehicle picked by the user; `null` follows the default vehicle.
  String? _vehicleId;

  Vehicle? _vehicle;
  List<Vehicle> _vehicles = const [];
  bool _hasVehicleValue = false;

  Future<void> _onSubscription(
    OilChangeSubscriptionEvent event,
    Emitter<OilChangeState> emit,
  ) {
    if (event case OilChangeVehicleSelected(:final vehicleId)) {
      _vehicleId = vehicleId;
    }
    if (state is! OilChangeLoaded) emit(const OilChangeLoadInProgress());
    return emit.onEach(
      _watchVehicleSelection(
        WatchVehicleSelectionParams(vehicleId: _vehicleId),
      ),
      onData: (result) => add(_OilChangeVehicleReceived(result)),
    );
  }

  Future<void> _onReload(
    OilChangeReloadEvent event,
    Emitter<OilChangeState> emit,
  ) async {
    if (event case _OilChangeVehicleReceived(:final result)) {
      switch (result) {
        case Success(:final data):
          _vehicle = data.selected;
          _vehicles = data.vehicles;
          _hasVehicleValue = true;
        case Err(:final failure):
          emit(switch (state) {
            OilChangeLoaded(:final vehicle, :final vehicles, :final overview) =>
              OilChangeActionFailure(vehicle, vehicles, overview, failure),
            _ => OilChangeLoadFailure(failure),
          });
          return;
      }
    }

    final vehicle = _vehicle;
    if (vehicle == null) {
      emit(
        _hasVehicleValue
            ? const OilChangeNoVehicle()
            : const OilChangeLoadInProgress(),
      );
      return;
    }
    await _load(vehicle, _vehicles, emit);
  }

  /// Loads [vehicle]'s overview; data already shown for it stays meanwhile.
  Future<void> _load(
    Vehicle vehicle,
    List<Vehicle> vehicles,
    Emitter<OilChangeState> emit,
  ) async {
    OilChangeOverview? shownFor(OilChangeState state) => switch (state) {
      OilChangeLoaded(vehicle: final v, :final overview)
          when v.id == vehicle.id =>
        overview,
      _ => null,
    };
    if (shownFor(state) == null) emit(const OilChangeLoadInProgress());

    final result = await _getOverview(GetOilChangeOverviewParams(vehicle.id));
    if (emit.isDone) return;
    final shown = shownFor(state);
    emit(switch (result) {
      Success(:final data) => OilChangeLoadSuccess(vehicle, vehicles, data),
      Err(:final failure) =>
        shown == null
            ? OilChangeLoadFailure(failure)
            : OilChangeActionFailure(vehicle, vehicles, shown, failure),
    });
  }

  Future<void> _onAction(
    OilChangeActionEvent event,
    Emitter<OilChangeState> emit,
  ) async {
    final current = state;
    if (current is! OilChangeLoaded) return;
    final OilChangeLoaded(:vehicle, :vehicles, :overview) = current;

    final OilChangeState outcome;
    switch (event) {
      case OilChangeDeleted(:final id):
        switch (await _deleteOilChange(DeleteOilChangeParams(id))) {
          case Err(:final failure):
            emit(OilChangeActionFailure(vehicle, vehicles, overview, failure));
            return;
          case Success():
            outcome = OilChangeDeleteSuccess(vehicle, vehicles, overview);
        }
      case OilChangeKmReminderToggled(:final enabled):
        final settings = overview.settings.copyWith(kmReminder: enabled);
        final saved = await _saveSettings(current, settings, enabled, emit);
        if (saved == null) return;
        outcome = saved;
      case OilChangeTimeReminderToggled(:final enabled):
        final settings = overview.settings.copyWith(timeReminder: enabled);
        final saved = await _saveSettings(current, settings, enabled, emit);
        if (saved == null) return;
        outcome = saved;
    }
    emit(outcome);
    // A reminder problem doesn't undo the saved change.
    await _syncReminders(SyncOilRemindersParams([vehicle]));
    if (!emit.isDone && outcome is OilChangeDeleteSuccess) {
      await _load(vehicle, vehicles, emit);
    }
  }

  /// Saves [settings], showing them right away. `null` when it failed (the
  /// previous settings are shown again).
  Future<OilChangeLoaded?> _saveSettings(
    OilChangeLoaded current,
    OilReminderSettings settings,
    bool turnsOn,
    Emitter<OilChangeState> emit,
  ) async {
    final OilChangeLoaded(:vehicle, :vehicles, :overview) = current;
    final updated = OilChangeOverview(
      history: overview.history,
      settings: settings,
    );
    emit(OilChangeLoadSuccess(vehicle, vehicles, updated));
    final result = await _updateSettings(
      UpdateOilReminderSettingsParams(
        vehicleId: vehicle.id,
        settings: settings,
        turnsOn: turnsOn,
      ),
    );
    switch (result) {
      case Err(:final failure):
        emit(OilChangeActionFailure(vehicle, vehicles, overview, failure));
        return null;
      case Success(:final data):
        return data
            ? OilChangeLoadSuccess(vehicle, vehicles, updated)
            : OilChangePermissionDenied(vehicle, vehicles, updated);
    }
  }
}
