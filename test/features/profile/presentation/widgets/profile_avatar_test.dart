import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/features/profile/presentation/widgets/profile_avatar.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  group('initialsOf', () {
    for (final (name, initials) in [
      ('Ali Khan', 'AK'),
      ('ali', 'A'),
      ('  Syed Ali  Raza ', 'SR'),
      ('', ''),
      ('   ', ''),
      ('élan vital', 'ÉV'),
      ('🚗 Driver', '🚗D'),
    ]) {
      test('"$name" → "$initials"', () {
        expect(ProfileAvatar.initialsOf(name), initials);
      });
    }
  });

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows initials without a photo ($name)', (tester) async {
      await tester.pumpApp(
        const Scaffold(body: ProfileAvatar(name: 'Ali Khan')),
        theme: theme,
      );

      expect(find.text('AK'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows a person icon without a name', (tester) async {
    await tester.pumpApp(const Scaffold(body: ProfileAvatar(name: '')));

    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
  });

  testWidgets('shows picked bytes before a URL', (tester) async {
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
      '+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
    await tester.pumpApp(
      Scaffold(
        body: ProfileAvatar(
          name: 'Ali',
          bytes: bytes,
          imageUrl: 'https://example.com/a.jpg',
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<MemoryImage>());
  });

  testWidgets('falls back to initials when the URL fails', (tester) async {
    await tester.pumpApp(
      const Scaffold(
        body: ProfileAvatar(
          name: 'Ali Khan',
          imageUrl: 'https://example.com/missing.jpg',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AK'), findsOneWidget);
  });

  testWidgets('has an accessibility label', (tester) async {
    await tester.pumpApp(const Scaffold(body: ProfileAvatar(name: 'Ali')));

    expect(find.bySemanticsLabel('Profile photo'), findsOneWidget);
  });
}
