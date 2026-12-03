import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/exceptions.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/features/expenses/data/models/expense_details_model.dart';
import 'package:wheelwise/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense.dart';

import '../../../../helpers/mocks/expenses_mocks.dart';
import '../../expense_test_data.dart';

void main() {
  late MockExpenseRemoteDataSource remote;
  late ExpenseRepositoryImpl repository;
  const newPath = 'u1/2.jpg';

  Failure failureOf(Result<Object?> result) => (result as Err).failure;

  setUpAll(() {
    registerFallbackValue(ExpenseDetailsModel(details));
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    remote = MockExpenseRemoteDataSource();
    repository = ExpenseRepositoryImpl(remote);
    when(
      () => remote.uploadReceipt(
        bytes: any(named: 'bytes'),
        mimeType: any(named: 'mimeType'),
      ),
    ).thenAnswer((_) async => newPath);
    when(() => remote.addExpense(any())).thenAnswer((_) async => serviceModel);
    when(() => remote.updateExpense(any(), any()))
        .thenAnswer((_) async => serviceModel);
    when(() => remote.deleteExpense(any())).thenAnswer((_) async {});
    when(() => remote.deleteReceipt(any())).thenAnswer((_) async {});
    when(() => remote.createReceiptUrl(any()))
        .thenAnswer((_) async => 'https://signed');
    when(() => remote.getExpense('e2')).thenAnswer((_) async => serviceModel);
  });

  const exceptions = <AppException, Failure>{
    ServerException('x'): ServerFailure('x'),
    NetworkException('x'): NetworkFailure('x'),
    AuthenticationException('x'): AuthenticationFailure('x'),
    RateLimitException('x'): RateLimitFailure('x'),
    NotFoundException('x'): NotFoundFailure('x'),
    PermissionException('x'): PermissionFailure('x'),
  };

  test('every call maps exceptions to failures', () async {
    for (final MapEntry(key: exception, value: failure) in exceptions.entries) {
      when(() => remote.getExpenses(vehicleId: 'v1', month: december))
          .thenThrow(exception);
      when(() => remote.getExpense(any())).thenThrow(exception);
      when(() => remote.addExpense(any())).thenThrow(exception);
      when(() => remote.updateExpense(any(), any())).thenThrow(exception);
      when(() => remote.deleteExpense(any())).thenThrow(exception);

      final results = <Result<Object?>>[
        await repository.getExpenses(vehicleId: 'v1', month: december),
        await repository.getExpense('e2'),
        await repository.addExpense(details),
        await repository.updateExpense(original: service, details: details),
        await repository.deleteExpense(service),
      ];

      expect(results.map(failureOf), everyElement(failure));
    }
  });

  test('getExpenses maps models to entities', () async {
    when(() => remote.getExpenses(vehicleId: 'v1', month: december))
        .thenAnswer((_) async => [serviceModel]);

    final result = await repository.getExpenses(
      vehicleId: 'v1',
      month: december,
    );

    expect((result as Success<List<Expense>>).data, [service]);
  });

  group('getExpense', () {
    test('signs the receipt', () async {
      final result = await repository.getExpense('e2');

      expect((result as Success<Expense>).data.receiptUrl, 'https://signed');
    });

    test('still returns the expense when signing fails', () async {
      when(() => remote.createReceiptUrl(any()))
          .thenThrow(const ServerException());

      final result = await repository.getExpense('e2');

      expect((result as Success<Expense>).data, service);
    });
  });

  group('addExpense', () {
    test('without a photo uploads nothing', () async {
      final result = await repository.addExpense(details);

      expect((result as Success<Expense>).data, service);
      verify(() => remote.addExpense(ExpenseDetailsModel(details))).called(1);
      verifyNever(
        () => remote.uploadReceipt(
          bytes: any(named: 'bytes'),
          mimeType: any(named: 'mimeType'),
        ),
      );
    });

    test('uploads first, then inserts the path', () async {
      await repository.addExpense(details, receipt: photo);

      verifyInOrder([
        () =>
            remote.uploadReceipt(bytes: photo.bytes, mimeType: photo.mimeType),
        () => remote.addExpense(
          ExpenseDetailsModel(
            details,
            receiptPath: newPath,
            writeReceiptPath: true,
          ),
        ),
      ]);
    });

    test('deletes the upload when the insert fails', () async {
      when(() => remote.addExpense(any())).thenThrow(const ServerException());

      final result = await repository.addExpense(details, receipt: photo);

      expect(failureOf(result), isA<ServerFailure>());
      verify(() => remote.deleteReceipt(newPath)).called(1);
    });

    test('reports the insert failure when that cleanup fails too', () async {
      when(() => remote.addExpense(any())).thenThrow(const NetworkException());
      when(() => remote.deleteReceipt(any()))
          .thenThrow(const ServerException());

      final result = await repository.addExpense(details, receipt: photo);

      expect(failureOf(result), isA<NetworkFailure>());
    });

    test('does not insert when the upload fails', () async {
      when(
        () => remote.uploadReceipt(
          bytes: any(named: 'bytes'),
          mimeType: any(named: 'mimeType'),
        ),
      ).thenThrow(const NetworkException());

      final result = await repository.addExpense(details, receipt: photo);

      expect(failureOf(result), isA<NetworkFailure>());
      verifyNever(() => remote.addExpense(any()));
    });
  });

  group('updateExpense', () {
    test('keeps the stored photo by default', () async {
      await repository.updateExpense(original: service, details: details);

      verify(() => remote.updateExpense('e2', ExpenseDetailsModel(details)))
          .called(1);
      verifyNever(() => remote.deleteReceipt(any()));
    });

    test('replaces the photo, then deletes the old one', () async {
      await repository.updateExpense(
        original: service,
        details: details,
        newReceipt: photo,
      );

      verifyInOrder([
        () => remote.updateExpense(
          'e2',
          ExpenseDetailsModel(
            details,
            receiptPath: newPath,
            writeReceiptPath: true,
          ),
        ),
        () => remote.deleteReceipt(service.receiptPath!),
      ]);
    });

    test('removes the photo', () async {
      await repository.updateExpense(
        original: service,
        details: details,
        removeReceipt: true,
      );

      verify(
        () => remote.updateExpense(
          'e2',
          ExpenseDetailsModel(details, writeReceiptPath: true),
        ),
      ).called(1);
      verify(() => remote.deleteReceipt(service.receiptPath!)).called(1);
    });

    test('on failure keeps the old photo and drops the new one', () async {
      when(() => remote.updateExpense(any(), any()))
          .thenThrow(const ServerException());

      await repository.updateExpense(
        original: service,
        details: details,
        newReceipt: photo,
      );

      verify(() => remote.deleteReceipt(newPath)).called(1);
      verifyNever(() => remote.deleteReceipt(service.receiptPath!));
    });
  });

  group('deleteExpense', () {
    test('deletes the row, then the photo', () async {
      final result = await repository.deleteExpense(service);

      expect(result, isA<Success<void>>());
      verifyInOrder([
        () => remote.deleteExpense('e2'),
        () => remote.deleteReceipt(service.receiptPath!),
      ]);
    });

    test('succeeds even if the photo cannot be removed', () async {
      when(() => remote.deleteReceipt(any()))
          .thenThrow(const NetworkException());

      expect(await repository.deleteExpense(service), isA<Success<void>>());
    });

    test('without a photo touches no storage', () async {
      await repository.deleteExpense(carWash);

      verifyNever(() => remote.deleteReceipt(any()));
    });
  });
}
