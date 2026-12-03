import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/di/injection.dart';
import 'package:wheelwise/features/auth/domain/entities/auth_user.dart';
import 'package:wheelwise/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wheelwise/features/home/presentation/pages/home_page.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';
import 'package:wheelwise/features/theme/presentation/bloc/theme_bloc.dart';
import 'package:wheelwise/features/vehicles/presentation/bloc/vehicles_bloc.dart';
import 'package:wheelwise/features/vehicles/presentation/pages/vehicles_page.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../helpers/mocks.dart';
import '../../helpers/mocks/auth_mocks.dart';
import '../../helpers/mocks/vehicles_mocks.dart';

void main() {
  late MockThemeBloc themeBloc;
  late MockAuthBloc authBloc;
  late GoRouter router;

  const user = AuthUser(id: 'u1', email: 'ali@example.com');

  setUp(() {
    themeBloc = MockThemeBloc();
    when(() => themeBloc.state)
        .thenReturn(const ThemeLoadSuccess(AppThemeMode.system));
    authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(const AuthAuthenticated(user));
    router = AppRouter.create(authBloc: authBloc);
    // The Garage tab's route builder resolves its Bloc from get_it.
    getIt.registerFactory<VehiclesBloc>(() {
      final bloc = MockVehiclesBloc();
      when(() => bloc.state).thenReturn(const VehiclesLoadSuccess([]));
      return bloc;
    });
  });

  tearDown(() async {
    router.dispose();
    await getIt.reset();
  });

  Future<void> pumpRouter(WidgetTester tester, {ThemeData? theme}) {
    return tester.pumpWidget(
      BlocProvider<ThemeBloc>.value(
        value: themeBloc,
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('starts on Home with three tabs ($name)', (tester) async {
      await pumpRouter(tester, theme: theme);
      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('switches to the Garage and Profile tabs', (tester) async {
    await pumpRouter(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Garage'));
    await tester.pumpAndSettle();
    expect(find.byType(VehiclesPage), findsOneWidget);
    expect(router.state.matchedLocation, AppRoutes.garage);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, AppRoutes.profile);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  test('route paths with an id use the shared parameter name', () {
    for (final path in [
      AppRoutes.vehicleEdit,
      AppRoutes.fuelEdit,
      AppRoutes.expenseEdit,
    ]) {
      expect(path, contains(':${AppRouteParams.id}'));
    }
  });
}
