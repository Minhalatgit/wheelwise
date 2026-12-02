import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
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
        .thenReturn(const ThemeLoadSuccess(AppThemeMode.light));
  });

  testWidgets('shows the current mode as selected', (tester) async {
    await tester.pumpApp(
      const Scaffold(body: ThemeModeSelector()),
      themeBloc: themeBloc,
    );

    final button = tester.widget<SegmentedButton<AppThemeMode>>(
      find.byType(SegmentedButton<AppThemeMode>),
    );
    expect(button.selected, {AppThemeMode.light});
    expect(find.text('System'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
  });

  testWidgets('adds ThemeModeChanged when a segment is tapped', (tester) async {
    await tester.pumpApp(
      const Scaffold(body: ThemeModeSelector()),
      themeBloc: themeBloc,
    );

    await tester.tap(find.text('Dark'));

    verify(() => themeBloc.add(const ThemeModeChanged(AppThemeMode.dark)))
        .called(1);
  });
}
