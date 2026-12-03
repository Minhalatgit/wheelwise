import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../bloc/oil_reminder_bloc.dart';

/// Starts and stops [OilReminderBloc] with the signed-in user.
class OilReminderSync extends StatefulWidget {
  const OilReminderSync({super.key, required this.child});

  final Widget child;

  @override
  State<OilReminderSync> createState() => _OilReminderSyncState();
}

class _OilReminderSyncState extends State<OilReminderSync> {
  @override
  void initState() {
    super.initState();
    _apply(context.read<AuthBloc>().state);
  }

  static bool _signedIn(AuthState state) =>
      state is AuthAuthenticated || state is AuthSignOutFailure;

  void _apply(AuthState state) {
    if (state is AuthInitial) return;
    context.read<OilReminderBloc>().add(
      _signedIn(state)
          ? const OilReminderStarted()
          : const OilReminderStopped(),
    );
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    listenWhen: (previous, current) =>
        previous is AuthInitial || _signedIn(previous) != _signedIn(current),
    listener: (context, state) => _apply(state),
    child: widget.child,
  );
}
