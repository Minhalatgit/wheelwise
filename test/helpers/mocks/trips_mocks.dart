import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/features/trips/data/datasources/location_data_source.dart';
import 'package:wheelwise/features/trips/data/datasources/place_name_data_source.dart';
import 'package:wheelwise/features/trips/data/datasources/recording_service_data_source.dart';
import 'package:wheelwise/features/trips/data/datasources/trip_buffer_data_source.dart';
import 'package:wheelwise/features/trips/data/datasources/trip_recorder.dart';
import 'package:wheelwise/features/trips/data/datasources/trip_remote_data_source.dart';
import 'package:wheelwise/features/trips/domain/repositories/place_name_repository.dart';
import 'package:wheelwise/features/trips/domain/repositories/trip_recorder_repository.dart';
import 'package:wheelwise/features/trips/domain/repositories/trip_repository.dart';
import 'package:wheelwise/features/trips/domain/usecases/delete_trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/discard_trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/end_trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/get_location_access.dart';
import 'package:wheelwise/features/trips/domain/usecases/get_trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/get_trip_history.dart';
import 'package:wheelwise/features/trips/domain/usecases/open_location_settings.dart';
import 'package:wheelwise/features/trips/domain/usecases/request_location_access.dart';
import 'package:wheelwise/features/trips/domain/usecases/resume_trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/start_trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/stop_trip_recording.dart';
import 'package:wheelwise/features/trips/domain/usecases/watch_active_trip.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_detail_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_history_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_recording_bloc.dart';
import 'package:wheelwise/features/trips/presentation/bloc/trip_settings_bloc.dart';

// External
class MockGeolocatorPlatform extends Mock implements GeolocatorPlatform {}

class MockLocalNotificationsPlugin extends Mock
    implements FlutterLocalNotificationsPlugin {}

// Data
class MockTripRemoteDataSource extends Mock implements TripRemoteDataSource {}

class MockTripBufferDataSource extends Mock implements TripBufferDataSource {}

class MockLocationDataSource extends Mock implements LocationDataSource {}

class MockPlaceNameDataSource extends Mock implements PlaceNameDataSource {}

class MockRecordingServiceDataSource extends Mock
    implements RecordingServiceDataSource {}

class MockTripRecorder extends Mock implements TripRecorder {}

// Domain
class MockTripRepository extends Mock implements TripRepository {}

class MockTripRecorderRepository extends Mock
    implements TripRecorderRepository {}

class MockPlaceNameRepository extends Mock implements PlaceNameRepository {}

class MockStartTrip extends Mock implements StartTrip {}

class MockEndTrip extends Mock implements EndTrip {}

class MockResumeTrip extends Mock implements ResumeTrip {}

class MockDiscardTrip extends Mock implements DiscardTrip {}

class MockStopTripRecording extends Mock implements StopTripRecording {}

class MockWatchActiveTrip extends Mock implements WatchActiveTrip {}

class MockGetLocationAccess extends Mock implements GetLocationAccess {}

class MockRequestLocationAccess extends Mock implements RequestLocationAccess {}

class MockOpenLocationSettings extends Mock implements OpenLocationSettings {}

class MockGetTripHistory extends Mock implements GetTripHistory {}

class MockGetTrip extends Mock implements GetTrip {}

class MockDeleteTrip extends Mock implements DeleteTrip {}

// Blocs
class MockTripRecordingBloc
    extends MockBloc<TripRecordingEvent, TripRecordingState>
    implements TripRecordingBloc {}

class MockTripHistoryBloc extends MockBloc<TripHistoryEvent, TripHistoryState>
    implements TripHistoryBloc {}

class MockTripDetailBloc extends MockBloc<TripDetailEvent, TripDetailState>
    implements TripDetailBloc {}

class MockTripSettingsBloc
    extends MockBloc<TripSettingsEvent, TripSettingsState>
    implements TripSettingsBloc {}
