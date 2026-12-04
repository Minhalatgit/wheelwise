import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/links/domain/entities/app_link.dart';
import '../../../../core/links/presentation/bloc/link_bloc.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/submit_button.dart';
import '../bloc/sign_up_bloc.dart';
import '../widgets/auth_failure_message.dart';
import '../widgets/auth_header.dart';
import '../widgets/email_field.dart';
import '../widgets/password_field.dart';

/// Create account. On success the user enters the emailed code on the
/// verify email screen.
class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _acceptedTerms = false;

  /// Column limits in the `profiles` table.
  static const _fullNameMaxLength = 100;
  static const _phoneMaxLength = 20;
  static final _phonePattern = RegExp(r'^\+?[0-9 \-]{7,}$');

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<SignUpBloc>().add(
      SignUpSubmitted(
        fullName: _fullName.text,
        email: _email.text,
        phone: _phone.text,
        password: _password.text,
        acceptedTerms: _acceptedTerms,
      ),
    );
  }

  void _open(AppLink link) => context.read<LinkBloc>().add(LinkOpened(link));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;

    return BlocListener<SignUpBloc, SignUpState>(
      listener: (context, state) {
        switch (state) {
          case SignUpSubmitSuccess(:final email):
            context.pushReplacementNamed(
              AppRouteNames.verifyEmail,
              queryParameters: {AppRouteParams.email: email},
            );
          case SignUpSubmitFailure(:final failure):
            context.showAppSnackBar(
              failure.authMessage(l10n, rejected: l10n.authSignUpRejected),
            );
          case SignUpInitial() || SignUpSubmitInProgress():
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
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthHeader(
                      title: l10n.authSignUpTitle,
                      message: l10n.authSignUpSubtitle,
                    ),
                    TextFormField(
                      controller: _fullName,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(_fullNameMaxLength),
                      ],
                      decoration: InputDecoration(
                        labelText: l10n.authFullNameLabel,
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? l10n.authFullNameRequired
                          : null,
                    ),
                    SizedBox(height: spacing.md),
                    EmailField(controller: _email),
                    SizedBox(height: spacing.md),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(_phoneMaxLength),
                      ],
                      decoration: InputDecoration(
                        labelText: l10n.authPhoneLabel,
                        hintText: l10n.authPhoneHint,
                      ),
                      validator: (value) {
                        final phone = (value ?? '').trim();
                        if (phone.isEmpty || _phonePattern.hasMatch(phone)) {
                          return null;
                        }
                        return l10n.authPhoneInvalid;
                      },
                    ),
                    SizedBox(height: spacing.md),
                    PasswordField(controller: _password, isNew: true),
                    SizedBox(height: spacing.md),
                    FormField<bool>(
                      initialValue: _acceptedTerms,
                      validator: (value) =>
                          value == true ? null : l10n.authAcceptTermsRequired,
                      builder: (field) => _TermsCheckbox(
                        value: _acceptedTerms,
                        errorText: field.errorText,
                        onChanged: (value) {
                          setState(() => _acceptedTerms = value);
                          field.didChange(value);
                        },
                        onTermsTap: () => _open(AppLink.terms),
                        onPrivacyTap: () => _open(AppLink.privacyPolicy),
                      ),
                    ),
                    // The links' tap area already leaves room below them.
                    SizedBox(height: spacing.sm),
                    BlocSelector<SignUpBloc, SignUpState, bool>(
                      selector: (state) => state is SignUpSubmitInProgress,
                      builder: (context, busy) => SubmitButton(
                        label: l10n.authSignUpButton,
                        isLoading: busy,
                        onPressed: _submit,
                      ),
                    ),
                    SizedBox(height: spacing.md),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(l10n.authHaveAccountPrompt),
                        TextButton(
                          onPressed: () => context.canPop()
                              ? context.pop()
                              : context.goNamed(AppRouteNames.signIn),
                          child: Text(l10n.authSignInLink),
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

/// The required "I agree to the Terms and Privacy Policy" box, with links
/// to both documents and an inline error.
class _TermsCheckbox extends StatelessWidget {
  const _TermsCheckbox({
    required this.value,
    required this.errorText,
    required this.onChanged,
    required this.onTermsTap,
    required this.onPrivacyTap,
  });

  final bool value;
  final String? errorText;
  final ValueChanged<bool> onChanged;
  final VoidCallback onTermsTap;
  final VoidCallback onPrivacyTap;

  /// Height and minimum width of everything tappable here.
  static const double _tapTarget = kMinInteractiveDimension;

  /// Width of a compact, shrink-wrapped [Checkbox].
  static const double _checkboxSize = 32;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final theme = Theme.of(context);
    final error = errorText;
    final textInset = _checkboxSize + spacing.xs;
    // The text sits at the top of the tap area, close to the label above.
    final linkStyle = TextButton.styleFrom(
      minimumSize: const Size.square(_tapTarget),
      padding: EdgeInsets.only(top: spacing.xs),
      alignment: AlignmentDirectional.topStart,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The whole row toggles the box and is read as one control.
        MergeSemantics(
          child: InkWell(
            onTap: () => onChanged(!value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _tapTarget),
              child: Row(
                spacing: spacing.xs,
                children: [
                  Checkbox(
                    value: value,
                    onChanged: (checked) => onChanged(checked ?? false),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  Expanded(
                    child: Text(
                      l10n.authAcceptTermsLabel,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.only(start: textInset),
          child: Wrap(
            spacing: spacing.md,
            children: [
              TextButton(
                style: linkStyle,
                onPressed: onTermsTap,
                child: Text(l10n.authTermsLink),
              ),
              TextButton(
                style: linkStyle,
                onPressed: onPrivacyTap,
                child: Text(l10n.authPrivacyLink),
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: EdgeInsetsDirectional.only(start: textInset),
            child: Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}
