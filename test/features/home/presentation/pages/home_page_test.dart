import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/features/home/presentation/pages/home_page.dart';
import 'package:wheelwise/features/theme/domain/entities/app_theme_mode.dart';
import 'package:wheelwise/features/theme/presentation/bloc/theme_bloc.dart';
import 'package:wheelwise/features/theme/presentation/widgets/theme_mode_selector.dart';

import '../../../../helpers/mocks.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  late MockThemeBloc themeBloc;

  setUp(() {
    themeBloc = MockThemeBloc();
    when(() => themeBloc.state)
        .thenReturn(const ThemeLoadSuccess(AppThemeMode.system));
  });

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('renders in $name theme', (tester) async {
      await tester.pumpApp(
        const HomePage(),
        theme: theme,
        themeBloc: themeBloc,
      );

      expect(find.text('Wheelwise'), findsOneWidget);
      expect(find.byType(ThemeModeSelector), findsOneWidget);
      expect(find.text('Fuel log'), findsOneWidget);
      expect(find.text('Oil change'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows a snackbar when saving the theme fails', (tester) async {
    whenListen(
      themeBloc,
      Stream.value(
        const ThemeUpdateFailure(
          mode: AppThemeMode.system,
          failure: CacheFailure(),
        ),
      ),
      initialState: const ThemeLoadSuccess(AppThemeMode.system),
    );

    await tester.pumpApp(const HomePage(), themeBloc: themeBloc);
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(
      find.text("We couldn't save your settings on this device."),
      findsOneWidget,
    );
  });
}
