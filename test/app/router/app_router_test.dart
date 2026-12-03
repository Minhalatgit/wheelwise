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
import 'package:wheelwise/features/profile/domain/entities/profile.dart';
import 'package:wheelwise/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:wheelwise/features/profile/presentation/pages/profile_page.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';
import 'package:wheelwise/features/theme/presentation/bloc/theme_bloc.dart';
import 'package:wheelwise/features/vehicles/presentation/bloc/vehicles_bloc.dart';
import 'package:wheelwise/features/vehicles/presentation/pages/vehicles_page.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../helpers/mocks.dart';
import '../../helpers/mocks/auth_mocks.dart';
import '../../helpers/mocks/profile_mocks.dart';
import '../../helpers/mocks/vehicles_mocks.dart';

void main() {
  late MockThemeBloc themeBloc;
  late MockAuthBloc authBloc;
  late MockProfileBloc profileBloc;
  late GoRouter router;

  const user = AuthUser(id: 'u1', email: 'ali@example.com');

  setUp(() {
    themeBloc = MockThemeBloc();
    when(() => themeBloc.state)
        .thenReturn(const ThemeLoadSuccess(AppThemeMode.system));
    authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(const AuthAuthenticated(user));
    profileBloc = MockProfileBloc();
    when(() => profileBloc.state).thenReturn(
      const ProfileLoadSuccess(
        Profile(id: 'u1', email: 'ali@example.com', fullName: 'Ali'),
      ),
    );
    // The Profile tab's route builder resolves its Bloc from get_it.
    getIt.registerFactory<ProfileBloc>(() => profileBloc);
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
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeBloc>.value(value: themeBloc),
          BlocProvider<AuthBloc>.value(value: authBloc),
        ],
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
    expect(find.byType(ProfilePage), findsOneWidget);
    verify(() => profileBloc.add(const ProfileRequested())).called(1);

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
