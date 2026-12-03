import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/features/profile/presentation/widgets/appearance_sheet.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';
import 'package:wheelwise/features/theme/presentation/bloc/theme_bloc.dart';

import '../../../../helpers/mocks.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  late MockThemeBloc themeBloc;

  setUpAll(
    () => registerFallbackValue(const ThemeModeChanged(AppThemeMode.system)),
  );

  setUp(() {
    themeBloc = MockThemeBloc();
    when(() => themeBloc.state)
        .thenReturn(const ThemeLoadSuccess(AppThemeMode.light));
  });

  Future<void> openSheet(WidgetTester tester, {ThemeData? theme}) async {
    await tester.pumpApp(
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppearanceSheet(context),
            child: const Text('open'),
          ),
        ),
      ),
      theme: theme,
      themeBloc: themeBloc,
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('lists the three modes and marks the current one ($name)', (
      tester,
    ) async {
      await openSheet(tester, theme: theme);

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      final light = tester.widget<ListTile>(
        find.widgetWithText(ListTile, 'Light'),
      );
      expect(light.selected, isTrue);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final mode in AppThemeMode.values) {
    testWidgets('choosing ${mode.name} applies it and closes', (tester) async {
      await openSheet(tester);

      await tester.tap(
        find.text(switch (mode) {
          AppThemeMode.system => 'System',
          AppThemeMode.light => 'Light',
          AppThemeMode.dark => 'Dark',
        }),
      );
      await tester.pumpAndSettle();

      verify(() => themeBloc.add(ThemeModeChanged(mode))).called(1);
      expect(find.byType(AppearanceSheet), findsNothing);
    });
  }
}
