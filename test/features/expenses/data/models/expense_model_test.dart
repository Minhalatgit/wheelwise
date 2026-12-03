import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/expenses/data/models/expense_model.dart';
import 'package:wheelwise/features/expenses/domain/entities/expense_category.dart';

import '../../expense_test_data.dart';

void main() {
  final json = jsonDecode(
    File('test/fixtures/expense.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('fromJson and toEntity read every column', () {
    expect(ExpenseModel.fromJson(json).toEntity(), service);
  });

  test('toEntity carries the signed receipt URL', () {
    expect(
      ExpenseModel.fromJson(json).toEntity(receiptUrl: 'https://x').receiptUrl,
      'https://x',
    );
  });

  test('optional columns may be null', () {
    final model = ExpenseModel.fromJson({
      ...json,
      'amount': 12.5,
      'odometer_km': null,
      'note': null,
      'receipt_path': null,
    });

    expect(model.amount, 12.5);
    expect(model.odometerKm, isNull);
    expect(model.note, isNull);
    expect(model.receiptPath, isNull);
  });

  test('toJson round-trips through fromJson', () {
    final again = ExpenseModel.fromJson(ExpenseModel.fromJson(json).toJson());

    expect(again.toEntity(), service);
    expect(again.toJson()['date'], '2026-12-01');
  });

  test('an unknown category throws', () {
    expect(
      () => ExpenseModel.fromJson({...json, 'category': 'fuel'}),
      throwsFormatException,
    );
  });

  test('every category has its column value', () {
    const values = {
      ExpenseCategory.service: 'service',
      ExpenseCategory.repair: 'repair',
      ExpenseCategory.carWash: 'car_wash',
      ExpenseCategory.parking: 'parking',
      ExpenseCategory.toll: 'toll',
      ExpenseCategory.insurance: 'insurance',
      ExpenseCategory.tyres: 'tyres',
      ExpenseCategory.other: 'other',
    };
    expect(values.keys, ExpenseCategory.values);
    for (final MapEntry(:key, :value) in values.entries) {
      final model = ExpenseModel.fromJson({...json, 'category': value});
      expect(model.category, key);
      expect(model.toJson()['category'], value);
    }
  });
}
