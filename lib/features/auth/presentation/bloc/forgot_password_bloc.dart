import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/usecases/reset_password.dart';
import '../../domain/usecases/send_password_reset_code.dart';
import '../../domain/usecases/verify_password_reset_code.dart';

part 'forgot_password_event.dart';
part 'forgot_password_state.dart';

/// The three-step "Forgot password?" flow: email → code → new password.
class ForgotPasswordBloc
    extends Bloc<ForgotPasswordEvent, ForgotPasswordState> {
  ForgotPasswordBloc({
    required this._sendPasswordResetCode,
    required this._verifyPasswordResetCode,
    required this._resetPassword,
  }) : super(const ForgotPasswordInitial()) {
    on<ForgotPasswordEmailSubmitted>(
      _onEmailSubmitted,
      transformer: droppable(),
    );
    on<ForgotPasswordCodeSubmitted>(_onCodeSubmitted, transformer: droppable());
    on<ForgotPasswordResendRequested>(
      _onResendRequested,
      transformer: droppable(),
    );
    on<ForgotPasswordNewPasswordSubmitted>(
      _onNewPasswordSubmitted,
      transformer: droppable(),
    );
    on<ForgotPasswordBackPressed>(_onBackPressed);
  }

  final SendPasswordResetCode _sendPasswordResetCode;
  final VerifyPasswordResetCode _verifyPasswordResetCode;
  final ResetPassword _resetPassword;

  Future<void> _onEmailSubmitted(
    ForgotPasswordEmailSubmitted event,
    Emitter<ForgotPasswordState> emit,
  ) async {
    final email = event.email.trim();
    const step = ForgotPasswordStep.email;
    emit(ForgotPasswordSubmitInProgress(step: step, email: email));
    final result = await _sendPasswordResetCode(
      SendPasswordResetCodeParams(email),
    );
    switch (result) {
      case Success():
        emit(ForgotPasswordReady(step: ForgotPasswordStep.code, email: email));
      case Err(:final failure):
        emit(
          ForgotPasswordSubmitFailure(
            step: step,
            email: email,
            failure: failure,
          ),
        );
    }
  }

  Future<void> _onCodeSubmitted(
    ForgotPasswordCodeSubmitted event,
    Emitter<ForgotPasswordState> emit,
  ) async {
    final email = state.email;
    const step = ForgotPasswordStep.code;
    emit(ForgotPasswordSubmitInProgress(step: step, email: email));
    final result = await _verifyPasswordResetCode(
      VerifyPasswordResetCodeParams(email: email, code: event.code),
    );
    switch (result) {
      case Success():
        emit(
          ForgotPasswordReady(
            step: ForgotPasswordStep.newPassword,
            email: email,
          ),
        );
      case Err(:final failure):
        emit(
          ForgotPasswordSubmitFailure(
            step: step,
            email: email,
            failure: failure,
          ),
        );
    }
  }

  Future<void> _onResendRequested(
    ForgotPasswordResendRequested event,
    Emitter<ForgotPasswordState> emit,
  ) async {
    final email = state.email;
    emit(ForgotPasswordResendInProgress(email));
    final result = await _sendPasswordResetCode(
      SendPasswordResetCodeParams(email),
    );
    switch (result) {
      case Success():
        emit(ForgotPasswordResendSuccess(email));
      case Err(:final failure):
        emit(ForgotPasswordResendFailure(email: email, failure: failure));
    }
  }

  Future<void> _onNewPasswordSubmitted(
    ForgotPasswordNewPasswordSubmitted event,
    Emitter<ForgotPasswordState> emit,
  ) async {
    final email = state.email;
    const step = ForgotPasswordStep.newPassword;
    emit(ForgotPasswordSubmitInProgress(step: step, email: email));
    final result = await _resetPassword(ResetPasswordParams(event.password));
    switch (result) {
      case Success():
        emit(ForgotPasswordSuccess(email));
      case Err(:final failure):
        emit(
          ForgotPasswordSubmitFailure(
            step: step,
            email: email,
            failure: failure,
          ),
        );
    }
  }

  /// From the code step, goes back to the email step keeping the email.
  /// Other steps leave the screen instead, so nothing changes.
  void _onBackPressed(
    ForgotPasswordBackPressed event,
    Emitter<ForgotPasswordState> emit,
  ) {
    if (state.step == ForgotPasswordStep.code) {
      emit(
        ForgotPasswordReady(step: ForgotPasswordStep.email, email: state.email),
      );
    }
  }
}
