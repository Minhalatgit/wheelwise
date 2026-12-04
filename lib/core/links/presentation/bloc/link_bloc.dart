import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../error/failures.dart';
import '../../../result/result.dart';
import '../../domain/entities/app_link.dart';
import '../../domain/usecases/open_link.dart';

part 'link_event.dart';
part 'link_state.dart';

/// App-wide: opens links for any screen.
class LinkBloc extends Bloc<LinkEvent, LinkState> {
  LinkBloc({required this._openLink}) : super(const LinkIdle()) {
    on<LinkOpened>(_onOpened, transformer: droppable());
  }

  final OpenLink _openLink;

  Future<void> _onOpened(LinkOpened event, Emitter<LinkState> emit) async {
    // A new state each time, so the same problem is reported again.
    emit(const LinkOpenInProgress());
    switch (await _openLink(OpenLinkParams(event.link))) {
      case Success(data: true):
        emit(const LinkIdle());
      case Success(data: false):
        emit(const LinkUnavailable());
      case Err(:final failure):
        emit(LinkOpenFailure(failure));
    }
  }
}
