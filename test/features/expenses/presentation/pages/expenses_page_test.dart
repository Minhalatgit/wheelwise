import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/widgets/empty_view.dart';
import 'package:wheelwise/core/widgets/error_view.dart';
import 'package:wheelwise/core/widgets/loading_view.dart';
import 'package:wheelwise/core/widgets/month_switcher.dart';
import 'package:wheelwise/features/expenses/presentation/bloc/expenses_bloc.dart';
import 'package:wheelwise/features/expenses/presentation/pages/expenses_page.dart';

import '../../../../helpers/mocks/expenses_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../expense_test_data.dart';
import 'expense_page_harness.dart';

void main() {
  late MockExpensesBloc bloc;
  final loaded = ExpensesLoadSuccess(corolla, [corolla], summary);

  setUp(() => bloc = MockExpensesBloc());

  Future<void> pumpPage(
    WidgetTester tester,
    ExpensesState state, {
    ThemeData? theme,
  }) async {
    when(() => bloc.state).thenReturn(state);
    await pumpExpensePage(
      tester,
      BlocProvider<ExpensesBloc>.value(
        value: bloc,
        child: const ExpensesPage(),
      ),
      theme: theme,
    );
  }

  for (final (name, theme) in themes) {
    testWidgets('shows loading with the month ($name)', (tester) async {
      await pumpPage(tester, ExpensesLoadInProgress(december), theme: theme);

      expect(find.byType(LoadingView), findsOneWidget);
      expect(find.text('Dec 2026'), findsOneWidget);
      expect(find.byTooltip('Add expense'), findsNothing);
    });

    testWidgets('shows total, breakdown and entries ($name)', (tester) async {
      await pumpPage(tester, loaded, theme: theme);

      expect(find.text('Expenses this month (excl. fuel)'), findsOneWidget);
      expect(find.text('Rs 8,600'), findsOneWidget);
      expect(find.text('Service & repair'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
      expect(find.text('Service · Shell Helix'), findsOneWidget);
      expect(find.text('Dec 2, 2026 · Car wash'), findsOneWidget);
      expect(find.byIcon(Icons.attach_file_rounded), findsOneWidget);
      expect(find.byType(Chip), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows the error with retry ($name)', (tester) async {
      await pumpPage(
        tester,
        ExpensesLoadFailure(december, const NetworkFailure()),
        theme: theme,
      );

      expect(find.byType(ErrorView), findsOneWidget);
      await tester.tap(find.text('Retry'));
      verify(() => bloc.add(const ExpensesRequested())).called(1);
    });

    testWidgets('shows an empty month ($name)', (tester) async {
      await pumpPage(
        tester,
        ExpensesLoadSuccess(corolla, [corolla], emptySummary),
        theme: theme,
      );

      expect(find.byType(EmptyView), findsOneWidget);
      expect(find.text('No expenses in Dec 2026.'), findsOneWidget);
    });

    testWidgets('asks for a first vehicle ($name)', (tester) async {
      await pumpPage(tester, ExpensesNoVehicle(december), theme: theme);

      expect(find.byType(MonthSwitcher), findsNothing);
      await tester.tap(find.text('Add vehicle'));
      await tester.pumpAndSettle();
      expect(find.text(vehiclePageText), findsOneWidget);
    });
  }

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await pumpPage(tester, loaded);

    expect(tester.takeException(), isNull);
  });

  testWidgets('the month switcher changes the month', (tester) async {
    await pumpPage(tester, loaded);

    await tester.tap(find.byTooltip('Previous month'));

    verify(() => bloc.add(ExpensesMonthChanged(DateTime(2026, 11)))).called(1);
  });

  testWidgets('adding and returning refreshes', (tester) async {
    await pumpPage(tester, loaded);

    await tester.tap(find.byTooltip('Add expense'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(addPageText));
    await tester.pumpAndSettle();

    verify(() => bloc.add(const ExpensesRefreshed())).called(1);
  });

  testWidgets('the empty month action opens the form', (tester) async {
    await pumpPage(
      tester,
      ExpensesLoadSuccess(corolla, [corolla], emptySummary),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Add expense'));
    await tester.pumpAndSettle();

    expect(find.text(addPageText), findsOneWidget);
  });

  testWidgets('tapping an entry edits it', (tester) async {
    await pumpPage(tester, loaded);

    await tester.tap(find.text('Service · Shell Helix'));
    await tester.pumpAndSettle();

    expect(find.text('$editPageText e2'), findsOneWidget);
  });

  testWidgets('pull to refresh reloads', (tester) async {
    await pumpPage(tester, loaded);

    await tester.fling(find.text('Entries'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(() => bloc.add(const ExpensesRefreshed())).called(1);
  });

  testWidgets('a failed refresh shows a snackbar over the data', (
    tester,
  ) async {
    whenListen(
      bloc,
      Stream<ExpensesState>.value(
        ExpensesRefreshFailure(
          corolla,
          [corolla],
          summary,
          const NetworkFailure(),
        ),
      ),
      initialState: loaded,
    );
    await pumpExpensePage(
      tester,
      BlocProvider<ExpensesBloc>.value(
        value: bloc,
        child: const ExpensesPage(),
      ),
    );

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Rs 8,600'), findsOneWidget);
  });
}
