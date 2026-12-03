import 'dart:async';

import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/active_trip.dart';
import '../repositories/trip_recorder_repository.dart';

/// The unfinished trip's live figures (`null` when there is none), now and
/// every [interval].
class WatchActiveTrip implements StreamUseCase<Result<ActiveTrip?>, NoParams> {
  const WatchActiveTrip(
    this._repository, {
    this.interval = const Duration(seconds: 1),
    this._clock = DateTime.now,
  });

  final TripRecorderRepository _repository;
  final Duration interval;
  final DateTime Function() _clock;

  @override
  Stream<Result<ActiveTrip?>> call(NoParams params) {
    late final StreamController<Result<ActiveTrip?>> controller;
    Timer? timer;
    var reading = false;

    Future<void> read() async {
      // A slow read is not overtaken by the next tick.
      if (reading) return;
      reading = true;
      final result = await _repository.getSession();
      reading = false;
      if (controller.isClosed) return;
      controller.add(switch (result) {
        Success(:final data) => Success(
          data == null ? null : ActiveTrip.of(data, _clock().toUtc()),
        ),
        Err(:final failure) => Err(failure),
      });
    }

    controller = StreamController(
      onListen: () {
        timer = Timer.periodic(interval, (_) => read());
        read();
      },
      onCancel: () {
        timer?.cancel();
        controller.close();
      },
    );
    return controller.stream;
  }
}
