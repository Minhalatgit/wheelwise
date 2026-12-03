import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/widgets/error_view.dart';
import 'package:wheelwise/features/auth/domain/entities/auth_user.dart';
import 'package:wheelwise/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wheelwise/features/notifications/presentation/bloc/notification_badge_bloc.dart';
import 'package:wheelwise/features/profile/domain/entities/profile.dart';
import 'package:wheelwise/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:wheelwise/features/profile/presentation/pages/profile_page.dart';
import 'package:wheelwise/features/profile/presentation/widgets/appearance_sheet.dart';
import 'package:wheelwise/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';
import 'package:wheelwise/features/theme/presentation/bloc/theme_bloc.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks.dart';
import '../../../../helpers/mocks/auth_mocks.dart';
import '../../../../helpers/mocks/notifications_mocks.dart';
import '../../../../helpers/mocks/profile_mocks.dart';

void main() {
  late MockProfileBloc profileBloc;
  late MockAuthBloc authBloc;
  late MockThemeBloc themeBloc;
  late MockNotificationBadgeBloc badgeBloc;

  const user = AuthUser(id: 'u1', email: 'ali.khan@example.com');
  const profile = Profile(
    id: 'u1',
    email: 'ali.khan@example.com',
    fullName: 'Ali Khan',
  );

  setUpAll(() {
    registerFallbackValue(const ProfileRequested());
    registerFallbackValue(const AuthSignOutRequested());
    registerFallbackValue(const ThemeModeChanged(AppThemeMode.system));
  });

  setUp(() {
    badgeBloc = MockNotificationBadgeBloc();
    when(() => badgeBloc.state).thenReturn(const NotificationBadgeInitial());
    profileBloc = MockProfileBloc();
    when(() => profileBloc.state).thenReturn(const ProfileLoadSuccess(profile));
    authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(const AuthAuthenticated(user));
    themeBloc = MockThemeBloc();
    when(() => themeBloc.state)
        .thenReturn(const ThemeLoadSuccess(AppThemeMode.system));
  });

  /// Pumps the page with stand-in pages for the routes it opens.
  /// Returns the router so tests can check where it went.
  Future<GoRouter> pumpPage(
    WidgetTester tester, {
    ThemeData? theme,
    bool? editResult,
    bool settle = true,
  }) async {
    Widget stub(String name) => Scaffold(body: Text('$name page'));
    final router = GoRouter(
      initialLocation: AppRoutes.profile,
      routes: [
        GoRoute(
          path: AppRoutes.profile,
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<ProfileBloc>.value(value: profileBloc),
              BlocProvider<NotificationBadgeBloc>.value(value: badgeBloc),
            ],
            child: const ProfilePage(appVersion: '1.2.3'),
          ),
        ),
        GoRoute(
          path: AppRoutes.editProfile,
          name: AppRouteNames.editProfile,
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(editResult),
              child: const Text('edit page'),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.faqs,
          name: AppRouteNames.faqs,
          builder: (_, _) => stub('faqs'),
        ),
        GoRoute(
          path: AppRoutes.support,
          name: AppRouteNames.support,
          builder: (_, _) => stub('support'),
        ),
        GoRoute(
          path: AppRoutes.deleteAccount,
          name: AppRouteNames.deleteAccount,
          builder: (_, _) => stub('delete account'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<ThemeBloc>.value(value: themeBloc),
        ],
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return router;
  }

  Future<void> tapRow(WidgetTester tester, String label) async {
    await tester.scrollUntilVisible(find.text(label), 100);
    // Fully on screen, not just peeking in at the bottom edge.
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows the profile and the menu ($name)', (tester) async {
      await pumpPage(tester, theme: theme);

      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Ali Khan'), findsOneWidget);
      expect(find.text('ali.khan@example.com'), findsOneWidget);
      expect(find.text('AK'), findsOneWidget);
      for (final label in [
        'Edit profile',
        'Notifications',
        'Appearance',
        'System',
        'FAQs',
        'Contact support',
        'Log out',
        'Delete account',
        'Wheelwise v1.2.3',
      ]) {
        await tester.scrollUntilVisible(find.text(label), 100);
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps the menu when loading fails ($name)', (tester) async {
      when(() => profileBloc.state)
          .thenReturn(const ProfileLoadFailure(NetworkFailure()));

      await pumpPage(tester, theme: theme);

      expect(find.byType(ErrorView), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Log out'), 100);
      expect(find.text('Log out'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('hides features that are not in v1', (tester) async {
    await pumpPage(tester);

    for (final label in ['Trip tracking', 'Chat with assistant']) {
      expect(find.text(label), findsNothing, reason: label);
    }
  });

  testWidgets('shows the photo when there is a signed URL', (tester) async {
    when(() => profileBloc.state).thenReturn(
      const ProfileLoadSuccess(
        Profile(
          id: 'u1',
          email: 'a@b.c',
          fullName: 'Ali Khan',
          avatarPath: 'u1/avatar.jpg',
          avatarUrl: 'https://example.com/avatar.jpg',
        ),
      ),
    );

    await pumpPage(tester);

    final avatar = tester.widget<ProfileAvatar>(find.byType(ProfileAvatar));
    expect(avatar.imageUrl, 'https://example.com/avatar.jpg');
  });

  testWidgets('shows a placeholder when the name is empty', (tester) async {
    when(() => profileBloc.state).thenReturn(
      const ProfileLoadSuccess(Profile(id: 'u1', email: 'a@b.c', fullName: '')),
    );

    await pumpPage(tester);

    expect(find.text('No name yet'), findsOneWidget);
  });

  testWidgets('shows a spinner while loading', (tester) async {
    when(() => profileBloc.state).thenReturn(const ProfileLoadInProgress());

    await pumpPage(tester, settle: false);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Retry reloads the profile', (tester) async {
    when(() => profileBloc.state)
        .thenReturn(const ProfileLoadFailure(ServerFailure()));
    await pumpPage(tester);

    await tester.tap(find.text('Retry'));

    verify(() => profileBloc.add(const ProfileRequested())).called(1);
  });

  testWidgets('Edit profile refreshes after a save', (tester) async {
    await pumpPage(tester, editResult: true);

    await tapRow(tester, 'Edit profile');
    expect(find.text('edit page'), findsOneWidget);
    await tester.tap(find.text('edit page'));
    await tester.pumpAndSettle();

    verify(() => profileBloc.add(const ProfileRefreshed())).called(1);
  });

  testWidgets('tapping the header opens Edit profile; no refresh on back', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.text('Ali Khan'));
    await tester.pumpAndSettle();
    expect(find.text('edit page'), findsOneWidget);
    await tester.tap(find.text('edit page'));
    await tester.pumpAndSettle();

    verifyNever(() => profileBloc.add(const ProfileRefreshed()));
  });

  for (final (label, page) in [
    ('FAQs', 'faqs page'),
    ('Contact support', 'support page'),
    ('Delete account', 'delete account page'),
  ]) {
    testWidgets('$label opens its screen', (tester) async {
      await pumpPage(tester);

      await tapRow(tester, label);

      expect(find.text(page), findsOneWidget);
    });
  }

  testWidgets('Log out signs out through the AuthBloc', (tester) async {
    await pumpPage(tester);

    await tapRow(tester, 'Log out');

    verify(() => authBloc.add(const AuthSignOutRequested())).called(1);
  });

  testWidgets('shows a snackbar when signing out fails', (tester) async {
    whenListen(
      authBloc,
      Stream.value(
        const AuthSignOutFailure(user: user, failure: NetworkFailure()),
      ),
      initialState: const AuthAuthenticated(user),
    );

    await pumpPage(tester);

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('connection'), findsOneWidget);
  });

  testWidgets('shows a snackbar when a refresh fails', (tester) async {
    whenListen(
      profileBloc,
      Stream.value(
        const ProfileRefreshFailure(profile: profile, failure: ServerFailure()),
      ),
      initialState: const ProfileLoadSuccess(profile),
    );

    await pumpPage(tester);

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Ali Khan'), findsOneWidget);
  });

  testWidgets('shows a snackbar when saving the theme fails', (tester) async {
    whenListen(
      themeBloc,
      Stream.value(
        const ThemeUpdateFailure(
          mode: AppThemeMode.system,
          failure: CacheFailure(),
        ),
      ),
      initialState: const ThemeLoadSuccess(AppThemeMode.dark),
    );

    await pumpPage(tester);

    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('Appearance shows the current mode and opens the sheet', (
    tester,
  ) async {
    when(() => themeBloc.state)
        .thenReturn(const ThemeLoadSuccess(AppThemeMode.dark));
    await pumpPage(tester);
    expect(find.text('Dark'), findsOneWidget);

    await tapRow(tester, 'Appearance');

    expect(find.byType(AppearanceSheet), findsOneWidget);
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    verify(() => themeBloc.add(const ThemeModeChanged(AppThemeMode.light)))
        .called(1);
    expect(find.byType(AppearanceSheet), findsNothing);
  });
}
