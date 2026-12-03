import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';

/// The greeting, with the notifications button and its unread dot.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.now,
    required this.firstName,
    required this.unreadCount,
    required this.onNotifications,
  });

  final DateTime now;
  final String firstName;
  final int unreadCount;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final spacing = context.spacing;
    final greeting = switch (now.hour) {
      < 12 => l10n.homeGreetingMorning,
      < 17 => l10n.homeGreetingAfternoon,
      _ => l10n.homeGreetingEvening,
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(
        spacing.md,
        spacing.md,
        spacing.sm,
        spacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (firstName.isNotEmpty) ...[
                  Text(
                    greeting,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(firstName, style: theme.textTheme.headlineMedium),
                ] else
                  Text(greeting, style: theme.textTheme.headlineMedium),
              ],
            ),
          ),
          IconButton(
            tooltip: unreadCount > 0
                ? l10n.homeNotificationsUnread(unreadCount)
                : l10n.notificationTitle,
            onPressed: onNotifications,
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
