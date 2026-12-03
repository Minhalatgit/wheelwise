import 'package:go_router/go_router.dart';

import '../../features/notifications/domain/entities/notification_type.dart';
import 'app_router.dart';

/// Opens the screen a tapped push is about (the same ones as in the inbox).
void openPushDestination(GoRouter router, NotificationType type) {
  router.pushNamed(switch (type) {
    NotificationType.oilChangeDue => AppRouteNames.oilChange,
    NotificationType.fuelAverageImproved => AppRouteNames.fuelLog,
    NotificationType.monthlySummary => AppRouteNames.expenses,
    NotificationType.welcome ||
    NotificationType.tripSaved ||
    NotificationType.unknown => AppRouteNames.notifications,
  });
}
