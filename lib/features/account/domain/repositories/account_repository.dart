import '../../../../core/result/result.dart';

abstract interface class AccountRepository {
  /// Permanently deletes the signed-in user's account: their files, their
  /// data and the auth user. On success the user is signed out on this
  /// device.
  Future<Result<void>> deleteAccount();
}
