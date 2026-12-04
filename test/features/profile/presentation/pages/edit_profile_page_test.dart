import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/domain/entities/image_source_type.dart';
import 'package:wheelwise/core/media/domain/entities/picked_image.dart';
import 'package:wheelwise/core/widgets/error_view.dart';
import 'package:wheelwise/core/widgets/loading_view.dart';
import 'package:wheelwise/core/widgets/submit_button.dart';
import 'package:wheelwise/features/profile/domain/entities/profile.dart';
import 'package:wheelwise/features/profile/presentation/bloc/edit_profile_bloc.dart';
import 'package:wheelwise/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:wheelwise/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/profile_mocks.dart';
import '../../../../helpers/keyboard.dart';

void main() {
  late MockEditProfileBloc bloc;

  const profile = Profile(
    id: 'u1',
    email: 'ali.khan@example.com',
    fullName: 'Ali Khan',
    phone: '0300 1234567',
    city: 'Karachi',
  );
  const withPhoto = Profile(
    id: 'u1',
    email: 'ali.khan@example.com',
    fullName: 'Ali Khan',
    avatarPath: 'u1/avatar.jpg',
    avatarUrl: 'https://example.com/avatar.jpg',
  );
  // A valid 1x1 PNG, so Image.memory decodes it.
  final image = PickedImage(
    bytes: base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
      '+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    ),
    fileName: 'me.png',
    mimeType: 'image/png',
  );
  const previousPageText = 'previous page';

  setUpAll(() => registerFallbackValue(const EditProfileStarted()));

  setUp(() {
    bloc = MockEditProfileBloc();
    when(() => bloc.state).thenReturn(const EditProfileReady(profile: profile));
  });

  /// Pumps the page on top of a previous route, so `pop` can be checked.
  Future<void> pumpPage(
    WidgetTester tester, {
    ThemeData? theme,
    bool settle = true,
  }) async {
    final router = GoRouter(
      initialLocation: '/edit',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text(previousPageText)),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, _) => BlocProvider<EditProfileBloc>.value(
                value: bloc,
                child: const EditProfilePage(),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: theme ?? AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tapSave(WidgetTester tester) async {
    await tester.ensureVisible(find.byType(SubmitButton));
    await tester.tap(find.byType(SubmitButton));
    await tester.pump();
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows the form filled in ($name)', (tester) async {
      await pumpPage(tester, theme: theme);

      expect(find.text('Edit profile'), findsOneWidget);
      expect(find.text('AK'), findsOneWidget);
      expect(find.text('Add photo'), findsOneWidget);
      expect(find.text('Remove photo'), findsNothing);
      expect(find.text('Ali Khan'), findsOneWidget);
      expect(find.text('ali.khan@example.com'), findsOneWidget);
      expect(find.text("Your sign-in email can't be changed."), findsOneWidget);
      expect(find.text('0300 1234567'), findsOneWidget);
      expect(find.text('Karachi'), findsOneWidget);
      expect(find.text('Save changes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a picked photo ($name)', (tester) async {
      when(() => bloc.state)
          .thenReturn(EditProfileReady(profile: profile, newAvatar: image));

      await pumpPage(tester, theme: theme);

      final avatar = tester.widget<ProfileAvatar>(find.byType(ProfileAvatar));
      expect(avatar.bytes, image.bytes);
      expect(find.text('Change photo'), findsOneWidget);
      expect(find.text('Remove photo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the load error ($name)', (tester) async {
      when(() => bloc.state)
          .thenReturn(const EditProfileLoadFailure(NetworkFailure()));

      await pumpPage(tester, theme: theme);

      expect(find.byType(ErrorView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows a spinner while loading', (tester) async {
    when(() => bloc.state).thenReturn(const EditProfileLoadInProgress());

    await pumpPage(tester, settle: false);

    expect(find.byType(LoadingView), findsOneWidget);
  });

  testWidgets('Retry reloads', (tester) async {
    when(() => bloc.state)
        .thenReturn(const EditProfileLoadFailure(ServerFailure()));
    await pumpPage(tester);

    await tester.tap(find.text('Retry'));

    verify(() => bloc.add(const EditProfileStarted())).called(1);
  });

  testWidgets('the email cannot be edited', (tester) async {
    await pumpPage(tester);

    final email = tester.widget<TextField>(
      find.descendant(
        of: field('ali.khan@example.com'),
        matching: find.byType(TextField),
      ),
    );
    expect(email.readOnly, isTrue);
  });

  testWidgets('a saved photo shows its URL and can be removed', (tester) async {
    when(() => bloc.state)
        .thenReturn(const EditProfileReady(profile: withPhoto));
    await pumpPage(tester);

    final avatar = tester.widget<ProfileAvatar>(find.byType(ProfileAvatar));
    expect(avatar.imageUrl, 'https://example.com/avatar.jpg');
    await tester.tap(find.text('Remove photo'));

    verify(() => bloc.add(const EditProfilePhotoRemoved())).called(1);
  });

  testWidgets('a removed photo falls back to initials', (tester) async {
    when(() => bloc.state).thenReturn(
      const EditProfileReady(profile: withPhoto, avatarRemoved: true),
    );

    await pumpPage(tester);

    final avatar = tester.widget<ProfileAvatar>(find.byType(ProfileAvatar));
    expect(avatar.imageUrl, isNull);
    expect(find.text('Add photo'), findsOneWidget);
  });

  testWidgets('Add photo asks for a source and sends it', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Add photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();

    verify(
      () => bloc.add(const EditProfilePhotoPicked(ImageSourceType.gallery)),
    ).called(1);
  });

  testWidgets('closing the source sheet does nothing', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text('Add photo'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    verifyNever(() => bloc.add(any(that: isA<EditProfilePhotoPicked>())));
  });

  testWidgets('Save sends the field values', (tester) async {
    await pumpPage(tester);

    await tester.enterText(field('Ali Khan'), 'Ali Raza');
    await tester.enterText(field('Karachi'), 'Lahore');
    await tapSave(tester);

    verify(
      () => bloc.add(
        const EditProfileSubmitted(
          fullName: 'Ali Raza',
          phone: '0300 1234567',
          city: 'Lahore',
        ),
      ),
    ).called(1);
  });

  testWidgets('an empty name is rejected inline', (tester) async {
    await pumpPage(tester);

    await tester.enterText(field('Ali Khan'), '  ');
    await tapSave(tester);
    await tester.pump();

    expect(find.text('Enter your name'), findsOneWidget);
    verifyNever(() => bloc.add(any(that: isA<EditProfileSubmitted>())));
  });

  testWidgets('an invalid phone is rejected inline', (tester) async {
    await pumpPage(tester);

    await tester.enterText(field('0300 1234567'), 'abc');
    await tapSave(tester);
    await tester.pump();

    expect(find.text('Enter a valid phone number'), findsOneWidget);
    verifyNever(() => bloc.add(any(that: isA<EditProfileSubmitted>())));
  });

  testWidgets('limits the field lengths to the database limits', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.enterText(field('Karachi'), 'c' * 80);
    await tester.pump();

    expect(find.text('c' * Profile.maxCityLength), findsOneWidget);
  });

  testWidgets('disables the buttons while saving', (tester) async {
    when(() => bloc.state)
        .thenReturn(const EditProfileSubmitInProgress(profile: withPhoto));

    await pumpPage(tester, settle: false);

    final save = tester.widget<SubmitButton>(find.byType(SubmitButton));
    expect(save.isLoading, isTrue);
    final change = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('Change photo'),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
    expect(change.onPressed, isNull);
  });

  testWidgets('closes with a snackbar after saving', (tester) async {
    whenListen(
      bloc,
      Stream.value(const EditProfileSubmitSuccess(profile: profile)),
      initialState: const EditProfileReady(profile: profile),
    );

    await pumpPage(tester);

    expect(find.text(previousPageText), findsOneWidget);
    expect(find.text('Profile updated'), findsOneWidget);
  });

  testWidgets('a failed save shows a snackbar and keeps the form', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream.value(
        const EditProfileSubmitFailure(
          profile: profile,
          failure: NetworkFailure(),
        ),
      ),
      initialState: const EditProfileReady(profile: profile),
    );

    await pumpPage(tester);

    expect(find.textContaining('No connection'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);
    expect(find.text(previousPageText), findsNothing);
  });

  testWidgets('a failed pick shows a snackbar', (tester) async {
    whenListen(
      bloc,
      Stream.value(
        const EditProfilePhotoFailure(
          profile: profile,
          failure: PermissionFailure(),
        ),
      ),
      initialState: const EditProfileReady(profile: profile),
    );

    await pumpPage(tester);

    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('keyboard "Next" skips the read-only email', (tester) async {
    await pumpPage(tester);

    for (final (from, to) in [('Full name', 'Phone'), ('Phone', 'City')]) {
      await pressKeyboardAction(tester, field(from), TextInputAction.next);
      expect(hasFocus(tester, field(to)), isTrue, reason: '$from -> $to');
    }
    await pressKeyboardAction(tester, field('City'), TextInputAction.done);

    expect(tester.testTextInput.isVisible, isFalse);
  });
}
