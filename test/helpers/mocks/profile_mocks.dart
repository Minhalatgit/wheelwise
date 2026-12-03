import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:wheelwise/features/profile/domain/repositories/profile_repository.dart';
import 'package:wheelwise/features/profile/domain/usecases/get_profile.dart';
import 'package:wheelwise/features/profile/domain/usecases/update_profile.dart';
import 'package:wheelwise/features/profile/presentation/bloc/edit_profile_bloc.dart';
import 'package:wheelwise/features/profile/presentation/bloc/profile_bloc.dart';

class MockProfileRemoteDataSource extends Mock
    implements ProfileRemoteDataSource {}

class MockProfileRepository extends Mock implements ProfileRepository {}

class MockGetProfile extends Mock implements GetProfile {}

class MockUpdateProfile extends Mock implements UpdateProfile {}

class MockProfileBloc extends MockBloc<ProfileEvent, ProfileState>
    implements ProfileBloc {}

class MockEditProfileBloc extends MockBloc<EditProfileEvent, EditProfileState>
    implements EditProfileBloc {}
