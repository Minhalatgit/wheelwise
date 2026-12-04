import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/submit_button.dart';
import '../bloc/forgot_password_bloc.dart';
import '../widgets/auth_failure_message.dart';
import '../widgets/auth_header.dart';
import '../widgets/email_field.dart';
import '../widgets/otp_code_field.dart';
import '../widgets/password_field.dart';
import '../widgets/resend_code_button.dart';

/// "Forgot password?": (1) email → (2) 6-digit code → (3) new password, then
/// back to Sign in with a success snackbar.
class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key, this.initialEmail = ''});

  /// Pre-fills step 1, e.g. with what was typed on Sign in.
  final String initialEmail;

  void _back(BuildContext context, ForgotPasswordStep step) {
    switch (step) {
      case ForgotPasswordStep.code:
        context.read<ForgotPasswordBloc>().add(
          const ForgotPasswordBackPressed(),
        );
      case ForgotPasswordStep.email || ForgotPasswordStep.newPassword:
        context.goNamed(AppRouteNames.signIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<ForgotPasswordBloc, ForgotPasswordState>(
      listener: (context, state) {
        switch (state) {
          case ForgotPasswordSuccess():
            context.showAppSnackBar(l10n.authPasswordResetSuccess);
            context.goNamed(AppRouteNames.signIn);
          case ForgotPasswordSubmitFailure(:final failure, :final step):
            context.showAppSnackBar(
              failure.authMessage(
                l10n,
                rejected: switch (step) {
                  ForgotPasswordStep.email => l10n.authCodeResendRejected,
                  ForgotPasswordStep.code => l10n.authCodeRejected,
                  ForgotPasswordStep.newPassword =>
                    l10n.authPasswordUpdateRejected,
                },
              ),
            );
          case ForgotPasswordResendSuccess():
            context.showAppSnackBar(l10n.authCodeResent);
          case ForgotPasswordResendFailure(:final failure):
            context.showAppSnackBar(
              failure.authMessage(l10n, rejected: l10n.authCodeResendRejected),
            );
          case ForgotPasswordInitial() ||
              ForgotPasswordReady() ||
              ForgotPasswordSubmitInProgress() ||
              ForgotPasswordResendInProgress():
            break;
        }
      },
      buildWhen: (previous, current) => previous.step != current.step,
      builder: (context, state) => PopScope(
        // The page is opened with `go` (so the router's redirect sees it), so
        // back is handled here: the code step returns to the email step,
        // other steps return to Sign in.
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back(context, state.step);
        },
        child: Scaffold(
          appBar: AppBar(
            leading: BackButton(onPressed: () => _back(context, state.step)),
            title: Text(l10n.authForgotPasswordTitle),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.all(context.spacing.lg),
              child: switch (state.step) {
                ForgotPasswordStep.email => _EmailStep(
                  initialEmail: state.email.isEmpty
                      ? initialEmail
                      : state.email,
                ),
                ForgotPasswordStep.code => _CodeStep(email: state.email),
                ForgotPasswordStep.newPassword => const _NewPasswordStep(),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Watches whether [step] is being submitted, for the submit button.
class _SubmitButton extends StatelessWidget {
  const _SubmitButton({
    required this.step,
    required this.label,
    required this.onPressed,
  });

  final ForgotPasswordStep step;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<ForgotPasswordBloc, ForgotPasswordState, bool>(
      selector: (state) =>
          state is ForgotPasswordSubmitInProgress && state.step == step,
      builder: (context, busy) =>
          SubmitButton(label: label, isLoading: busy, onPressed: onPressed),
    );
  }
}

class _EmailStep extends StatefulWidget {
  const _EmailStep({required this.initialEmail});

  final String initialEmail;

  @override
  State<_EmailStep> createState() => _EmailStepState();
}

class _EmailStepState extends State<_EmailStep> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<ForgotPasswordBloc>().add(
      ForgotPasswordEmailSubmitted(_email.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthHeader(
            title: l10n.authForgotPasswordTitle,
            message: l10n.authForgotPasswordEmailMessage,
          ),
          EmailField(
            controller: _email,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
          ),
          SizedBox(height: context.spacing.lg),
          _SubmitButton(
            step: ForgotPasswordStep.email,
            label: l10n.authSendCodeButton,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _CodeStep extends StatefulWidget {
  const _CodeStep({required this.email});

  final String email;

  @override
  State<_CodeStep> createState() => _CodeStepState();
}

class _CodeStepState extends State<_CodeStep> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<ForgotPasswordBloc>().add(
      ForgotPasswordCodeSubmitted(_code.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthHeader(
            title: l10n.authForgotPasswordTitle,
            message: l10n.authCodeSentMessage(widget.email),
          ),
          OtpCodeField(controller: _code, onCompleted: _submit),
          SizedBox(height: spacing.lg),
          _SubmitButton(
            step: ForgotPasswordStep.code,
            label: l10n.authContinueButton,
            onPressed: _submit,
          ),
          SizedBox(height: spacing.sm),
          BlocSelector<ForgotPasswordBloc, ForgotPasswordState, bool>(
            selector: (state) => state is ForgotPasswordResendInProgress,
            builder: (context, busy) => ResendCodeButton(
              isLoading: busy,
              onResend: () => context.read<ForgotPasswordBloc>().add(
                const ForgotPasswordResendRequested(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewPasswordStep extends StatefulWidget {
  const _NewPasswordStep();

  @override
  State<_NewPasswordStep> createState() => _NewPasswordStepState();
}

class _NewPasswordStepState extends State<_NewPasswordStep> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<ForgotPasswordBloc>().add(
      ForgotPasswordNewPasswordSubmitted(_password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHeader(
              title: l10n.authForgotPasswordTitle,
              message: l10n.authNewPasswordMessage,
            ),
            PasswordField(
              controller: _password,
              label: l10n.authNewPasswordLabel,
              isNew: true,
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: spacing.md),
            PasswordField(
              controller: _confirm,
              label: l10n.authConfirmPasswordLabel,
              isNew: true,
              validator: (value) =>
                  value == _password.text ? null : l10n.authPasswordsDoNotMatch,
              onFieldSubmitted: (_) => _submit(),
            ),
            SizedBox(height: spacing.lg),
            _SubmitButton(
              step: ForgotPasswordStep.newPassword,
              label: l10n.authSavePasswordButton,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
