import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/submit_button.dart';
import '../bloc/verify_email_bloc.dart';
import '../widgets/auth_failure_message.dart';
import '../widgets/auth_header.dart';
import '../widgets/otp_code_field.dart';
import '../widgets/resend_code_button.dart';

/// Enter the 6-digit code emailed to [email] after sign-up. Once verified
/// the user is signed in and the router's redirect opens Home.
class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key, required this.email});

  final String email;

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<VerifyEmailBloc>().add(
      VerifyEmailSubmitted(email: widget.email, code: _code.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;

    return BlocListener<VerifyEmailBloc, VerifyEmailState>(
      listener: (context, state) {
        switch (state) {
          case VerifyEmailSubmitSuccess():
            context.showAppSnackBar(l10n.authVerifyEmailSuccess);
          case VerifyEmailSubmitFailure(:final failure):
            context.showAppSnackBar(
              failure.authMessage(l10n, rejected: l10n.authCodeRejected),
            );
          case VerifyEmailResendSuccess():
            context.showAppSnackBar(l10n.authCodeResent);
          case VerifyEmailResendFailure(:final failure):
            context.showAppSnackBar(
              failure.authMessage(l10n, rejected: l10n.authCodeResendRejected),
            );
          case VerifyEmailInitial() ||
              VerifyEmailSubmitInProgress() ||
              VerifyEmailResendInProgress():
            break;
        }
      },
      child: Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.all(spacing.lg),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthHeader(
                    title: l10n.authVerifyEmailTitle,
                    message: l10n.authCodeSentMessage(widget.email),
                  ),
                  OtpCodeField(controller: _code, onCompleted: _submit),
                  SizedBox(height: spacing.lg),
                  BlocBuilder<VerifyEmailBloc, VerifyEmailState>(
                    builder: (context, state) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SubmitButton(
                          label: l10n.authVerifyButton,
                          isLoading: state is VerifyEmailSubmitInProgress,
                          onPressed: _submit,
                        ),
                        SizedBox(height: spacing.sm),
                        ResendCodeButton(
                          isLoading: state is VerifyEmailResendInProgress,
                          onResend: () => context.read<VerifyEmailBloc>().add(
                            VerifyEmailResendRequested(widget.email),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
