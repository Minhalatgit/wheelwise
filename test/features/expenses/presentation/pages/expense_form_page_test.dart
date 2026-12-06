import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/domain/entities/image_source_type.dart';
import 'package:wheelwise/core/widgets/empty_view.dart';
import 'package:wheelwise/core/widgets/error_view.dart';
import 'package:wheelwise/core/widgets/loading_view.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_category.dart';
import 'package:wheelwise/features/expenses/presentation/bloc/expense_form_bloc.dart';
import 'package:wheelwise/features/expenses/presentation/bloc/expense_form_data.dart';
import 'package:wheelwise/features/expenses/presentation/pages/expense_form_page.dart';

import '../../../../helpers/mocks/expenses_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../expense_test_data.dart';
import 'expense_page_harness.dart';
import '../../../../helpers/keyboard.dart';

void main() {
  late MockExpenseFormBloc bloc;
  late StreamController<ExpenseFormState> states;
  final adding = ExpenseFormData(vehicle: corolla);
  final editing = ExpenseFormData(vehicle: corolla, expense: service);

  setUpAll(() => registerFallbackValue(const ExpenseFormDeleted()));

  setUp(() {
    bloc = MockExpenseFormBloc();
    states = StreamController<ExpenseFormState>.broadcast();
    addTearDown(states.close);
  });

  Future<void> pumpPage(
    WidgetTester tester,
    ExpenseFormState state, {
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(bloc, states.stream, initialState: state);
    await pumpExpensePage(
      tester,
      BlocProvider<ExpenseFormBloc>.value(
        value: bloc,
        child: const ExpenseFormPage(),
      ),
      theme: theme,
    );
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.text('Save expense'));
    await tester.pump();
  }

  for (final (name, theme) in themes) {
    testWidgets('shows loading ($name)', (tester) async {
      await pumpPage(tester, const ExpenseFormLoadInProgress(), theme: theme);

      expect(find.byType(LoadingView), findsOneWidget);
    });

    testWidgets('shows an empty add form ($name)', (tester) async {
      await pumpPage(tester, ExpenseFormReady(adding), theme: theme);

      expect(find.text('Add expense'), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNWidgets(8));
      expect(find.text('Add receipt photo'), findsOneWidget);
      expect(find.byTooltip('Delete'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fills the edit form ($name)', (tester) async {
      await pumpPage(tester, ExpenseFormReady(editing), theme: theme);

      expect(find.text('Edit expense'), findsOneWidget);
      expect(find.text('7,800'), findsOneWidget);
      expect(find.text('45,000'), findsOneWidget);
      expect(find.text('Shell Helix'), findsOneWidget);
      expect(find.text('Dec 1, 2026'), findsOneWidget);
      expect(find.text('Change photo'), findsOneWidget);
      expect(find.byTooltip('Delete'), findsOneWidget);
    });

    testWidgets('shows a load error with retry ($name)', (tester) async {
      await pumpPage(
        tester,
        const ExpenseFormLoadFailure(
          failure: NotFoundFailure(),
          expenseId: 'e2',
        ),
        theme: theme,
      );

      expect(find.byType(ErrorView), findsOneWidget);
      await tester.tap(find.text('Retry'));
      verify(() => bloc.add(const ExpenseFormStarted(expenseId: 'e2')))
          .called(1);
    });
  }

  testWidgets('requires an amount and a category', (tester) async {
    await pumpPage(tester, ExpenseFormReady(adding));

    await tapSave(tester);

    expect(find.text('Enter an amount above 0'), findsOneWidget);
    expect(find.text('Choose a category'), findsOneWidget);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('sends the values', (tester) async {
    await pumpPage(tester, ExpenseFormReady(adding));

    await tester.enterText(field('Amount'), '12.50');
    await tester.enterText(field('Amount'), '12.505');
    await tester.tap(find.text('Toll'));
    await tester.enterText(field('Odometer (optional)'), '5a0000');
    await tester.enterText(field('Note (optional)'), '  M2  ');
    await tapSave(tester);

    final event =
        verify(() => bloc.add(captureAny())).captured.single
            as ExpenseFormSubmitted;
    expect(event.category, ExpenseCategory.toll);
    expect(event.amount, 12.5);
    expect(event.odometerKm, 50000);
    expect(event.note, 'M2');
    final now = DateTime.now();
    expect(event.date, DateTime(now.year, now.month, now.day));
  });

  testWidgets('picks a date', (tester) async {
    await pumpPage(tester, ExpenseFormReady(editing));

    await tester.tap(find.text('Dec 1, 2026'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Dec 1, 2026'), findsOneWidget);
  });

  testWidgets('picks a photo from the chosen source', (tester) async {
    await pumpPage(tester, ExpenseFormReady(adding));

    await tester.tap(find.text('Add receipt photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();

    verify(
      () => bloc.add(const ExpenseFormPhotoPicked(ImageSourceType.gallery)),
    ).called(1);
  });

  testWidgets('previews a picked photo and removes it', (tester) async {
    await pumpPage(tester, ExpenseFormReady(adding.withPhoto(photo)));

    expect(find.byType(Image), findsOneWidget);
    await tester.tap(find.text('Remove photo'));

    verify(() => bloc.add(const ExpenseFormPhotoRemoved())).called(1);
  });

  testWidgets('deletes only after confirming', (tester) async {
    await pumpPage(tester, ExpenseFormReady(editing));

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    verifyNever(() => bloc.add(any()));

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    verify(() => bloc.add(const ExpenseFormDeleted())).called(1);
  });

  testWidgets('shows a spinner while saving and keeps typed values', (
    tester,
  ) async {
    await pumpPage(tester, ExpenseFormReady(adding));
    await tester.enterText(field('Amount'), '321');

    states.add(ExpenseFormSubmitInProgress(adding));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    states.add(ExpenseFormActionFailure(adding, const NetworkFailure()));
    await tester.pump();
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('321'), findsOneWidget);
  });

  testWidgets('shows the odometer rule as a snackbar', (tester) async {
    await pumpPage(tester, ExpenseFormReady(adding));

    states.add(
      ExpenseFormActionFailure(
        adding,
        const ValidationFailure(
          ValidationReason.odometerBelowPrevious,
          limit: 45000,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('45,000'), findsOneWidget);
  });

  for (final (description, state, message) in [
    ('an add', ExpenseFormSubmitSuccess(adding), 'Expense added'),
    ('an edit', ExpenseFormSubmitSuccess(editing), 'Changes saved'),
    ('a delete', ExpenseFormDeleteSuccess(editing), 'Expense deleted'),
  ]) {
    testWidgets('closes with a snackbar after $description', (tester) async {
      await pumpPage(tester, ExpenseFormReady(editing));

      states.add(state);
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(find.byType(ExpenseFormPage), findsNothing);
    });
  }

  testWidgets('asks for a first vehicle, then reopens', (tester) async {
    await pumpPage(tester, const ExpenseFormNoVehicle());

    expect(find.byType(EmptyView), findsOneWidget);
    await tester.tap(find.text('Add vehicle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(vehiclePageText));
    await tester.pumpAndSettle();

    verify(() => bloc.add(const ExpenseFormStarted())).called(1);
  });

  testWidgets('keyboard "Next" walks the fields, "Done" closes it', (
    tester,
  ) async {
    await pumpPage(tester, ExpenseFormReady(adding));

    for (final (from, to) in [
      ('Amount', 'Odometer (optional)'),
      ('Odometer (optional)', 'Note (optional)'),
    ]) {
      await pressKeyboardAction(tester, field(from), TextInputAction.next);
      expect(hasFocus(tester, field(to)), isTrue, reason: '$from -> $to');
    }
    await pressKeyboardAction(
      tester,
      field('Note (optional)'),
      TextInputAction.done,
    );

    expect(tester.testTextInput.isVisible, isFalse);
  });
}
