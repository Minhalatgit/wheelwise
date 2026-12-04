import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/image_source_sheet.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/submit_button.dart';
import '../../domain/entities/profile.dart';
import '../bloc/edit_profile_bloc.dart';
import '../widgets/profile_avatar.dart';

/// Edit profile: photo, full name, phone and city; the email is read-only.
/// Pops with `true` after saving.
class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocListener<EditProfileBloc, EditProfileState>(
      listener: (context, state) {
        switch (state) {
          case EditProfileSubmitSuccess():
            context.showAppSnackBar(l10n.profileSaved);
            context.pop(true);
          case EditProfileSubmitFailure(:final failure) ||
              EditProfilePhotoFailure(:final failure):
            context.showAppSnackBar(failure.localizedMessage(l10n));
          default:
            break;
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.profileEditProfile)),
        body: BlocBuilder<EditProfileBloc, EditProfileState>(
          // Build the form once; photo and submit changes rebuild only the
          // widgets that show them.
          buildWhen: (previous, current) =>
              previous is! EditProfileEditing || current is! EditProfileEditing,
          builder: (context, state) => switch (state) {
            EditProfileInitial() ||
            EditProfileLoadInProgress() => const LoadingView(),
            EditProfileLoadFailure(:final failure) => ErrorView(
              failure: failure,
              onRetry: () => context.read<EditProfileBloc>().add(
                const EditProfileStarted(),
              ),
            ),
            EditProfileEditing(:final profile) => _EditProfileForm(
              initial: profile,
            ),
          },
        ),
      ),
    );
  }
}

class _EditProfileForm extends StatefulWidget {
  const _EditProfileForm({required this.initial});

  final Profile initial;

  @override
  State<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<_EditProfileForm> {
  final _phoneFocus = FocusNode();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullName;
  late final TextEditingController _phone;
  late final TextEditingController _city;

  /// Same rule as sign-up: digits, spaces and dashes, optional leading `+`.
  static final _phonePattern = RegExp(r'^\+?[0-9 \-]{7,}$');

  @override
  void initState() {
    super.initState();
    _fullName = TextEditingController(text: widget.initial.fullName);
    _phone = TextEditingController(text: widget.initial.phone ?? '');
    _city = TextEditingController(text: widget.initial.city ?? '');
  }

  @override
  void dispose() {
    _phoneFocus.dispose();
    _fullName.dispose();
    _phone.dispose();
    _city.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<EditProfileBloc>().add(
      EditProfileSubmitted(
        fullName: _fullName.text,
        phone: _phone.text,
        city: _city.text,
      ),
    );
  }

  Future<void> _pickPhoto() async {
    final source = await showImageSourceSheet(context);
    if (source != null && mounted) {
      context.read<EditProfileBloc>().add(EditProfilePhotoPicked(source));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;

    return SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.all(spacing.md),
          children: [
            BlocBuilder<EditProfileBloc, EditProfileState>(
              buildWhen: (previous, current) =>
                  current is EditProfileEditing &&
                  (previous is! EditProfileEditing ||
                      previous.newAvatar != current.newAvatar ||
                      previous.avatarRemoved != current.avatarRemoved ||
                      (previous is EditProfileSubmitInProgress) !=
                          (current is EditProfileSubmitInProgress)),
              builder: (context, state) {
                if (state is! EditProfileEditing) return const SizedBox();
                return _PhotoSection(
                  state: state,
                  name: widget.initial.fullName,
                  onPick: _pickPhoto,
                  onRemove: () => context.read<EditProfileBloc>().add(
                    const EditProfilePhotoRemoved(),
                  ),
                );
              },
            ),
            SizedBox(height: spacing.lg),
            TextFormField(
              controller: _fullName,
              // Past the read-only email.
              onEditingComplete: _phoneFocus.requestFocus,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              inputFormatters: [
                LengthLimitingTextInputFormatter(Profile.maxFullNameLength),
              ],
              decoration: InputDecoration(labelText: l10n.profileFullNameLabel),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? l10n.profileFullNameRequired
                  : null,
            ),
            SizedBox(height: spacing.md),
            TextFormField(
              initialValue: widget.initial.email,
              readOnly: true,
              enableInteractiveSelection: true,
              decoration: InputDecoration(
                labelText: l10n.profileEmailLabel,
                helperText: l10n.profileEmailReadOnly,
                suffixIcon: const Icon(Icons.lock_outline_rounded),
              ),
            ),
            SizedBox(height: spacing.md),
            TextFormField(
              controller: _phone,
              focusNode: _phoneFocus,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.telephoneNumber],
              inputFormatters: [
                LengthLimitingTextInputFormatter(Profile.maxPhoneLength),
              ],
              decoration: InputDecoration(
                labelText: l10n.profilePhoneLabel,
                hintText: l10n.profilePhoneHint,
              ),
              validator: (value) {
                final phone = (value ?? '').trim();
                return phone.isEmpty || _phonePattern.hasMatch(phone)
                    ? null
                    : l10n.profilePhoneInvalid;
              },
            ),
            SizedBox(height: spacing.md),
            TextFormField(
              controller: _city,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.addressCity],
              inputFormatters: [
                LengthLimitingTextInputFormatter(Profile.maxCityLength),
              ],
              decoration: InputDecoration(
                labelText: l10n.profileCityLabel,
                hintText: l10n.profileCityHint,
              ),
              onFieldSubmitted: (_) => _submit(),
            ),
            SizedBox(height: spacing.lg),
            BlocSelector<EditProfileBloc, EditProfileState, bool>(
              selector: (state) => state is EditProfileSubmitInProgress,
              builder: (context, busy) => SubmitButton(
                label: l10n.profileSave,
                isLoading: busy,
                onPressed: busy ? null : _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The photo (picked, saved, or initials) with Change / Remove buttons.
class _PhotoSection extends StatelessWidget {
  const _PhotoSection({
    required this.state,
    required this.name,
    required this.onPick,
    required this.onRemove,
  });

  final EditProfileEditing state;
  final String name;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  static const _compactButton = Size(0, 44);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final busy = state is EditProfileSubmitInProgress;
    final hasPhoto = state.hasPhoto;

    return Column(
      children: [
        ProfileAvatar(
          name: name,
          bytes: state.newAvatar?.bytes,
          imageUrl: state.avatarRemoved ? null : state.profile.avatarUrl,
          radius: 44,
        ),
        SizedBox(height: spacing.sm),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: spacing.sm,
          runSpacing: spacing.xs,
          children: [
            OutlinedButton.icon(
              onPressed: busy ? null : onPick,
              // The theme's buttons are full width; this one is compact.
              style: OutlinedButton.styleFrom(minimumSize: _compactButton),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(
                hasPhoto ? l10n.profileChangePhoto : l10n.profileAddPhoto,
              ),
            ),
            if (hasPhoto)
              TextButton(
                onPressed: busy ? null : onRemove,
                child: Text(l10n.profileRemovePhoto),
              ),
          ],
        ),
      ],
    );
  }
}
