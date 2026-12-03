import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/supabase_guard.dart';
import '../../../../core/utils/date_format.dart';
import '../models/fuel_entry_details_model.dart';
import '../models/fuel_entry_model.dart';

abstract interface class FuelRemoteDataSource {
  /// The vehicle's entries dated before [before], newest first (RLS).
  Future<List<FuelEntryModel>> getEntries(
    String vehicleId, {
    required DateTime before,
  });

  /// Throws [NotFoundException] if there is no such entry for this user.
  Future<FuelEntryModel> getEntry(String id);

  Future<FuelEntryModel> addEntry(FuelEntryDetailsModel details);

  /// Throws [NotFoundException] if there is no such entry for this user.
  Future<FuelEntryModel> updateEntry(String id, FuelEntryDetailsModel details);

  /// Throws [NotFoundException] if nothing was deleted.
  Future<void> deleteEntry(String id);
}

final class FuelRemoteDataSourceImpl implements FuelRemoteDataSource {
  const FuelRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  static const _table = 'fuel_entries';
  static const _columns =
      'id, vehicle_id, date, odometer_km, litres, price_per_litre, '
      'total_amount, is_full_tank, station';

  /// The API returns at most its row limit (1000), so with newest first only
  /// very old history could be cut off.
  @override
  Future<List<FuelEntryModel>> getEntries(
    String vehicleId, {
    required DateTime before,
  }) => guardSupabase(() async {
    final rows = await _client
        .from(_table)
        .select(_columns)
        .eq('vehicle_id', vehicleId)
        .lt('date', DateOnly.toIso(before))
        .order('date', ascending: false)
        .order('odometer_km', ascending: false);
    return rows.map(FuelEntryModel.fromJson).toList();
  });

  @override
  Future<FuelEntryModel> getEntry(String id) => guardSupabase(() async {
    final row = await _client
        .from(_table)
        .select(_columns)
        .eq('id', id)
        .single();
    return FuelEntryModel.fromJson(row);
  });

  @override
  Future<FuelEntryModel> addEntry(FuelEntryDetailsModel details) =>
      guardSupabase(() async {
        final row = await _client
            .from(_table)
            .insert(details.toJson())
            .select(_columns)
            .single();
        return FuelEntryModel.fromJson(row);
      });

  @override
  Future<FuelEntryModel> updateEntry(
    String id,
    FuelEntryDetailsModel details,
  ) => guardSupabase(() async {
    final row = await _client
        .from(_table)
        .update(details.toJson())
        .eq('id', id)
        .select(_columns)
        .single();
    return FuelEntryModel.fromJson(row);
  });

  @override
  Future<void> deleteEntry(String id) => guardSupabase(() async {
    final rows = await _client.from(_table).delete().eq('id', id).select('id');
    if (rows.isEmpty) throw const NotFoundException('Fuel entry not found');
  });
}
