import 'package:equatable/equatable.dart';

import '../result/result.dart';

/// A single application action. Blocs depend on use cases, never on
/// repositories.
abstract interface class UseCase<T, Params> {
  Future<Result<T>> call(Params params);
}

/// A use case that exposes a stream of values (e.g. auth state changes).
abstract interface class StreamUseCase<T, Params> {
  Stream<T> call(Params params);
}

/// Parameters for use cases that take none.
final class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}
