import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/app/router/go_router_refresh_stream.dart';

void main() {
  test('notifies listeners on every stream event', () async {
    final controller = StreamController<int>();
    final notifier = GoRouterRefreshStream(controller.stream);
    var notifications = 0;
    notifier.addListener(() => notifications++);

    controller
      ..add(1)
      ..add(2);
    await Future<void>.delayed(Duration.zero);

    expect(notifications, 2);

    notifier.dispose();
    await controller.close();
  });

  test('stops listening after dispose', () async {
    final controller = StreamController<int>();
    GoRouterRefreshStream(controller.stream).dispose();
    await Future<void>.delayed(Duration.zero);

    expect(controller.hasListener, isFalse);
    await controller.close();
  });
}
