import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/app.dart';
import 'package:wheelwise/app/config/flavor.dart';
import 'package:wheelwise/core/widgets/dismiss_keyboard.dart';
import 'package:wheelwise/features/theme/presentation/bloc/theme_bloc.dart';

import '../helpers/mocks.dart';

void main() {
  testWidgets('closes the keyboard on outside taps on every route', (
    tester,
  ) async {
    final themeBloc = MockThemeBloc();
    when(() => themeBloc.state).thenReturn(const ThemeInitial());
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const Scaffold())],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      BlocProvider<ThemeBloc>.value(
        value: themeBloc,
        child: AppView(flavor: Flavor.prod, router: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.ancestor(
        of: find.byType(Scaffold),
        matching: find.byType(DismissKeyboard),
      ),
      findsOneWidget,
    );
  });
}
