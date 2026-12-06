import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/widgets/app_logo.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

void main() {
  Future<void> pump(WidgetTester tester, ThemeData theme) => tester.pumpWidget(
    MaterialApp(
      theme: theme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: AppLogo(size: 64)),
    ),
  );

  String assetName(WidgetTester tester) {
    final image = tester.widget<Image>(find.byType(Image));
    return (image.image as AssetImage).assetName;
  }

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('uses the same artwork as the app icon ($name)', (
      tester,
    ) async {
      await pump(tester, theme);
      expect(assetName(tester), AppLogo.asset);
    });
  }

  testWidgets('has a semantic label and the requested size', (tester) async {
    await pump(tester, AppTheme.light);
    expect(find.bySemanticsLabel('Wheelwise logo'), findsOneWidget);
    expect(tester.getSize(find.byType(Image)), const Size(64, 64));
  });
}
