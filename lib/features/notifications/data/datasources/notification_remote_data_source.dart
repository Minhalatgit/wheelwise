import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/supabase_guard.dart';
import '../models/notification_model.dart';

abstract interface class NotificationRemoteDataSource {
  /// The user's newest notifications, newest first (RLS).
  Future<List<NotificationModel>> getNotifications();

  Future<int> getUnreadCount();

  /// Does nothing if it is already read or isn't this user's.
  Future<void> markRead(String id);

  Future<void> markAllRead();
}

final class NotificationRemoteDataSourceImpl
    implements NotificationRemoteDataSource {
  const NotificationRemoteDataSourceImpl(this._client);

  final SupabaseClient _client;

  static const _table = 'notifications';
  static const _readAt = 'read_at';

  /// How far back the inbox goes.
  static const _limit = 100;

  @override
  Future<List<NotificationModel>> getNotifications() => guardSupabase(() async {
    final rows = await _client
        .from(_table)
        .select('id, type, payload, created_at, read_at')
        .order('created_at', ascending: false)
        .limit(_limit);
    return rows.map(NotificationModel.fromJson).toList();
  });

  @override
  Future<int> getUnreadCount() => guardSupabase(
    () async => await _client.from(_table).count().isFilter(_readAt, null),
  );

  @override
  Future<void> markRead(String id) => guardSupabase(() async {
    await _client
        .from(_table)
        .update(_now())
        .eq('id', id)
        .isFilter(_readAt, null);
  });

  @override
  Future<void> markAllRead() => guardSupabase(() async {
    await _client.from(_table).update(_now()).isFilter(_readAt, null);
  });

  Map<String, String> _now() => {
    _readAt: DateTime.now().toUtc().toIso8601String(),
  };
}
