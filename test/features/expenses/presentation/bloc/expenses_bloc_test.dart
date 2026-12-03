import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_month_summary.dart';
import 'package:wheelwise/features/expenses/domain/usecases/get_expense_month.dart';
import 'package:wheelwise/features/expenses/presentation/bloc/expenses_bloc.dart';
import 'package:wheelwise/features/vehicles/domain/entities/vehicle.dart';

import '../../../../helpers/mocks/expenses_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../expense_test_data.dart';

void main() {
  late MockWatchDefaultVehicle watch;
  late MockGetExpenseMonth getMonth;

  final november = DateTime(2026, 11);
  final novemberSummary = ExpenseMonthSummary.fromEntries(november, const []);
  final params = GetExpenseMonthParams(vehicleId: corolla.id, month: december);

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(params);
  });

  setUp(() {
    watch = MockWatchDefaultVehicle();
    getMonth = MockGetExpenseMonth();
    stubVehicle(watch, Success(corolla));
    when(() => getMonth(any())).thenAnswer((invocation) async {
      final p = invocation.positionalArguments.single as GetExpenseMonthParams;
      return Success(p.month == december ? summary : novemberSummary);
    });
  });

  ExpensesBloc build() => ExpensesBloc(
    watchDefaultVehicle: watch,
    getExpenseMonth: getMonth,
    now: () => today,
  );

  test('starts at the current month', () {
    expect(build().state, ExpensesInitial(december));
  });

  blocTest<ExpensesBloc, ExpensesState>(
    'loads the default vehicle and its month',
    build: build,
    act: (bloc) => bloc.add(const ExpensesRequested()),
    expect: () => [
      ExpensesLoadInProgress(december),
      ExpensesLoadInProgress(december, vehicle: corolla),
      ExpensesLoadSuccess(corolla, summary),
    ],
    verify: (_) => verify(() => getMonth(params)).called(1),
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'without vehicles says so',
    setUp: () => stubVehicle(watch, const Success(null)),
    build: build,
    act: (bloc) => bloc.add(const ExpensesRequested()),
    expect: () => [
      ExpensesLoadInProgress(december),
      ExpensesNoVehicle(december),
    ],
    verify: (_) => verifyNever(() => getMonth(any())),
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'a vehicle stream failure fails the load',
    setUp: () => stubVehicle(watch, const Err(NetworkFailure())),
    build: build,
    act: (bloc) => bloc.add(const ExpensesRequested()),
    expect: () => [
      ExpensesLoadInProgress(december),
      ExpensesLoadFailure(december, const NetworkFailure()),
    ],
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'a month load failure offers retry',
    setUp: () =>
        when(() => getMonth(any()))
            .thenAnswer((_) async => const Err(ServerFailure())),
    build: build,
    act: (bloc) => bloc.add(const ExpensesRequested()),
    skip: 2,
    expect: () => [
      ExpensesLoadFailure(december, const ServerFailure(), vehicle: corolla),
    ],
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'changing month loads that month',
    build: build,
    act: (bloc) async {
      bloc.add(const ExpensesRequested());
      await pumpEventQueue();
      bloc.add(ExpensesMonthChanged(DateTime(2026, 11, 20)));
    },
    skip: 3,
    expect: () => [
      ExpensesLoadInProgress(november, vehicle: corolla),
      ExpensesLoadSuccess(corolla, novemberSummary),
    ],
  );

  final late = Completer<Result<ExpenseMonthSummary>>();
  blocTest<ExpensesBloc, ExpensesState>(
    'a slow earlier month never overwrites the newest one',
    setUp: () => when(() => getMonth(any())).thenAnswer((invocation) {
      final p = invocation.positionalArguments.single as GetExpenseMonthParams;
      return p.month == december
          ? late.future
          : Future.value(Success(novemberSummary));
    }),
    build: build,
    act: (bloc) async {
      bloc.add(const ExpensesRequested());
      await pumpEventQueue();
      bloc.add(ExpensesMonthChanged(november));
      await pumpEventQueue();
      late.complete(Success(summary));
    },
    skip: 2,
    expect: () => [
      ExpensesLoadInProgress(november, vehicle: corolla),
      ExpensesLoadSuccess(corolla, novemberSummary),
    ],
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'a new default vehicle reloads for it',
    setUp: () => when(() => watch(any())).thenAnswer(
      (_) => Stream.fromIterable([Success(corolla), Success(honda)]),
    ),
    build: build,
    act: (bloc) => bloc.add(const ExpensesRequested()),
    skip: 1,
    verify: (bloc) {
      expect(bloc.state, ExpensesLoadSuccess(honda, summary));
    },
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'refresh keeps the data on screen',
    setUp: () =>
        when(() => getMonth(any()))
            .thenAnswer((_) async => Success(emptySummary)),
    build: build,
    act: (bloc) async {
      bloc.add(const ExpensesRequested());
      await pumpEventQueue();
      when(() => getMonth(any())).thenAnswer((_) async => Success(summary));
      bloc.add(const ExpensesRefreshed());
    },
    skip: 3,
    expect: () => [ExpensesLoadSuccess(corolla, summary)],
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'a failed refresh keeps the data and reports it',
    build: build,
    act: (bloc) async {
      bloc.add(const ExpensesRequested());
      await pumpEventQueue();
      when(() => getMonth(any()))
          .thenAnswer((_) async => const Err(NetworkFailure()));
      bloc.add(const ExpensesRefreshed());
    },
    skip: 3,
    expect: () => [
      ExpensesRefreshFailure(corolla, summary, const NetworkFailure()),
    ],
  );

  final vehicles = StreamController<Result<Vehicle?>>();
  blocTest<ExpensesBloc, ExpensesState>(
    'a later stream failure keeps the data',
    setUp: () => when(() => watch(any())).thenAnswer((_) => vehicles.stream),
    build: build,
    act: (bloc) async {
      bloc.add(const ExpensesRequested());
      vehicles.add(Success(corolla));
      await pumpEventQueue();
      vehicles.add(const Err(NetworkFailure()));
    },
    skip: 3,
    expect: () => [
      ExpensesRefreshFailure(corolla, summary, const NetworkFailure()),
    ],
  );
}

void stubVehicle(MockWatchDefaultVehicle watch, Result<Vehicle?> result) {
  when(() => watch(any())).thenAnswer((_) => Stream.value(result));
}
