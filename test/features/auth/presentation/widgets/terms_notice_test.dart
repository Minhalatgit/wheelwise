import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/features/auth/presentation/widgets/terms_notice.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

void main() {
  var terms = 0;
  var privacy = 0;

  setUp(() {
    terms = 0;
    privacy = 0;
  });

  Future<void> pump(WidgetTester tester, ThemeData theme) => tester.pumpWidget(
    MaterialApp(
      theme: theme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: TermsNotice(
          onTermsTap: () => terms++,
          onPrivacyTap: () => privacy++,
        ),
      ),
    ),
  );

  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  final android = TargetPlatformVariant.only(TargetPlatform.android);

  testWidgets('names only Google on Android', (tester) async {
    await pump(tester, AppTheme.light);

    expect(
      find.text(
        'By continuing with Google, you agree to the Terms and Privacy '
        'Policy.',
      ),
      findsOneWidget,
    );
  }, variant: android);

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('reads as one sentence with bold links on iOS ($name)', (
      tester,
    ) async {
      await pump(tester, theme);

      expect(
        find.text(
          'By continuing with Google or Apple, you agree to the Terms and '
          'Privacy Policy.',
        ),
        findsOneWidget,
      );
      final root = tester.widget<RichText>(find.byType(RichText).last).text;
      final bold = <String>[];
      root.visitChildren((span) {
        if (span is TextSpan && span.style?.fontWeight == FontWeight.w700) {
          bold.add(span.text!);
        }
        return true;
      });
      expect(bold, ['Terms', 'Privacy Policy']);
    }, variant: ios);
  }

  testWidgets('tapping each bold link calls only its callback', (tester) async {
    await pump(tester, AppTheme.light);

    await tester.tapOnText(find.textRange.ofSubstring('Terms'));
    expect((terms, privacy), (1, 0));

    await tester.tapOnText(find.textRange.ofSubstring('Privacy Policy'));
    expect((terms, privacy), (1, 1));
  });
}
