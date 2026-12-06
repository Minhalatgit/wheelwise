import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_details.dart';
import '../../domain/entities/notification_type.dart';
import '../bloc/notifications_bloc.dart';
import '../widgets/notification_text.dart';
import '../widgets/notification_tile.dart';

/// The notifications inbox, grouped into Today and Earlier.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key, this.clock = DateTime.now});

  /// Decides what counts as today; tests pass a fixed time.
  final DateTime Function() clock;

  void _open(BuildContext context, AppNotification notification) {
    context.read<NotificationsBloc>().add(NotificationOpened(notification.id));
    switch (notification.type) {
      case NotificationType.oilChangeDue:
        context.pushNamed(AppRouteNames.oilChange);
      case NotificationType.fuelAverageImproved:
        context.pushNamed(AppRouteNames.fuelLog);
      case NotificationType.monthlySummary:
        context.pushNamed(AppRouteNames.expenses);
      case NotificationType.tripSaved:
        if (notification.details case TripSavedDetails(:final tripId?)) {
          context.pushNamed(
            AppRouteNames.tripDetail,
            pathParameters: {AppRouteParams.id: tripId},
          );
        }
      case NotificationType.welcome || NotificationType.unknown:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationTitle),
        actions: [
          BlocSelector<NotificationsBloc, NotificationsState, bool>(
            selector: (state) =>
                state is NotificationsLoaded && state.hasUnread,
            builder: (context, hasUnread) => hasUnread
                ? TextButton(
                    onPressed: () => context.read<NotificationsBloc>().add(
                      const NotificationsAllMarkedRead(),
                    ),
                    child: Text(l10n.notificationMarkAllRead),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<NotificationsBloc, NotificationsState>(
          listener: (context, state) {
            if (state case NotificationsActionFailure(:final failure)) {
              context.showAppSnackBar(failure.localizedMessage(l10n));
            }
          },
          builder: (context, state) => switch (state) {
            NotificationsInitial() ||
            NotificationsLoadInProgress() => const LoadingView(),
            NotificationsLoadFailure(:final failure) => ErrorView(
              failure: failure,
              onRetry: () => context.read<NotificationsBloc>().add(
                const NotificationsRequested(),
              ),
            ),
            NotificationsLoaded(:final notifications) =>
              RefreshIndicator.adaptive(
                onRefresh: () async => context.read<NotificationsBloc>().add(
                  const NotificationsRefreshed(),
                ),
                child: notifications.isEmpty
                    ? _empty(context)
                    : _list(context, notifications),
              ),
          },
        ),
      ),
    );
  }

  /// Scrollable, so an empty inbox can still be pulled to refresh.
  Widget _empty(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: EmptyView(
          message: context.l10n.notificationEmpty,
          icon: Icons.notifications_none_rounded,
        ),
      ),
    ),
  );

  Widget _list(BuildContext context, List<AppNotification> notifications) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final now = clock();
    final today = <AppNotification>[];
    final earlier = <AppNotification>[];
    for (final n in notifications) {
      (isSameDay(n.createdAt.toLocal(), now) ? today : earlier).add(n);
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(spacing.md),
      children: [
        for (final (title, group) in [
          (l10n.notificationToday, today),
          (l10n.notificationEarlier, earlier),
        ])
          if (group.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.only(left: spacing.xs, bottom: spacing.sm),
              child: Text(
                title.toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Card(
              margin: EdgeInsets.only(bottom: spacing.lg),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, n) in group.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    NotificationTile(
                      key: ValueKey(n.id),
                      notification: n,
                      now: now,
                      onTap: () => _open(context, n),
                    ),
                  ],
                ],
              ),
            ),
          ],
      ],
    );
  }
}
