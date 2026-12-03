import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/auth/domain/entities/auth_user.dart';
import 'package:wheelwise/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wheelwise/features/notifications/domain/entities/notification_type.dart';
import 'package:wheelwise/features/push/domain/entities/push_message.dart';
import 'package:wheelwise/features/push/presentation/bloc/push_bloc.dart';
import 'package:wheelwise/features/push/presentation/widgets/push_sync.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockPushBloc extends MockBloc<PushEvent, PushState>
    implements PushBloc {}

void main() {
  late _MockAuthBloc auth;
  late _MockPushBloc push;
  late List<NotificationType> openedTypes;

  const signedIn = AuthAuthenticated(AuthUser(id: 'u', email: 'a@b.c'));
  const message = PushMessage(type: NotificationType.oilChangeDue);

  setUpAll(() => registerFallbackValue(const PushStarted()));

  setUp(() {
    auth = _MockAuthBloc();
    push = _MockPushBloc();
    openedTypes = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    AuthState authState = signedIn,
    Stream<AuthState> authChanges = const Stream.empty(),
    Stream<PushState> pushes = const Stream.empty(),
  }) async {
    whenListen(auth, authChanges, initialState: authState);
    whenListen(push, pushes, initialState: const PushIdle());
    final key = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<PushBloc>.value(value: push),
        ],
        child: PushSync(
          messengerKey: key,
          onOpen: openedTypes.add,
          child: MaterialApp(
            scaffoldMessengerKey: key,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('starts for a signed-in user', (tester) async {
    await pump(tester);
    verify(() => push.add(const PushStarted())).called(1);
  });

  testWidgets('stops on sign-out', (tester) async {
    await pump(tester, authChanges: Stream.value(const AuthUnauthenticated()));
    verify(() => push.add(const PushStopped())).called(1);
  });

  testWidgets('does nothing while signed out', (tester) async {
    await pump(tester, authState: const AuthUnauthenticated());
    verifyNever(() => push.add(any()));
  });

  testWidgets('opens the screen of a tapped push', (tester) async {
    await pump(tester, pushes: Stream.value(const PushOpened(message)));
    expect(openedTypes, [NotificationType.oilChangeDue]);
  });

  testWidgets('shows a snackbar for a foreground push', (tester) async {
    await pump(tester, pushes: Stream.value(const PushReceived(message)));
    expect(find.byType(SnackBar), findsOneWidget);
  });
}
