import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/fuel/data/datasources/fuel_remote_data_source.dart';
import 'package:wheelwise/features/fuel/domain/repositories/fuel_repository.dart';
import 'package:wheelwise/features/fuel/domain/usecases/add_fuel_entry.dart';
import 'package:wheelwise/features/fuel/domain/usecases/delete_fuel_entry.dart';
import 'package:wheelwise/features/fuel/domain/usecases/get_fuel_entry.dart';
import 'package:wheelwise/features/fuel/domain/usecases/get_fuel_month_summary.dart';
import 'package:wheelwise/features/fuel/domain/usecases/update_fuel_entry.dart';
import 'package:wheelwise/features/fuel/presentation/bloc/fuel_form_bloc.dart';
import 'package:wheelwise/features/fuel/presentation/bloc/fuel_log_bloc.dart';

class MockFuelRemoteDataSource extends Mock implements FuelRemoteDataSource {}

class MockFuelRepository extends Mock implements FuelRepository {}

class MockGetFuelMonthSummary extends Mock implements GetFuelMonthSummary {}

class MockGetFuelEntry extends Mock implements GetFuelEntry {}

class MockAddFuelEntry extends Mock implements AddFuelEntry {}

class MockUpdateFuelEntry extends Mock implements UpdateFuelEntry {}

class MockDeleteFuelEntry extends Mock implements DeleteFuelEntry {}

class MockFuelLogBloc extends MockBloc<FuelLogEvent, FuelLogState>
    implements FuelLogBloc {}

class MockFuelFormBloc extends MockBloc<FuelFormEvent, FuelFormState>
    implements FuelFormBloc {}
