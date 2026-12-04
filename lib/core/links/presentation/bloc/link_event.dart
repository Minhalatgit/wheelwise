part of 'link_bloc.dart';

sealed class LinkEvent extends Equatable {
  const LinkEvent();
}

final class LinkOpened extends LinkEvent {
  const LinkOpened(this.link);

  final AppLink link;

  @override
  List<Object?> get props => [link];
}
