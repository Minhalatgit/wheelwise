import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/features/profile/presentation/widgets/profile_menu_section.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('shows the title, rows and value ($name)', (tester) async {
      await tester.pumpApp(
        Scaffold(
          body: ProfileMenuSection(
            title: 'Account',
            children: [
              ProfileMenuTile(
                icon: Icons.person,
                label: 'Edit profile',
                onTap: () {},
              ),
              ProfileMenuTile(
                icon: Icons.contrast,
                label: 'Appearance',
                value: 'System',
                onTap: () {},
              ),
            ],
          ),
        ),
        theme: theme,
      );

      expect(find.text('ACCOUNT'), findsOneWidget);
      expect(find.text('Edit profile'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      expect(find.byType(Divider), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a destructive row uses the error color', (tester) async {
    await tester.pumpApp(
      Scaffold(
        body: ProfileMenuSection(
          children: [
            ProfileMenuTile(
              icon: Icons.delete,
              label: 'Delete account',
              destructive: true,
              onTap: () {},
            ),
          ],
        ),
      ),
    );

    final tile = tester.widget<ListTile>(find.byType(ListTile));
    expect(tile.textColor, AppTheme.light.colorScheme.error);
  });

  testWidgets('tapping a row calls onTap', (tester) async {
    var taps = 0;
    await tester.pumpApp(
      Scaffold(
        body: ProfileMenuSection(
          children: [
            ProfileMenuTile(
              icon: Icons.help,
              label: 'FAQs',
              onTap: () => taps++,
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('FAQs'));

    expect(taps, 1);
  });
}
