import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/supabase_guard.dart';
import '../models/trip_model.dart';

abstract interface class TripRemoteDataSource {
  /// The vehicle's trips started at or after [since], newest first, without
  /// routes (RLS).
  Future<List<TripModel>> getTrips(String vehicleId, {DateTime? since});

  /// Throws [NotFoundException] if there is no such trip for this user.
  Future<TripModel> getTrip(String id);

  /// Inserts the trip; one whose id is already stored is left unchanged.
  Future<void> saveTrip(TripModel trip);

  /// Throws [NotFoundException] if nothing was deleted.
  Future<void> deleteTrip(String id);
}

final class TripRemoteDataSourceImpl implements TripRemoteDataSource {
  const TripRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  static const _table = 'trips';
  static const _listColumns =
      'id, vehicle_id, started_at, ended_at, distance_m, duration_s, '
      'start_label, end_label';

  /// The API returns at most its row limit (1000), so with newest first only
  /// old history could be cut off.
  @override
  Future<List<TripModel>> getTrips(String vehicleId, {DateTime? since}) =>
      guardSupabase(() async {
        var query = _client
            .from(_table)
            .select(_listColumns)
            .eq('vehicle_id', vehicleId);
        if (since != null) {
          query = query.gte('started_at', since.toUtc().toIso8601String());
        }
        final rows = await query.order('started_at', ascending: false);
        return rows.map(TripModel.fromJson).toList();
      });

  @override
  Future<TripModel> getTrip(String id) => guardSupabase(() async {
    final row = await _client
        .from(_table)
        .select('$_listColumns, polyline')
        .eq('id', id)
        .single();
    return TripModel.fromJson(row);
  });

  @override
  Future<void> saveTrip(TripModel trip) => guardSupabase(() async {
    await _client
        .from(_table)
        .upsert(trip.toJson(), onConflict: 'id', ignoreDuplicates: true);
  });

  @override
  Future<void> deleteTrip(String id) => guardSupabase(() async {
    final rows = await _client.from(_table).delete().eq('id', id).select('id');
    if (rows.isEmpty) throw const NotFoundException('Trip not found');
  });
}
