import 'dart:developer';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/supabase_guard.dart';
import '../models/oil_change_details_model.dart';
import '../models/oil_change_model.dart';
import '../models/oil_reminder_settings_model.dart';

abstract interface class OilChangeRemoteDataSource {
  /// The vehicle's oil changes, newest first.
  Future<List<OilChangeModel>> getOilChanges(String vehicleId);

  Future<void> logOilChange(OilChangeDetailsModel details);

  /// Deletes the change and its expense. Throws [NotFoundException] if there
  /// is no such change for this user.
  Future<void> deleteOilChange(String id);

  /// Throws [NotFoundException] if there is no such vehicle for this user.
  Future<OilReminderSettingsModel> getReminderSettings(String vehicleId);

  /// Throws [NotFoundException] if there is no such vehicle for this user.
  Future<void> updateReminderSettings(
    String vehicleId,
    OilReminderSettingsModel settings,
  );
}

final class OilChangeRemoteDataSourceImpl implements OilChangeRemoteDataSource {
  const OilChangeRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  static const _table = 'oil_changes';
  static const _vehicles = 'vehicles';
  static const _receipts = 'receipts';
  static const _settingsColumns =
      'oil_km_reminder, oil_notify_before_km, oil_time_reminder, '
      'oil_time_interval_months';

  /// The SQLSTATE `delete_oil_change` raises when nothing matched.
  static const _noDataFound = 'P0002';

  @override
  Future<List<OilChangeModel>> getOilChanges(String vehicleId) =>
      guardSupabase(() async {
        final rows = await _client
            .from(_table)
            .select()
            .eq('vehicle_id', vehicleId)
            // Same order as the database's due-notification trigger.
            .order('date', ascending: false)
            .order('created_at', ascending: false)
            .order('id', ascending: false);
        return rows.map(OilChangeModel.fromJson).toList();
      });

  @override
  Future<void> logOilChange(OilChangeDetailsModel details) =>
      guardSupabase(() async {
        await _client.rpc('log_oil_change', params: details.toJson());
      });

  @override
  Future<void> deleteOilChange(String id) => guardSupabase(() async {
    final String? receiptPath;
    try {
      receiptPath = await _client.rpc<String?>(
        'delete_oil_change',
        params: {'p_id': id},
      );
    } on PostgrestException catch (e) {
      if (e.code == _noDataFound) throw NotFoundException(e.message);
      rethrow;
    }
    if (receiptPath == null) return;
    // The rows are gone; a leftover file is only logged.
    try {
      await _client.storage.from(_receipts).remove([receiptPath]);
    } on Exception catch (e, s) {
      log('Could not delete a receipt', error: e, stackTrace: s);
    }
  });

  @override
  Future<OilReminderSettingsModel> getReminderSettings(String vehicleId) =>
      guardSupabase(() async {
        final row = await _client
            .from(_vehicles)
            .select(_settingsColumns)
            .eq('id', vehicleId)
            .single();
        return OilReminderSettingsModel.fromJson(row);
      });

  @override
  Future<void> updateReminderSettings(
    String vehicleId,
    OilReminderSettingsModel settings,
  ) => guardSupabase(() async {
    final rows = await _client
        .from(_vehicles)
        .update(settings.toJson())
        .eq('id', vehicleId)
        .select('id');
    if (rows.isEmpty) throw const NotFoundException('Vehicle not found');
  });
}
