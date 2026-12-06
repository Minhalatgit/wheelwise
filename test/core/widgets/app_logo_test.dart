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

  testWidgets('uses the light artwork in the light theme', (tester) async {
    await pump(tester, AppTheme.light);
    expect(assetName(tester), AppLogo.lightAsset);
  });

  testWidgets('uses the dark artwork in the dark theme', (tester) async {
    await pump(tester, AppTheme.dark);
    expect(assetName(tester), AppLogo.darkAsset);
  });

  testWidgets('has a semantic label and the requested size', (tester) async {
    await pump(tester, AppTheme.light);
    expect(find.bySemanticsLabel('Wheelwise logo'), findsOneWidget);
    expect(tester.getSize(find.byType(Image)), const Size(64, 64));
  });
}
