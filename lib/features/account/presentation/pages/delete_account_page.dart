import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/submit_button.dart';
import '../bloc/delete_account_bloc.dart';

/// Delete account: what gets removed, "type DELETE to confirm", and Cancel.
///
/// After a successful deletion the auth stream reports the sign-out and the
/// router moves to Sign in, where the snackbar stays visible.
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final _formKey = GlobalKey<FormState>();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _confirmation.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<DeleteAccountBloc>().add(const DeleteAccountSubmitted());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final spacing = context.spacing;
    final word = l10n.accountDeleteConfirmWord;
    final busy = context.select(
      (DeleteAccountBloc bloc) =>
          bloc.state is DeleteAccountSubmitInProgress ||
          bloc.state is DeleteAccountSubmitSuccess,
    );

    return BlocListener<DeleteAccountBloc, DeleteAccountState>(
      listener: (context, state) {
        switch (state) {
          case DeleteAccountSubmitSuccess():
            context.showAppSnackBar(l10n.accountDeleted);
          case DeleteAccountSubmitFailure(:final failure):
            context.showAppSnackBar(failure.localizedMessage(l10n));
          default:
            break;
        }
      },
      child: PopScope(
        canPop: !busy,
        child: Scaffold(
          appBar: AppBar(title: Text(l10n.accountDeleteTitle)),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.all(spacing.md),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(spacing.md),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(spacing.md),
                        child: Icon(
                          Icons.warning_amber_rounded,
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: spacing.md),
                  Text(
                    l10n.accountDeleteHeading,
                    style: theme.textTheme.headlineSmall,
                  ),
                  SizedBox(height: spacing.sm),
                  Text(
                    l10n.accountDeleteIntro,
                    style: theme.textTheme.bodyLarge,
                  ),
                  SizedBox(height: spacing.md),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: spacing.sm),
                      child: Column(
                        children: [
                          for (final item in [
                            l10n.accountDeleteItemProfile,
                            l10n.accountDeleteItemEntries,
                            l10n.accountDeleteItemHistory,
                          ])
                            ListTile(
                              dense: true,
                              leading: Icon(
                                Icons.delete_outline_rounded,
                                color: scheme.error,
                              ),
                              title: Text(
                                item,
                                style: theme.textTheme.bodyLarge,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: spacing.md),
                  Text(
                    l10n.accountDeleteIrreversible,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                  SizedBox(height: spacing.md),
                  TextFormField(
                    controller: _confirmation,
                    enabled: !busy,
                    autocorrect: false,
                    enableSuggestions: false,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.accountDeleteConfirmLabel(word),
                      hintText: word,
                    ),
                    validator: (value) => (value ?? '').trim() == word
                        ? null
                        : l10n.accountDeleteConfirmMismatch(word),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  SizedBox(height: spacing.lg),
                  // The theme's filled button, in the error color.
                  Theme(
                    data: theme.copyWith(
                      filledButtonTheme: FilledButtonThemeData(
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.error,
                          foregroundColor: scheme.onError,
                        ).merge(theme.filledButtonTheme.style),
                      ),
                    ),
                    child: SubmitButton(
                      label: l10n.accountDeleteButton,
                      isLoading: busy,
                      onPressed: _submit,
                    ),
                  ),
                  SizedBox(height: spacing.sm),
                  OutlinedButton(
                    onPressed: busy ? null : () => context.pop(),
                    child: Text(l10n.commonCancel),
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
