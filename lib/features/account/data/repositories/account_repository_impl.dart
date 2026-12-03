import '../../../../core/error/repository_guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/repositories/account_repository.dart';
import '../datasources/account_remote_data_source.dart';

final class AccountRepositoryImpl implements AccountRepository {
  const AccountRepositoryImpl(this._remote);

  final AccountRemoteDataSource _remote;

  @override
  Future<Result<void>> deleteAccount() => guardResult(_remote.deleteAccount);
}
