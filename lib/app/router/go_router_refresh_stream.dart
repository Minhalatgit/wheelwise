import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Bridges a stream (e.g. the auth Bloc's `stream`) to go_router's
/// `refreshListenable`.
///
/// This is the single `ChangeNotifier` allowed in the app (see AGENTS.md).
/// It holds no state: it only notifies go_router to re-run its redirect.
final class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
