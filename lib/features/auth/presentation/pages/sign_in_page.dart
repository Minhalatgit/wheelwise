import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/links/domain/entities/app_link.dart';
import '../../../../core/links/presentation/bloc/link_bloc.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/submit_button.dart';
import '../../domain/entities/social_provider.dart';
import '../bloc/sign_in_bloc.dart';
import '../widgets/auth_failure_message.dart';
import '../widgets/email_field.dart';
import '../widgets/password_field.dart';
import '../widgets/social_sign_in_buttons.dart';

/// Sign in with email and password, Google or Apple. A successful sign-in is
/// picked up by the router's redirect, which opens Home.
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<SignInBloc>().add(
      SignInSubmitted(email: _email.text, password: _password.text),
    );
  }

  /// Opened with `go`, not `push`: the router's redirect only sees the
  /// bottom route, and Forgot password must stay open after the reset code
  /// signs the user in.
  void _openForgotPassword() {
    final email = _email.text.trim();
    context.goNamed(
      AppRouteNames.forgotPassword,
      queryParameters: {if (email.isNotEmpty) AppRouteParams.email: email},
    );
  }

  String _providerName(SocialProvider provider) => switch (provider) {
    SocialProvider.google => context.l10n.authProviderGoogle,
    SocialProvider.apple => context.l10n.authProviderApple,
  };

  void _open(AppLink link) => context.read<LinkBloc>().add(LinkOpened(link));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;

    return BlocListener<SignInBloc, SignInState>(
      listener: (context, state) {
        switch (state) {
          case SignInEmailNotConfirmed(:final email):
            context.pushNamed(
              AppRouteNames.verifyEmail,
              queryParameters: {AppRouteParams.email: email},
            );
          case SignInSubmitFailure(:final failure):
            context.showAppSnackBar(
              failure.authMessage(l10n, rejected: l10n.authSignInRejected),
            );
          case SignInProviderUnavailable(:final provider):
            context.showAppSnackBar(
              l10n.authProviderUnavailable(_providerName(provider)),
            );
          case SignInProviderFailure(:final provider, :final failure):
            context.showAppSnackBar(
              failure.authMessage(
                l10n,
                rejected: l10n.authProviderRejected(_providerName(provider)),
              ),
            );
          case SignInInitial() ||
              SignInSubmitInProgress() ||
              SignInProviderInProgress() ||
              SignInSubmitSuccess():
            break;
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.all(spacing.lg),
            child: Form(
              key: _formKey,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: spacing.lg),
                    _SignInHeader(
                      title: l10n.appTitle,
                      message: l10n.authSignInSubtitle,
                    ),
                    EmailField(controller: _email),
                    SizedBox(height: spacing.md),
                    PasswordField(
                      controller: _password,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: _openForgotPassword,
                        child: Text(l10n.authForgotPasswordLink),
                      ),
                    ),
                    SizedBox(height: spacing.sm),
                    BlocBuilder<SignInBloc, SignInState>(
                      builder: (context, state) => SubmitButton(
                        label: l10n.authSignInButton,
                        isLoading: state is SignInSubmitInProgress,
                        onPressed: state is SignInProviderInProgress
                            ? null
                            : _submit,
                      ),
                    ),
                    SizedBox(height: spacing.lg),
                    const _OrDivider(),
                    SizedBox(height: spacing.lg),
                    BlocBuilder<SignInBloc, SignInState>(
                      builder: (context, state) => SocialSignInButtons(
                        inProgress: state is SignInProviderInProgress
                            ? state.provider
                            : null,
                        enabled:
                            state is! SignInProviderInProgress &&
                            state is! SignInSubmitInProgress,
                        onSelected: (provider) => context
                            .read<SignInBloc>()
                            .add(SignInProviderRequested(provider)),
                        onTermsTap: () => _open(AppLink.terms),
                        onPrivacyTap: () => _open(AppLink.privacyPolicy),
                      ),
                    ),
                    SizedBox(height: spacing.lg),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(l10n.authNoAccountPrompt),
                        TextButton(
                          onPressed: () =>
                              context.pushNamed(AppRouteNames.signUp),
                          child: Text(l10n.authCreateAccountLink),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo on the left, title and subtitle on the right.
class _SignInHeader extends StatelessWidget {
  const _SignInHeader({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spacing = context.spacing;
    return Padding(
      padding: EdgeInsets.only(bottom: spacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const AppLogo(size: 64),
          SizedBox(width: spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.headlineMedium),
                SizedBox(height: spacing.xs),
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.spacing.md),
          child: Text(
            context.l10n.authOrDivider,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}
