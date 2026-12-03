part of 'delete_account_bloc.dart';

sealed class DeleteAccountState extends Equatable {
  const DeleteAccountState();

  @override
  List<Object?> get props => [];
}

final class DeleteAccountInitial extends DeleteAccountState {
  const DeleteAccountInitial();
}

final class DeleteAccountSubmitInProgress extends DeleteAccountState {
  const DeleteAccountSubmitInProgress();
}

/// The account is gone; the auth stream signs the user out next.
final class DeleteAccountSubmitSuccess extends DeleteAccountState {
  const DeleteAccountSubmitSuccess();
}

final class DeleteAccountSubmitFailure extends DeleteAccountState {
  const DeleteAccountSubmitFailure(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
