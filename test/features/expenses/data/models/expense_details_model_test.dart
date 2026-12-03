import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/expenses/data/models/expense_details_model.dart';

import '../../expense_test_data.dart';

void main() {
  final json = jsonDecode(
    File('test/fixtures/expense_details.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('toJson never sends id, user_id or created_at', () {
    expect(ExpenseDetailsModel(details).toJson(), json);
  });

  test('writes the receipt path only when asked, including null', () {
    expect(
      ExpenseDetailsModel(
        details,
        receiptPath: 'u1/2.jpg',
        writeReceiptPath: true,
      ).toJson(),
      {...json, 'receipt_path': 'u1/2.jpg'},
    );
    expect(
      ExpenseDetailsModel(details, writeReceiptPath: true).toJson(),
      containsPair('receipt_path', null),
    );
  });
}
