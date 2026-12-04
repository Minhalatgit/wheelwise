import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/links/domain/entities/app_link.dart';
import '../../../../core/links/presentation/bloc/link_bloc.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/image_source_sheet.dart';
import '../../../../core/widgets/submit_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/entities/support_ticket.dart';
import '../../domain/entities/support_topic.dart';
import '../bloc/support_form_bloc.dart';
import '../widgets/attachment_preview.dart';

/// Contact support: "Email us" and a message form with an optional
/// screenshot. Pops with `true` after the message is sent.
class SupportFormPage extends StatefulWidget {
  const SupportFormPage({super.key});

  @override
  State<SupportFormPage> createState() => _SupportFormPageState();
}

class _SupportFormPageState extends State<SupportFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  SupportTopic? _topic;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    final topic = _topic;
    if (!_formKey.currentState!.validate() || topic == null) return;
    context.read<SupportFormBloc>().add(
      SupportFormSubmitted(topic: topic, message: _messageController.text),
    );
  }

  Future<void> _attachScreenshot() async {
    final source = await showImageSourceSheet(context);
    if (source != null && mounted) {
      context.read<SupportFormBloc>().add(SupportFormAttachmentPicked(source));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final theme = Theme.of(context);

    return BlocListener<SupportFormBloc, SupportFormState>(
      listener: (context, state) {
        switch (state) {
          case SupportFormSubmitSuccess():
            context.showAppSnackBar(l10n.helpSupportSent);
            context.pop(true);
          case SupportFormSubmitFailure(:final failure) ||
              SupportFormAttachmentFailure(:final failure):
            context.showAppSnackBar(failure.localizedMessage(l10n));
          default:
            break;
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.helpContactSupport)),
        body: SafeArea(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.all(spacing.md),
            children: [
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: Icon(
                    Icons.mail_outline_rounded,
                    color: theme.colorScheme.secondary,
                  ),
                  title: Text(l10n.helpSupportEmailUs),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.read<LinkBloc>().add(
                    const LinkOpened(AppLink.supportEmail),
                  ),
                ),
              ),
              SizedBox(height: spacing.lg),
              Text(
                l10n.helpSupportSendMessageHeader,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: spacing.sm),
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<SupportTopic>(
                      initialValue: _topic,
                      decoration: InputDecoration(
                        labelText: l10n.helpSupportTopicLabel,
                      ),
                      items: [
                        for (final topic in SupportTopic.values)
                          DropdownMenuItem(
                            value: topic,
                            child: Text(_topicLabel(topic, l10n)),
                          ),
                      ],
                      onChanged: (topic) => setState(() => _topic = topic),
                      validator: (topic) =>
                          topic == null ? l10n.helpSupportTopicRequired : null,
                    ),
                    SizedBox(height: spacing.md),
                    TextFormField(
                      controller: _messageController,
                      minLines: 5,
                      maxLines: 10,
                      maxLength: SupportTicket.maxMessageLength,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l10n.helpSupportMessageLabel,
                        hintText: l10n.helpSupportMessageHint,
                        alignLabelWithHint: true,
                      ),
                      validator: (value) => (value ?? '').trim().isEmpty
                          ? l10n.helpSupportMessageRequired
                          : null,
                    ),
                  ],
                ),
              ),
              SizedBox(height: spacing.sm),
              BlocBuilder<SupportFormBloc, SupportFormState>(
                buildWhen: (previous, current) =>
                    previous.attachment != current.attachment ||
                    (previous is SupportFormSubmitInProgress) !=
                        (current is SupportFormSubmitInProgress),
                builder: (context, state) {
                  final busy = state is SupportFormSubmitInProgress;
                  final attachment = state.attachment;
                  if (attachment == null) {
                    return OutlinedButton.icon(
                      onPressed: busy ? null : _attachScreenshot,
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(l10n.helpSupportAttachScreenshot),
                    );
                  }
                  return AttachmentPreview(
                    image: attachment,
                    onRemove: busy
                        ? null
                        : () => context.read<SupportFormBloc>().add(
                            const SupportFormAttachmentRemoved(),
                          ),
                  );
                },
              ),
              SizedBox(height: spacing.lg),
              BlocSelector<SupportFormBloc, SupportFormState, bool>(
                selector: (state) => state is SupportFormSubmitInProgress,
                builder: (context, busy) => SubmitButton(
                  label: l10n.helpSupportSend,
                  isLoading: busy,
                  onPressed: busy ? null : _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _topicLabel(SupportTopic topic, AppLocalizations l10n) =>
      switch (topic) {
        SupportTopic.tripTracking => l10n.helpSupportTopicTripTracking,
        SupportTopic.fuelOrExpenses => l10n.helpSupportTopicFuelOrExpenses,
        SupportTopic.account => l10n.helpSupportTopicAccount,
        SupportTopic.other => l10n.helpSupportTopicOther,
      };
}
