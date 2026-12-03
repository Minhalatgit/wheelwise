import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../notifications/domain/entities/app_notification.dart';
import '../../../notifications/domain/entities/notification_type.dart';
import '../../../notifications/presentation/widgets/notification_text.dart';
import '../bloc/push_bloc.dart';

/// Starts and stops [PushBloc] with the signed-in user, and reacts to
/// incoming pushes. It sits above the `MaterialApp`, so it gets navigation
/// and the messenger from outside.
class PushSync extends StatefulWidget {
  const PushSync({
    super.key,
    required this.messengerKey,
    required this.onOpen,
    required this.child,
  });

  final GlobalKey<ScaffoldMessengerState> messengerKey;

  /// Opens the screen for a tapped push.
  final ValueChanged<NotificationType> onOpen;
  final Widget child;

  @override
  State<PushSync> createState() => _PushSyncState();
}

class _PushSyncState extends State<PushSync> {
  @override
  void initState() {
    super.initState();
    if (_signedIn(context.read<AuthBloc>().state)) {
      context.read<PushBloc>().add(const PushStarted());
    }
  }

  static bool _signedIn(AuthState state) =>
      state is AuthAuthenticated || state is AuthSignOutFailure;

  void _onPush(BuildContext context, PushState state) {
    switch (state) {
      case PushOpened(:final message):
        widget.onOpen(message.type);
      case PushReceived(:final message):
        final messenger = widget.messengerKey.currentState;
        if (messenger == null) return;
        final text = notificationText(
          AppNotification(
            id: message.notificationId ?? '',
            type: message.type,
            createdAt: DateTime.now(),
          ),
          AppLocalizations.of(messenger.context),
        );
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(text.title)));
      case PushIdle():
        break;
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<AuthBloc, AuthState>(
        listenWhen: (previous, current) =>
            _signedIn(previous) != _signedIn(current),
        listener: (context, state) => context.read<PushBloc>().add(
          _signedIn(state) ? const PushStarted() : const PushStopped(),
        ),
      ),
      BlocListener<PushBloc, PushState>(listener: _onPush),
    ],
    child: widget.child,
  );
}
