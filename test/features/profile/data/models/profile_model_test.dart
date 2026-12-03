import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/profile/data/models/profile_model.dart';
import 'package:wheelwise/features/profile/domain/entities/profile.dart';

void main() {
  final json = jsonDecode(
    File('test/fixtures/profile.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  const id = '11111111-2222-3333-4444-555555555555';
  const email = 'ali.khan@example.com';

  test('fromJson reads the columns and takes the email separately', () {
    final model = ProfileModel.fromJson(json, email: email);

    expect(model.id, id);
    expect(model.email, email);
    expect(model.fullName, 'Ali Khan');
    expect(model.phone, '0300 1234567');
    expect(model.city, 'Karachi');
    expect(model.avatarPath, '$id/avatar.jpg');
  });

  test('fromJson accepts empty optional columns', () {
    final model = ProfileModel.fromJson({
      ...json,
      'full_name': null,
      'phone': null,
      'city': null,
      'avatar_path': null,
    }, email: email);

    expect(model.fullName, '');
    expect(model.phone, isNull);
    expect(model.city, isNull);
    expect(model.avatarPath, isNull);
  });

  test('toJson writes the table columns, without the email', () {
    expect(ProfileModel.fromJson(json, email: email).toJson(), {
      'id': id,
      'full_name': 'Ali Khan',
      'phone': '0300 1234567',
      'city': 'Karachi',
      'avatar_path': '$id/avatar.jpg',
    });
  });

  test('toEntity copies every value and the signed URL', () {
    expect(
      ProfileModel.fromJson(
        json,
        email: email,
      ).toEntity(avatarUrl: 'https://signed'),
      const Profile(
        id: id,
        email: email,
        fullName: 'Ali Khan',
        phone: '0300 1234567',
        city: 'Karachi',
        avatarPath: '$id/avatar.jpg',
        avatarUrl: 'https://signed',
      ),
    );
  });

  test('toEntity without a URL has none', () {
    expect(
      ProfileModel.fromJson(json, email: email).toEntity().avatarUrl,
      isNull,
    );
  });
}
