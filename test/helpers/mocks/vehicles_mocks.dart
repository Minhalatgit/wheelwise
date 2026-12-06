import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/vehicles/data/datasources/vehicle_catalog_local_data_source.dart';
import 'package:wheelwise/features/vehicles/data/datasources/vehicle_remote_data_source.dart';
import 'package:wheelwise/features/vehicles/domain/repositories/vehicle_catalog_repository.dart';
import 'package:wheelwise/features/vehicles/domain/repositories/vehicle_repository.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/add_vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/delete_vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/get_vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/get_vehicle_catalog.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/set_default_vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/update_vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/watch_default_vehicle.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/watch_vehicle_selection.dart';
import 'package:wheelwise/features/vehicles/domain/usecases/watch_vehicles.dart';
import 'package:wheelwise/features/vehicles/presentation/bloc/vehicle_catalog_bloc.dart';
import 'package:wheelwise/features/vehicles/presentation/bloc/vehicle_form_bloc.dart';
import 'package:wheelwise/features/vehicles/presentation/bloc/vehicles_bloc.dart';

class MockVehicleRemoteDataSource extends Mock
    implements VehicleRemoteDataSource {}

class MockVehicleRepository extends Mock implements VehicleRepository {}

class MockWatchVehicles extends Mock implements WatchVehicles {}

class MockWatchDefaultVehicle extends Mock implements WatchDefaultVehicle {}

class MockWatchVehicleSelection extends Mock implements WatchVehicleSelection {}

class MockGetVehicle extends Mock implements GetVehicle {}

class MockAddVehicle extends Mock implements AddVehicle {}

class MockUpdateVehicle extends Mock implements UpdateVehicle {}

class MockDeleteVehicle extends Mock implements DeleteVehicle {}

class MockSetDefaultVehicle extends Mock implements SetDefaultVehicle {}

class MockVehiclesBloc extends MockBloc<VehiclesEvent, VehiclesState>
    implements VehiclesBloc {}

class MockVehicleFormBloc extends MockBloc<VehicleFormEvent, VehicleFormState>
    implements VehicleFormBloc {}

class MockVehicleCatalogLocalDataSource extends Mock
    implements VehicleCatalogLocalDataSource {}

class MockVehicleCatalogRepository extends Mock
    implements VehicleCatalogRepository {}

class MockGetVehicleCatalog extends Mock implements GetVehicleCatalog {}

class MockVehicleCatalogBloc
    extends MockBloc<VehicleCatalogEvent, VehicleCatalogState>
    implements VehicleCatalogBloc {}
