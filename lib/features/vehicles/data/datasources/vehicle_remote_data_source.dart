import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/supabase_guard.dart';
import '../models/vehicle_details_model.dart';
import '../models/vehicle_model.dart';

abstract interface class VehicleRemoteDataSource {
  /// The signed-in user's vehicles (RLS), oldest first, loaded again after
  /// every change Realtime reports. Errors are [AppException]s; the stream
  /// stays open after an error and recovers on the next successful load.
  Stream<List<VehicleModel>> watchVehicles();

  /// Throws [NotFoundException] if there is no such vehicle for this user.
  Future<VehicleModel> getVehicle(String id);

  /// Throws [DuplicateRegistrationException] if the user already has a
  /// vehicle with this registration number (case and punctuation ignored).
  Future<VehicleModel> addVehicle(VehicleDetailsModel details);

  /// Throws [DuplicateRegistrationException] if the user already has a
  /// vehicle with this registration number (case and punctuation ignored),
  /// and [NotFoundException] if there is no such vehicle for this user.
  Future<VehicleModel> updateVehicle(String id, VehicleDetailsModel details);

  /// Throws [NotFoundException] if nothing was deleted.
  Future<void> deleteVehicle(String id);

  /// Throws [NotFoundException] if there is no such vehicle for this user.
  Future<void> setDefaultVehicle(String id);
}

final class VehicleRemoteDataSourceImpl implements VehicleRemoteDataSource {
  const VehicleRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  static const _table = 'vehicles';

  /// Postgres unique violation (`vehicles_unique_registration_per_user`).
  static const _uniqueViolationCode = '23505';
  static const _columns =
      'id, type, make, model, year, registration_no, fuel_type, odometer_km, '
      'oil_interval_km, is_default, created_at';

  /// Wait after a Realtime change before reloading, so the several row
  /// changes of one write (the default-vehicle triggers) cause one reload.
  static const _reloadDelay = Duration(milliseconds: 200);

  /// Makes each subscription's channel topic unique.
  static int _channelCount = 0;

  /// Realtime is used only as a "something changed" signal: every change
  /// reloads the whole list with a normal query. Patching the list from the
  /// change payloads (what `.stream()` does) went wrong in the integration
  /// tests: an insert made just before subscribing arrives as a Realtime
  /// event too, so the row is held twice and a later update or delete fixes
  /// only one copy (e.g. two "default" vehicles). Reloading also picks up
  /// what the database triggers did to the other rows.
  @override
  Stream<List<VehicleModel>> watchVehicles() {
    late final StreamController<List<VehicleModel>> controller;
    RealtimeChannel? channel;
    Timer? pendingReload;
    // Loads run one after another, so results arrive in order.
    var loads = Future<void>.value();

    void reload() {
      loads = loads.then((_) async {
        if (controller.isClosed) return;
        try {
          final vehicles = await _getVehicles();
          if (!controller.isClosed) controller.add(vehicles);
        } catch (error, stackTrace) {
          if (!controller.isClosed) controller.addError(error, stackTrace);
        }
      });
    }

    controller = StreamController<List<VehicleModel>>(
      onListen: () {
        reload();
        channel = _client
            .channel('$_table-changes-${_channelCount++}')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: _table,
              callback: (_) {
                pendingReload?.cancel();
                pendingReload = Timer(_reloadDelay, reload);
              },
            )
            .subscribe((status, [error]) {
              switch (status) {
                // Joined, or joined again after a dropped connection:
                // reload to catch changes made in between.
                case RealtimeSubscribeStatus.subscribed:
                  reload();
                case RealtimeSubscribeStatus.channelError:
                case RealtimeSubscribeStatus.timedOut:
                  if (!controller.isClosed) {
                    controller.addError(
                      NetworkException('Realtime $status: $error'),
                    );
                  }
                case RealtimeSubscribeStatus.closed:
                  break;
              }
            });
      },
      onCancel: () async {
        pendingReload?.cancel();
        final joined = channel;
        if (joined != null) await _client.removeChannel(joined);
      },
    );
    return controller.stream;
  }

  Future<List<VehicleModel>> _getVehicles() => guardSupabase(() async {
    final rows = await _client
        .from(_table)
        .select(_columns)
        // postgrest-dart orders descending unless told otherwise.
        .order('created_at', ascending: true)
        .order('id', ascending: true);
    return rows.map(VehicleModel.fromJson).toList();
  });

  @override
  Future<VehicleModel> getVehicle(String id) => guardSupabase(() async {
    final row = await _client
        .from(_table)
        .select(_columns)
        .eq('id', id)
        .single();
    return VehicleModel.fromJson(row);
  });

  @override
  Future<VehicleModel> addVehicle(VehicleDetailsModel details) =>
      guardSupabase(() async {
        try {
          final row = await _client
              .from(_table)
              .insert(details.toJson())
              .select(_columns)
              .single();
          return VehicleModel.fromJson(row);
        } on PostgrestException catch (e) {
          throw _duplicateOrSame(e);
        }
      });

  @override
  Future<VehicleModel> updateVehicle(String id, VehicleDetailsModel details) =>
      guardSupabase(() async {
        try {
          final row = await _client
              .from(_table)
              .update(details.toJson())
              .eq('id', id)
              .select(_columns)
              .single();
          return VehicleModel.fromJson(row);
        } on PostgrestException catch (e) {
          throw _duplicateOrSame(e);
        }
      });

  /// A unique violation becomes [DuplicateRegistrationException]; any other
  /// error is returned for [guardSupabase] to map as usual.
  Object _duplicateOrSame(PostgrestException e) =>
      e.code == _uniqueViolationCode
      ? DuplicateRegistrationException(e.message)
      : e;

  @override
  Future<void> deleteVehicle(String id) => guardSupabase(() async {
    final rows = await _client.from(_table).delete().eq('id', id).select('id');
    if (rows.isEmpty) throw const NotFoundException('Vehicle not found');
  });

  @override
  Future<void> setDefaultVehicle(String id) => guardSupabase(() async {
    final rows = await _client
        .from(_table)
        .update({'is_default': true})
        .eq('id', id)
        .select('id');
    if (rows.isEmpty) throw const NotFoundException('Vehicle not found');
  });
}
