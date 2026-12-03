import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/auth/data/models/auth_user_model.dart';
import 'package:wheelwise/features/auth/domain/entities/auth_user.dart';

void main() {
  final json = jsonDecode(
    File('test/fixtures/auth_user.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  const model = AuthUserModel(
    id: '6f1c2a9e-3b7d-4c55-9a1e-2f4b8d0c7e11',
    email: 'ali@example.com',
  );

  test('fromJson reads id and email from a Supabase user', () {
    expect(AuthUserModel.fromJson(json), model);
  });

  test('fromJson reads a missing email as empty', () {
    expect(
      AuthUserModel.fromJson({'id': 'u1'}),
      const AuthUserModel(id: 'u1', email: ''),
    );
  });

  test('toJson writes id and email', () {
    expect(model.toJson(), {
      'id': '6f1c2a9e-3b7d-4c55-9a1e-2f4b8d0c7e11',
      'email': 'ali@example.com',
    });
  });

  test('toEntity', () {
    expect(
      model.toEntity(),
      const AuthUser(
        id: '6f1c2a9e-3b7d-4c55-9a1e-2f4b8d0c7e11',
        email: 'ali@example.com',
      ),
    );
  });
}
