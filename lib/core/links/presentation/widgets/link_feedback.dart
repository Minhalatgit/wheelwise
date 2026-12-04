import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../bloc/link_bloc.dart';

/// Reports a link that couldn't be opened. It sits above the `MaterialApp`,
/// so one snackbar is shown however many screens are stacked.
class LinkFeedback extends StatelessWidget {
  const LinkFeedback({
    super.key,
    required this.messengerKey,
    required this.child,
  });

  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final Widget child;

  @override
  Widget build(BuildContext context) => BlocListener<LinkBloc, LinkState>(
    listener: (context, state) {
      final messenger = messengerKey.currentState;
      if (messenger == null) return;
      final l10n = AppLocalizations.of(messenger.context);
      final message = switch (state) {
        LinkUnavailable() => l10n.commonComingSoon,
        LinkOpenFailure() => l10n.commonLinkFailed,
        LinkIdle() || LinkOpenInProgress() => null,
      };
      if (message == null) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    },
    child: child,
  );
}
