import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../bloc/trip_recording_bloc.dart';

/// Starts and stops [TripRecordingBloc] with the signed-in user.
class TripRecordingSync extends StatefulWidget {
  const TripRecordingSync({super.key, required this.child});

  final Widget child;

  @override
  State<TripRecordingSync> createState() => _TripRecordingSyncState();
}

class _TripRecordingSyncState extends State<TripRecordingSync> {
  @override
  void initState() {
    super.initState();
    _apply(context.read<AuthBloc>().state);
  }

  static bool _signedIn(AuthState state) =>
      state is AuthAuthenticated || state is AuthSignOutFailure;

  void _apply(AuthState state) {
    if (state is AuthInitial) return;
    context.read<TripRecordingBloc>().add(
      _signedIn(state)
          ? const TripRecordingStarted()
          : const TripRecordingStopped(),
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
