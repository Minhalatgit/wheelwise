import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../profile/presentation/widgets/profile_menu_section.dart';
import '../bloc/notification_badge_bloc.dart';

/// The Profile menu's "Notifications" row with its unread count.
class NotificationMenuTile extends StatelessWidget {
  const NotificationMenuTile({super.key});

  Future<void> _open(BuildContext context) async {
    final bloc = context.read<NotificationBadgeBloc>();
    await context.pushNamed(AppRouteNames.notifications);
    if (!bloc.isClosed) bloc.add(const NotificationBadgeRequested());
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationBadgeBloc, NotificationBadgeState>(
      builder: (context, state) => ProfileMenuTile(
        icon: Icons.notifications_none_rounded,
        label: context.l10n.notificationTitle,
        badgeCount: state.unreadCount,
        onTap: () => _open(context),
      ),
    );
  }
}
