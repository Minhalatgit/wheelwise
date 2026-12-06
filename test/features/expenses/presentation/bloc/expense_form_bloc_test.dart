import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/watch_vehicle_selection.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/media/domain/entities/image_source_type.dart';
import 'package:wheelwise/core/media/domain/usecases/pick_image.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_category.dart';
import 'package:wheelwise/features/expenses/domain/usecases/add_expense.dart';
import 'package:wheelwise/features/expenses/domain/usecases/delete_expense.dart';
import 'package:wheelwise/features/expenses/domain/usecases/get_expense.dart';
import 'package:wheelwise/features/expenses/domain/usecases/update_expense.dart';
import 'package:wheelwise/features/expenses/presentation/bloc/expense_form_bloc.dart';
import 'package:wheelwise/features/expenses/presentation/bloc/expense_form_data.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/get_vehicle.dart';

import '../../../../helpers/mocks.dart';
import '../../../../helpers/mocks/expenses_mocks.dart';
import '../../../../helpers/mocks/vehicles_mocks.dart';
import '../../../vehicles/vehicle_test_data.dart';
import '../../expense_test_data.dart';

void main() {
  late MockWatchVehicleSelection watch;
  late MockGetVehicle getVehicle;
  late MockGetExpense getExpense;
  late MockAddExpense add;
  late MockUpdateExpense update;
  late MockDeleteExpense delete;
  late MockPickImage pick;

  final adding = ExpenseFormData(vehicle: corolla, vehicles: [corolla]);
  final editing = ExpenseFormData(vehicle: corolla, expense: service);
  final submitted = ExpenseFormSubmitted(
    category: ExpenseCategory.parking,
    amount: 150,
    date: DateTime(2026, 12, 1),
  );

  setUpAll(() {
    registerFallbackValue(const WatchVehicleSelectionParams());
    registerFallbackValue(const GetVehicleParams(''));
    registerFallbackValue(const GetExpenseParams(''));
    registerFallbackValue(AddExpenseParams(details: details));
    registerFallbackValue(
      UpdateExpenseParams(original: service, details: details),
    );
    registerFallbackValue(DeleteExpenseParams(service));
    registerFallbackValue(const PickImageParams(ImageSourceType.camera));
  });

  setUp(() {
    watch = MockWatchVehicleSelection();
    getVehicle = MockGetVehicle();
    getExpense = MockGetExpense();
    add = MockAddExpense();
    update = MockUpdateExpense();
    delete = MockDeleteExpense();
    pick = MockPickImage();
    when(() => watch(any()))
        .thenAnswer((_) => Stream.value(Success(selectionOf(corolla))));
    when(() => getVehicle(any())).thenAnswer((_) async => Success(corolla));
    when(() => getExpense(any())).thenAnswer((_) async => Success(service));
    when(() => add(any())).thenAnswer((_) async => Success(carWash));
    when(() => update(any())).thenAnswer((_) async => Success(service));
    when(() => delete(any())).thenAnswer((_) async => const Success(null));
    when(() => pick(any())).thenAnswer((_) async => Success(photo));
  });

  ExpenseFormBloc build() => ExpenseFormBloc(
    watchVehicleSelection: watch,
    getVehicle: getVehicle,
    getExpense: getExpense,
    addExpense: add,
    updateExpense: update,
    deleteExpense: delete,
    pickImage: pick,
  );

  group('started', () {
    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'adds to the default vehicle',
      build: build,
      act: (bloc) => bloc.add(const ExpenseFormStarted()),
      expect: () => [
        const ExpenseFormLoadInProgress(),
        ExpenseFormReady(adding),
      ],
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'can open for another vehicle, and Retry keeps it',
      setUp: () =>
          when(() => watch(WatchVehicleSelectionParams(vehicleId: honda.id)))
              .thenAnswer(
                (_) => Stream.value(
                  Success(selectionOf(honda, vehicles: [corolla, honda])),
                ),
              ),
      build: build,
      act: (bloc) async {
        bloc.add(ExpenseFormStarted(vehicleId: honda.id));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const ExpenseFormStarted());
      },
      expect: () {
        final onHonda = ExpenseFormReady(
          ExpenseFormData(vehicle: honda, vehicles: [corolla, honda]),
        );
        return [
          const ExpenseFormLoadInProgress(),
          onHonda,
          const ExpenseFormLoadInProgress(),
          onHonda,
        ];
      },
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'reports no vehicle',
      setUp: () =>
          when(() => watch(any()))
              .thenAnswer((_) => Stream.value(Success(selectionOf(null)))),
      build: build,
      act: (bloc) => bloc.add(const ExpenseFormStarted()),
      skip: 1,
      expect: () => [const ExpenseFormNoVehicle()],
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'reports a vehicle failure',
      setUp: () =>
          when(() => watch(any()))
              .thenAnswer((_) => Stream.value(const Err(NetworkFailure()))),
      build: build,
      act: (bloc) => bloc.add(const ExpenseFormStarted()),
      skip: 1,
      expect: () => [const ExpenseFormLoadFailure(failure: NetworkFailure())],
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'loads an expense and its own vehicle',
      build: build,
      act: (bloc) => bloc.add(const ExpenseFormStarted(expenseId: 'e2')),
      expect: () => [
        const ExpenseFormLoadInProgress(),
        ExpenseFormReady(editing),
      ],
      verify: (_) {
        verify(() => getExpense(const GetExpenseParams('e2'))).called(1);
        verify(() => getVehicle(GetVehicleParams(service.vehicleId))).called(1);
      },
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'reports a missing expense',
      setUp: () =>
          when(() => getExpense(any()))
              .thenAnswer((_) async => const Err(NotFoundFailure())),
      build: build,
      act: (bloc) => bloc.add(const ExpenseFormStarted(expenseId: 'e2')),
      skip: 1,
      expect: () => [
        const ExpenseFormLoadFailure(
          failure: NotFoundFailure(),
          expenseId: 'e2',
        ),
      ],
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'reports a failure to load its vehicle',
      setUp: () =>
          when(() => getVehicle(any()))
              .thenAnswer((_) async => const Err(ServerFailure())),
      build: build,
      act: (bloc) => bloc.add(const ExpenseFormStarted(expenseId: 'e2')),
      skip: 1,
      expect: () => [
        const ExpenseFormLoadFailure(failure: ServerFailure(), expenseId: 'e2'),
      ],
    );
  });

  group('photo', () {
    const picked = ExpenseFormPhotoPicked(ImageSourceType.gallery);

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'holds the picked photo',
      build: build,
      seed: () => ExpenseFormReady(adding),
      act: (bloc) => bloc.add(picked),
      expect: () => [ExpenseFormReady(adding.withPhoto(photo))],
      verify: (_) =>
          verify(() => pick(const PickImageParams(ImageSourceType.gallery)))
              .called(1),
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'ignores a cancelled pick',
      setUp: () =>
          when(() => pick(any())).thenAnswer((_) async => const Success(null)),
      build: build,
      seed: () => ExpenseFormReady(adding),
      act: (bloc) => bloc.add(picked),
      expect: () => <ExpenseFormState>[],
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'reports denied access each time',
      setUp: () =>
          when(() => pick(any()))
              .thenAnswer((_) async => const Err(PermissionFailure())),
      build: build,
      seed: () => ExpenseFormReady(adding),
      act: (bloc) async {
        bloc.add(picked);
        await pumpEventQueue();
        bloc.add(picked);
      },
      expect: () => [
        ExpenseFormActionFailure(adding, const PermissionFailure()),
        ExpenseFormReady(adding),
        ExpenseFormActionFailure(adding, const PermissionFailure()),
      ],
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'removes the stored photo',
      build: build,
      seed: () => ExpenseFormReady(editing),
      act: (bloc) => bloc.add(const ExpenseFormPhotoRemoved()),
      expect: () => [
        ExpenseFormReady(
          ExpenseFormData(
            vehicle: corolla,
            expense: service,
            receiptRemoved: true,
          ),
        ),
      ],
    );

    test('removing a new pick brings back the stored photo', () {
      final data = editing.withPhoto(photo).withoutPhoto();

      expect(data, editing);
      expect(data.showsStoredReceipt, isTrue);
    });
  });

  group('vehicle selected', () {
    final both = ExpenseFormData(vehicle: corolla, vehicles: [corolla, honda]);

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'switches a new expense to the picked vehicle, keeping the photo',
      build: build,
      seed: () => ExpenseFormReady(both.withPhoto(photo)),
      act: (bloc) => bloc.add(ExpenseFormVehicleSelected(honda)),
      expect: () => [
        ExpenseFormReady(both.withPhoto(photo).withVehicle(honda)),
      ],
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'ignores a vehicle that is not in the list',
      build: build,
      seed: () => ExpenseFormReady(adding),
      act: (bloc) => bloc.add(ExpenseFormVehicleSelected(honda)),
      expect: () => const <ExpenseFormState>[],
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'keeps the vehicle of an edited expense',
      build: build,
      seed: () => ExpenseFormReady(
        ExpenseFormData(
          vehicle: corolla,
          vehicles: [corolla, honda],
          expense: service,
        ),
      ),
      act: (bloc) => bloc.add(ExpenseFormVehicleSelected(honda)),
      expect: () => const <ExpenseFormState>[],
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'saves the expense for the picked vehicle',
      build: build,
      seed: () => ExpenseFormReady(both),
      act: (bloc) async {
        bloc.add(ExpenseFormVehicleSelected(honda));
        await Future<void>.delayed(Duration.zero);
        bloc.add(submitted);
      },
      verify: (_) {
        final params =
            verify(() => add(captureAny())).captured.single as AddExpenseParams;
        expect(params.details.vehicleId, honda.id);
      },
    );
  });

  group('submitted', () {
    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'adds with the picked photo',
      build: build,
      seed: () => ExpenseFormReady(adding.withPhoto(photo)),
      act: (bloc) => bloc.add(submitted),
      expect: () => [
        ExpenseFormSubmitInProgress(adding.withPhoto(photo)),
        ExpenseFormSubmitSuccess(adding.withPhoto(photo)),
      ],
      verify: (_) {
        final params =
            verify(() => add(captureAny())).captured.single as AddExpenseParams;
        expect(params.receipt, photo);
        expect(params.details.vehicleId, corolla.id);
        expect(params.details.amount, 150);
        expect(params.details.category, ExpenseCategory.parking);
        expect(params.details.date, DateTime(2026, 12, 1));
        verifyZeroInteractions(update);
      },
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'updates the edited expense',
      build: build,
      seed: () => ExpenseFormReady(editing.withoutPhoto()),
      act: (bloc) => bloc.add(submitted),
      expect: () => [
        ExpenseFormSubmitInProgress(editing.withoutPhoto()),
        ExpenseFormSubmitSuccess(editing.withoutPhoto()),
      ],
      verify: (_) {
        final params =
            verify(() => update(captureAny())).captured.single
                as UpdateExpenseParams;
        expect(params.original, service);
        expect(params.removeReceipt, isTrue);
        expect(params.newReceipt, isNull);
        verifyZeroInteractions(add);
      },
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'reports a failed save and keeps the data',
      setUp: () =>
          when(() => add(any()))
              .thenAnswer((_) async => const Err(NetworkFailure())),
      build: build,
      seed: () => ExpenseFormReady(adding),
      act: (bloc) => bloc.add(submitted),
      expect: () => [
        ExpenseFormSubmitInProgress(adding),
        ExpenseFormActionFailure(adding, const NetworkFailure()),
      ],
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'is ignored after a success',
      build: build,
      seed: () => ExpenseFormSubmitSuccess(adding),
      act: (bloc) => bloc.add(submitted),
      expect: () => <ExpenseFormState>[],
    );
  });

  group('deleted', () {
    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'deletes the expense',
      build: build,
      seed: () => ExpenseFormReady(editing),
      act: (bloc) => bloc.add(const ExpenseFormDeleted()),
      expect: () => [
        ExpenseFormSubmitInProgress(editing),
        ExpenseFormDeleteSuccess(editing),
      ],
      verify: (_) =>
          verify(() => delete(DeleteExpenseParams(service))).called(1),
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'reports a failed delete',
      setUp: () =>
          when(() => delete(any()))
              .thenAnswer((_) async => const Err(ServerFailure())),
      build: build,
      seed: () => ExpenseFormReady(editing),
      act: (bloc) => bloc.add(const ExpenseFormDeleted()),
      skip: 1,
      expect: () => [ExpenseFormActionFailure(editing, const ServerFailure())],
    );

    blocTest<ExpenseFormBloc, ExpenseFormState>(
      'does nothing while adding',
      build: build,
      seed: () => ExpenseFormReady(adding),
      act: (bloc) => bloc.add(const ExpenseFormDeleted()),
      expect: () => <ExpenseFormState>[],
    );
  });
}
