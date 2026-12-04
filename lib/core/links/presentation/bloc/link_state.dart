part of 'link_bloc.dart';

sealed class LinkState extends Equatable {
  const LinkState();

  @override
  List<Object?> get props => [];
}

final class LinkIdle extends LinkState {
  const LinkIdle();
}

final class LinkOpenInProgress extends LinkState {
  const LinkOpenInProgress();
}

/// This build has no address for the link.
final class LinkUnavailable extends LinkState {
  const LinkUnavailable();
}

final class LinkOpenFailure extends LinkState {
  const LinkOpenFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
