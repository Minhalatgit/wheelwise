import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/l10n_extension.dart';
import 'terms_linked_text.dart';

/// "By continuing ... you agree to the **Terms** and **Privacy Policy**." as
/// one block of text, where the two bold words open their pages.
class TermsNotice extends StatelessWidget {
  const TermsNotice({
    super.key,
    required this.onTermsTap,
    required this.onPrivacyTap,
  });

  final VoidCallback onTermsTap;
  final VoidCallback onPrivacyTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TermsLinkedText(
      sentence: context.l10n.authSocialTermsNotice,
      onTermsTap: onTermsTap,
      onPrivacyTap: onPrivacyTap,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      linkColor: theme.colorScheme.onSurface,
      textAlign: TextAlign.center,
    );
  }
}
