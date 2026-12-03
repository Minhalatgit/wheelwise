import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/usecases/resend_sign_up_code.dart';
import '../../domain/usecases/verify_email.dart';

part 'verify_email_event.dart';
part 'verify_email_state.dart';

/// Verify email screen: checks the sign-up code. On success the user is
/// signed in and the router's redirect leaves the screen.
class VerifyEmailBloc extends Bloc<VerifyEmailEvent, VerifyEmailState> {
  VerifyEmailBloc({required this._verifyEmail, required this._resendSignUpCode})
    : super(const VerifyEmailInitial()) {
    on<VerifyEmailSubmitted>(_onSubmitted, transformer: droppable());
    on<VerifyEmailResendRequested>(
      _onResendRequested,
      transformer: droppable(),
    );
  }

  final VerifyEmail _verifyEmail;
  final ResendSignUpCode _resendSignUpCode;

  Future<void> _onSubmitted(
    VerifyEmailSubmitted event,
    Emitter<VerifyEmailState> emit,
  ) async {
    emit(const VerifyEmailSubmitInProgress());
    final result = await _verifyEmail(
      VerifyEmailParams(email: event.email, code: event.code),
    );
    switch (result) {
      case Success():
        emit(const VerifyEmailSubmitSuccess());
      case Err(:final failure):
        emit(VerifyEmailSubmitFailure(failure));
    }
  }

  Future<void> _onResendRequested(
    VerifyEmailResendRequested event,
    Emitter<VerifyEmailState> emit,
  ) async {
    emit(const VerifyEmailResendInProgress());
    final result = await _resendSignUpCode(ResendSignUpCodeParams(event.email));
    switch (result) {
      case Success():
        emit(const VerifyEmailResendSuccess());
      case Err(:final failure):
        emit(VerifyEmailResendFailure(failure));
    }
  }
}
