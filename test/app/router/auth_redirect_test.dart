import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/router/app_router.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/di/injection.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/features/auth/domain/entities/auth_user.dart';
import 'package:wheelwise/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wheelwise/features/auth/presentation/bloc/forgot_password_bloc.dart';
import 'package:wheelwise/features/auth/presentation/bloc/sign_in_bloc.dart';
import 'package:wheelwise/features/auth/presentation/bloc/sign_up_bloc.dart';
import 'package:wheelwise/features/auth/presentation/bloc/verify_email_bloc.dart';
import 'package:wheelwise/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:wheelwise/features/auth/presentation/pages/sign_in_page.dart';
import 'package:wheelwise/features/auth/presentation/pages/sign_up_page.dart';
import 'package:wheelwise/features/auth/presentation/pages/verify_email_page.dart';
import 'package:wheelwise/features/home/presentation/bloc/home_bloc.dart';
import 'package:wheelwise/features/home/presentation/pages/home_page.dart';
import 'package:wheelwise/features/notifications/presentation/bloc/notification_badge_bloc.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';
import 'package:wheelwise/features/theme/presentation/bloc/theme_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_recording_bloc.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../helpers/mocks.dart';
import '../../helpers/mocks/auth_mocks.dart';
import '../../helpers/mocks/home_mocks.dart';
import '../../helpers/mocks/notifications_mocks.dart';
import '../../helpers/mocks/trips_mocks.dart';

