import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/home/domain/usecases/get_home_dashboard.dart';
import 'package:wheelwise/features/home/presentation/bloc/home_bloc.dart';

class MockGetHomeDashboard extends Mock implements GetHomeDashboard {}

class MockHomeBloc extends MockBloc<HomeEvent, HomeState> implements HomeBloc {}
