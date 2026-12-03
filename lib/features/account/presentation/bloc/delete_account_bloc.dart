import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/delete_account.dart';

part 'delete_account_event.dart';
part 'delete_account_state.dart';

/// The Delete account screen. The "type DELETE" check is form validation in
/// the page; this Bloc only runs the deletion.
class DeleteAccountBloc extends Bloc<DeleteAccountEvent, DeleteAccountState> {
  DeleteAccountBloc({required this._deleteAccount})
    : super(const DeleteAccountInitial()) {
    on<DeleteAccountSubmitted>(_onSubmitted, transformer: droppable());
  }

  final DeleteAccount _deleteAccount;

  Future<void> _onSubmitted(
    DeleteAccountSubmitted event,
    Emitter<DeleteAccountState> emit,
  ) async {
    if (state is DeleteAccountSubmitSuccess) return;
    emit(const DeleteAccountSubmitInProgress());
    final result = await _deleteAccount(const NoParams());
    switch (result) {
      case Success():
        emit(const DeleteAccountSubmitSuccess());
      case Err(:final failure):
        emit(DeleteAccountSubmitFailure(failure));
    }
  }
}
