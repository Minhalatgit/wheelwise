import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wheelwise/core/error/failures.dart';
import 'package:wheelwise/core/result/result.dart';
import 'package:wheelwise/core/usecase/usecase.dart';
import 'package:wheelwise/features/trips/domain/entities/location_access.dart';
import 'package:wheelwise/features/trips/domain/entities/trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/delete_trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/discard_trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/get_location_access.dart';
import 'package:wheelwise/features/trips/domain/usecases/get_trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/open_location_settings.dart';
import 'package:wheelwise/features/trips/domain/usecases/request_location_access.dart';
import 'package:wheelwise/features/trips/domain/usecases/resume_trip.dart';
import 'package:wheelwise/features/trips/domain/usecases/stop_trip_recording.dart';

import '../../../../helpers/mocks/trips_mocks.dart';
import '../../trip_test_data.dart';

void main() {
  const ok = Success<void>(null);
  const none = NoParams();
  late MockTripRepository trips;
  late MockTripRecorderRepository recorder;

  setUp(() {
    trips = MockTripRepository();
    recorder = MockTripRecorderRepository();
  });

  test('GetTrip and DeleteTrip use the trip repository', () async {
    final result = Success<Trip>(sampleTrip);
    when(() => trips.getTrip('t1')).thenAnswer((_) async => result);
    when(() => trips.deleteTrip('t1')).thenAnswer((_) async => ok);

    expect(await GetTrip(trips)('t1'), result);
    expect(await DeleteTrip(trips)('t1'), ok);
  });

  test('recording use cases use the recorder repository', () async {
    when(() => recorder.resume()).thenAnswer((_) async => ok);
    when(() => recorder.stop()).thenAnswer((_) async => ok);
    when(() => recorder.clear())
        .thenAnswer((_) async => const Err(CacheFailure()));

    expect(await ResumeTrip(recorder)(none), ok);
    expect(await StopTripRecording(recorder)(none), ok);
    expect(await DiscardTrip(recorder)(none), isA<Err<void>>());
  });

  test('permission use cases use the recorder repository', () async {
    const granted = Success(LocationAccess.granted);
    const denied = Success(LocationAccess.denied);
    when(() => recorder.getLocationAccess()).thenAnswer((_) async => denied);
    when(() => recorder.requestLocationAccess())
        .thenAnswer((_) async => granted);
    when(() => recorder.openSettings(LocationAccess.serviceOff))
        .thenAnswer((_) async => ok);

    expect(await GetLocationAccess(recorder)(none), denied);
    expect(await RequestLocationAccess(recorder)(none), granted);
    expect(await OpenLocationSettings(recorder)(LocationAccess.serviceOff), ok);
  });
}