void main() {
  const user = AuthUser(id: 'u1', email: 'ali@example.com');

  group('authRedirect', () {
    const authRoutes = [
      AppRoutes.signIn,
      AppRoutes.signUp,
      AppRoutes.verifyEmail,
      AppRoutes.forgotPassword,
    ];

    test('stays put while the auth state is unknown', () {
      for (final location in [AppRoutes.home, ...authRoutes]) {
        expect(AppRouter.authRedirect(const AuthInitial(), location), isNull);
      }
    });

    test(
      'signed out: allows auth routes, sends everything else to sign in',
      () {
        for (final location in authRoutes) {
          expect(
            AppRouter.authRedirect(const AuthUnauthenticated(), location),
            isNull,
          );
        }
        for (final location in [
          AppRoutes.home,
          AppRoutes.garage,
          AppRoutes.profile,
          AppRoutes.fuelLog,
        ]) {
          expect(
            AppRouter.authRedirect(const AuthUnauthenticated(), location),
            AppRoutes.signIn,
          );
        }
      },
    );

    test('signed in: auth routes go home, except forgot password', () {
      for (final auth in const [
        AuthAuthenticated(user),
        AuthSignOutFailure(user: user, failure: NetworkFailure()),
      ]) {
        for (final location in [
          AppRoutes.signIn,
          AppRoutes.signUp,
          AppRoutes.verifyEmail,
        ]) {
          expect(AppRouter.authRedirect(auth, location), AppRoutes.home);
        }
        expect(AppRouter.authRedirect(auth, AppRoutes.forgotPassword), isNull);
        expect(AppRouter.authRedirect(auth, AppRoutes.home), isNull);
        expect(AppRouter.authRedirect(auth, AppRoutes.garage), isNull);
      }
    });
  });

  group('router', () {
    late MockThemeBloc themeBloc;
    late MockAuthBloc authBloc;
    late StreamController<AuthState> authStates;
    late GoRouter router;

    setUp(() {
      themeBloc = MockThemeBloc();
      when(() => themeBloc.state)
          .thenReturn(const ThemeLoadSuccess(AppThemeMode.system));

      authStates = StreamController<AuthState>();
      authBloc = MockAuthBloc();
      whenListen(
        authBloc,
        authStates.stream,
        initialState: const AuthUnauthenticated(),
      );

      final signInBloc = MockSignInBloc();
      when(() => signInBloc.state).thenReturn(const SignInInitial());
      final signUpBloc = MockSignUpBloc();
      when(() => signUpBloc.state).thenReturn(const SignUpInitial());
      final verifyEmailBloc = MockVerifyEmailBloc();
      when(() => verifyEmailBloc.state).thenReturn(const VerifyEmailInitial());
      final forgotPasswordBloc = MockForgotPasswordBloc();
      when(() => forgotPasswordBloc.state)
          .thenReturn(const ForgotPasswordInitial());

      getIt
        ..registerFactory<SignInBloc>(() => signInBloc)
        ..registerFactory<SignUpBloc>(() => signUpBloc)
        ..registerFactory<VerifyEmailBloc>(() => verifyEmailBloc)
        ..registerFactory<ForgotPasswordBloc>(() => forgotPasswordBloc);

      final homeBloc = MockHomeBloc();
      when(() => homeBloc.state).thenReturn(const HomeNoVehicle());
      final badgeBloc = MockNotificationBadgeBloc();
      when(() => badgeBloc.state).thenReturn(const NotificationBadgeInitial());
      getIt
        ..registerFactory<HomeBloc>(() => homeBloc)
        ..registerFactory<NotificationBadgeBloc>(() => badgeBloc);

      router = AppRouter.create(authBloc: authBloc);
    });

    tearDown(() async {
      router.dispose();
      await authStates.close();
      await getIt.reset();
    });

    Future<void> pumpRouter(WidgetTester tester) async {
      final recordingBloc = MockTripRecordingBloc();
      when(() => recordingBloc.state).thenReturn(const TripIdle());
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<ThemeBloc>.value(value: themeBloc),
            BlocProvider<TripRecordingBloc>.value(value: recordingBloc),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> emitAuth(WidgetTester tester, AuthState state) async {
      when(() => authBloc.state).thenReturn(state);
      authStates.add(state);
      await tester.pumpAndSettle();
    }

    testWidgets('signed out: opens sign in instead of home', (tester) async {
      await pumpRouter(tester);

      expect(find.byType(SignInPage), findsOneWidget);
      expect(router.state.matchedLocation, AppRoutes.signIn);
    });

    testWidgets('opens home once signed in, and sign in after sign-out', (
      tester,
    ) async {
      await pumpRouter(tester);
      router.pushNamed(AppRouteNames.signUp);
      await tester.pumpAndSettle();
      expect(find.byType(SignUpPage), findsOneWidget);

      await emitAuth(tester, const AuthAuthenticated(user));
      expect(find.byType(HomePage), findsOneWidget);

      await emitAuth(tester, const AuthUnauthenticated());
      expect(find.byType(SignInPage), findsOneWidget);
    });

    testWidgets('stays on forgot password when the reset code signs in', (
      tester,
    ) async {
      await pumpRouter(tester);
      router.goNamed(
        AppRouteNames.forgotPassword,
        queryParameters: {AppRouteParams.email: 'ali@example.com'},
      );
      await tester.pumpAndSettle();
      expect(find.byType(ForgotPasswordPage), findsOneWidget);

      await emitAuth(tester, const AuthAuthenticated(user));

      expect(find.byType(ForgotPasswordPage), findsOneWidget);
      expect(
        tester
            .widget<ForgotPasswordPage>(find.byType(ForgotPasswordPage))
            .initialEmail,
        'ali@example.com',
      );
    });

    testWidgets('verify email shows the email from the query', (tester) async {
      await pumpRouter(tester);
      router.goNamed(
        AppRouteNames.verifyEmail,
        queryParameters: {AppRouteParams.email: 'ali@example.com'},
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<VerifyEmailPage>(find.byType(VerifyEmailPage)).email,
        'ali@example.com',
      );
    });

    testWidgets('verify email without an email goes to sign in', (
      tester,
    ) async {
      await pumpRouter(tester);
      router.goNamed(AppRouteNames.verifyEmail);
      await tester.pumpAndSettle();

      expect(find.byType(VerifyEmailPage), findsNothing);
      expect(find.byType(SignInPage), findsOneWidget);
    });
  });
}
