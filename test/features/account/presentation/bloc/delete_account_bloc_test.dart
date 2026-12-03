import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/account/presentation/bloc/delete_account_bloc.dart';

import '../../../../helpers/mocks/account_mocks.dart';

void main() {
  late MockDeleteAccount deleteAccount;

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() => deleteAccount = MockDeleteAccount());

  DeleteAccountBloc buildBloc() =>
      DeleteAccountBloc(deleteAccount: deleteAccount);

  test('initial state is DeleteAccountInitial', () {
    expect(buildBloc().state, const DeleteAccountInitial());
  });

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    'deletes the account',
    setUp: () =>
        when(() => deleteAccount(any()))
            .thenAnswer((_) async => const Success(null)),
    build: buildBloc,
    act: (bloc) => bloc.add(const DeleteAccountSubmitted()),
    expect: () => const [
      DeleteAccountSubmitInProgress(),
      DeleteAccountSubmitSuccess(),
    ],
    verify: (_) => verify(() => deleteAccount(const NoParams())).called(1),
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    'emits the failure',
    setUp: () =>
        when(() => deleteAccount(any()))
            .thenAnswer((_) async => const Err(NetworkFailure())),
    build: buildBloc,
    act: (bloc) => bloc.add(const DeleteAccountSubmitted()),
    expect: () => const [
      DeleteAccountSubmitInProgress(),
      DeleteAccountSubmitFailure(NetworkFailure()),
    ],
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    'can retry after a failure',
    setUp: () =>
        when(() => deleteAccount(any()))
            .thenAnswer((_) async => const Success(null)),
    build: buildBloc,
    seed: () => const DeleteAccountSubmitFailure(ServerFailure()),
    act: (bloc) => bloc.add(const DeleteAccountSubmitted()),
    expect: () => const [
      DeleteAccountSubmitInProgress(),
      DeleteAccountSubmitSuccess(),
    ],
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    'ignores double taps',
    setUp: () => when(() => deleteAccount(any())).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      return const Success(null);
    }),
    build: buildBloc,
    act: (bloc) => bloc
      ..add(const DeleteAccountSubmitted())
      ..add(const DeleteAccountSubmitted()),
    wait: const Duration(milliseconds: 50),
    expect: () => const [
      DeleteAccountSubmitInProgress(),
      DeleteAccountSubmitSuccess(),
    ],
    verify: (_) => verify(() => deleteAccount(any())).called(1),
  );

  blocTest<DeleteAccountBloc, DeleteAccountState>(
    'is ignored after the account is deleted',
    build: buildBloc,
    seed: () => const DeleteAccountSubmitSuccess(),
    act: (bloc) => bloc.add(const DeleteAccountSubmitted()),
    expect: () => const <DeleteAccountState>[],
    verify: (_) => verifyNever(() => deleteAccount(any())),
  );
}
