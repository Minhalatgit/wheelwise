import 'package:flutter_test/flutter_test.dart';
import 'package:wheelwise/features/profile/data/models/profile_update_model.dart';

void main() {
  test('leaves avatar_path out unless the photo changes', () {
    expect(
      const ProfileUpdateModel(
        fullName: 'Ali',
        phone: '0300',
        city: 'Lahore',
      ).toJson(),
      {'full_name': 'Ali', 'phone': '0300', 'city': 'Lahore'},
    );
  });

  test('writes a new avatar path', () {
    expect(
      const ProfileUpdateModel(
        fullName: 'Ali',
        avatarPath: 'u1/avatar.jpg',
        updatesAvatar: true,
      ).toJson(),
      {
        'full_name': 'Ali',
        'phone': null,
        'city': null,
        'avatar_path': 'u1/avatar.jpg',
      },
    );
  });

  test('clears the avatar path when removing the photo', () {
    expect(
      const ProfileUpdateModel(fullName: 'Ali', updatesAvatar: true).toJson(),
      {'full_name': 'Ali', 'phone': null, 'city': null, 'avatar_path': null},
    );
  });
}
