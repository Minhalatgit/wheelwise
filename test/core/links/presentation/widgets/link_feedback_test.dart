import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wheelwise/app/theme/app_theme.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/links/presentation/bloc/link_bloc.dart';
import 'package:wheelwise/core/links/presentation/widgets/link_feedback.dart';
import 'package:wheelwise/l10n/gen/app_localizations.dart';

import '../../../../helpers/mocks/link_mocks.dart';

void main() {
  for (final (state, message) in <(LinkState, String)>[
    (const LinkUnavailable(), 'Coming soon'),
    (
      const LinkOpenFailure(NotFoundFailure()),
      "Couldn't open that. Check that you have a browser or email app.",
    ),
  ]) {
    testWidgets('shows "$message"', (tester) async {
      final bloc = MockLinkBloc();
      final key = GlobalKey<ScaffoldMessengerState>();
      whenListen(bloc, Stream.value(state), initialState: const LinkIdle());

      await tester.pumpWidget(
        BlocProvider<LinkBloc>.value(
          value: bloc,
          child: LinkFeedback(
            messengerKey: key,
            child: MaterialApp(
              theme: AppTheme.light,
              scaffoldMessengerKey: key,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text(message), findsOneWidget);
    });
  }
}
