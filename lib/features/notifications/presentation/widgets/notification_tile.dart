import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_type.dart';
import 'notification_text.dart';

/// One notification: icon, title, body, time and an unread dot.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.now,
    required this.onTap,
  });

  final AppNotification notification;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spacing = context.spacing;
    final l10n = context.l10n;
    final text = notificationText(notification, l10n);
    final muted = theme.colorScheme.onSurfaceVariant;

    return ListTile(
      contentPadding: EdgeInsets.symmetric(
        horizontal: spacing.md,
        vertical: spacing.xs,
      ),
      leading: Icon(switch (notification.type) {
        NotificationType.welcome => Icons.waving_hand_outlined,
        NotificationType.oilChangeDue => Icons.water_drop_outlined,
        NotificationType.tripSaved => Icons.route_outlined,
        NotificationType.monthlySummary =>
          Icons.account_balance_wallet_outlined,
        NotificationType.fuelAverageImproved => Icons.trending_up_rounded,
        NotificationType.unknown => Icons.notifications_none_rounded,
      }),
      title: Text(text.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text.body),
          SizedBox(height: spacing.xs),
          Text(
            notificationTime(notification.createdAt, now, l10n),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
      ),
      trailing: notification.isUnread
          ? Semantics(
              label: l10n.notificationUnreadLabel,
              child: Badge(
                smallSize: spacing.sm,
                backgroundColor: theme.colorScheme.secondary,
              ),
            )
          : null,
      onTap: onTap,
    );
  }
}
