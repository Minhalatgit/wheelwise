import 'package:equatable/equatable.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_details.dart';
import '../../domain/entities/notification_type.dart';

/// A `notifications` row. Rows are only created by the database.
final class NotificationModel extends Equatable {
  const NotificationModel({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
    this.readAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final payload = json['payload'];
    final readAt = json['read_at'] as String?;
    return NotificationModel(
      id: json['id'] as String,
      type: json['type'] as String,
      payload: payload is Map<String, dynamic> ? payload : const {},
      createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
      readAt: readAt == null ? null : DateTime.parse(readAt).toUtc(),
    );
  }

  final String id;
  final String type;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final DateTime? readAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'payload': payload,
    'created_at': createdAt.toIso8601String(),
    'read_at': readAt?.toIso8601String(),
  };

  AppNotification toEntity() {
    final type = _type;
    return AppNotification(
      id: id,
      type: type,
      details: _details(type),
      createdAt: createdAt,
      readAt: readAt,
    );
  }

  NotificationType get _type => switch (type) {
    'welcome' => NotificationType.welcome,
    'oil_change_due' => NotificationType.oilChangeDue,
    'trip_saved' => NotificationType.tripSaved,
    'monthly_summary' => NotificationType.monthlySummary,
    'fuel_average_improved' => NotificationType.fuelAverageImproved,
    _ => NotificationType.unknown,
  };

  /// `null` when a value is missing or has the wrong type, so a bad payload
  /// shows a general text instead of failing the whole list.
  NotificationDetails? _details(NotificationType type) => switch (type) {
    NotificationType.oilChangeDue => switch (payload) {
      {'vehicle_name': final String name, 'km_left': final num kmLeft} =>
        OilChangeDueDetails(vehicleName: name, kmLeft: kmLeft.round()),
      _ => null,
    },
    NotificationType.fuelAverageImproved => switch (payload) {
      {
        'vehicle_name': final String name,
        'km_per_litre': final num current,
        'previous_km_per_litre': final num previous,
      } =>
        FuelAverageImprovedDetails(
          vehicleName: name,
          kmPerLitre: current.toDouble(),
          previousKmPerLitre: previous.toDouble(),
        ),
      _ => null,
    },
    NotificationType.tripSaved => switch (payload) {
      {'distance_m': final num metres} => TripSavedDetails(
        distanceKm: metres / 1000,
        tripId: _text('trip_id'),
        startLabel: _text('start_label'),
        endLabel: _text('end_label'),
      ),
      _ => null,
    },
    NotificationType.monthlySummary => _monthlySummary(),
    NotificationType.welcome || NotificationType.unknown => null,
  };

  MonthlySummaryDetails? _monthlySummary() {
    if (payload case {
      'month': final String value,
      'total_spent': final num total,
    }) {
      final month = DateTime.tryParse(value);
      if (month != null) {
        return MonthlySummaryDetails(
          month: month,
          totalSpent: total.toDouble(),
        );
      }
    }
    return null;
  }

  String? _text(String key) {
    final value = payload[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  @override
  List<Object?> get props => [id, type, payload, createdAt, readAt];
}
