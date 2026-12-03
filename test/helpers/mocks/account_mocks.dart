import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/account/data/datasources/account_remote_data_source.dart';
import 'package:wheelwise/features/account/domain/repositories/account_repository.dart';
import 'package:wheelwise/features/account/domain/usecases/delete_account.dart';
import 'package:wheelwise/features/account/presentation/bloc/delete_account_bloc.dart';

class MockAccountRemoteDataSource extends Mock
    implements AccountRemoteDataSource {}

class MockAccountRepository extends Mock implements AccountRepository {}

class MockDeleteAccount extends Mock implements DeleteAccount {}

class MockDeleteAccountBloc
    extends MockBloc<DeleteAccountEvent, DeleteAccountState>
    implements DeleteAccountBloc {}
