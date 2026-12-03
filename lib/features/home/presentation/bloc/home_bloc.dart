import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../profile/domain/usecases/get_profile.dart';
import '../../../vehicles/domain/entities/vehicle.dart';
import '../../../vehicles/domain/usecases/watch_default_vehicle.dart';
import '../../domain/entities/home_dashboard.dart';
import '../../domain/usecases/get_home_dashboard.dart';

part 'home_event.dart';
part 'home_state.dart';

/// The dashboard of the default vehicle. It reloads when the default vehicle
/// changes (including its odometer).
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({
    required this._watchDefaultVehicle,
    required this._getHomeDashboard,
    required this._getProfile,
    this._clock = DateTime.now,
  }) : super(const HomeInitial()) {
    // One restartable handler, so a refresh replaces the running
    // subscription.
    on<HomeEvent>(_onEvent, transformer: restartable());
  }

  final WatchDefaultVehicle _watchDefaultVehicle;
  final GetHomeDashboard _getHomeDashboard;
  final GetProfile _getProfile;
  final DateTime Function() _clock;

  String _firstName = '';

  Future<void> _onEvent(HomeEvent event, Emitter<HomeState> emit) async {
    // A refresh keeps what is on screen.
    final keepsContent =
        event is HomeRefreshed &&
        (state is HomeLoaded || state is HomeNoVehicle);
    if (!keepsContent) emit(HomeLoadInProgress(firstName: _firstName));

    // Only the greeting needs the name, so a failure here keeps the last one.
    switch (await _getProfile(const NoParams())) {
      case Success(:final data):
        _firstName = data.fullName.trim().split(RegExp(r'\s+')).first;
      case Err():
        break;
    }
    if (emit.isDone) return;

    await emit.forEach(
      _watchDefaultVehicle(const NoParams()).asyncMap(_load),
      onData: (next) => next(state),
    );
  }

  /// Loads the dashboard for a default vehicle value, as a function of the
  /// state at the time the result is emitted.
  Future<HomeState Function(HomeState)> _load(Result<Vehicle?> result) async {
    switch (result) {
      case Err(:final failure):
        return (current) => _failed(current, failure);
      case Success(data: null):
        return (_) => HomeNoVehicle(firstName: _firstName);
      case Success(data: final Vehicle vehicle):
        final dashboard = await _getHomeDashboard(
          GetHomeDashboardParams(vehicle: vehicle, today: _clock()),
        );
        return (current) => switch (dashboard) {
          Success(:final data) => HomeLoadSuccess(
            firstName: _firstName,
            vehicle: vehicle,
            dashboard: data,
          ),
          // Never keep another vehicle's figures on screen.
          Err(:final failure) =>
            current is HomeLoaded && current.vehicle.id != vehicle.id
                ? HomeLoadFailure(failure, firstName: _firstName)
                : _failed(current, failure),
        };
    }
  }

  HomeState _failed(HomeState current, Failure failure) => current is HomeLoaded
      ? HomeRefreshFailure(
          firstName: _firstName,
          vehicle: current.vehicle,
          dashboard: current.dashboard,
          failure: failure,
        )
      : HomeLoadFailure(failure, firstName: _firstName);
}
