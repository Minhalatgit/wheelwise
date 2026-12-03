import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/help/data/models/faq_model.dart';
import 'package:wheelwise/features/help/domain/entities/faq.dart';

void main() {
  final json = jsonDecode(
    File('test/fixtures/faq.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('fromJson reads every column', () {
    final model = FaqModel.fromJson(json);

    expect(model.id, '3f0e4a52-8c1b-4d8e-9a3f-1b2c3d4e5f60');
    expect(model.question, 'How do I add a vehicle?');
    expect(model.answer, 'Open the Garage tab and tap Add vehicle.');
    expect(model.sortOrder, 10);
  });

  test('toJson round-trips the fixture', () {
    expect(FaqModel.fromJson(json).toJson(), json);
  });

  test('toEntity keeps the id, question and answer', () {
    expect(
      FaqModel.fromJson(json).toEntity(),
      const Faq(
        id: '3f0e4a52-8c1b-4d8e-9a3f-1b2c3d4e5f60',
        question: 'How do I add a vehicle?',
        answer: 'Open the Garage tab and tap Add vehicle.',
      ),
    );
  });
}
