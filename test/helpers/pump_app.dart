import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/features/theme/presentation/bloc/theme_bloc.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import 'mocks.dart';

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside a `MaterialApp` with localization, the given
  /// [theme], and a [ThemeBloc] (a stubbed [MockThemeBloc] by default).
  Future<void> pumpApp(
    Widget widget, {
    ThemeData? theme,
    ThemeBloc? themeBloc,
  }) {
    return pumpWidget(
      BlocProvider<ThemeBloc>.value(
        value: themeBloc ?? _defaultThemeBloc(),
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: widget,
        ),
      ),
    );
  }
}

ThemeBloc _defaultThemeBloc() {
  final bloc = MockThemeBloc();
  when(() => bloc.state).thenReturn(const ThemeInitial());
  return bloc;
}
