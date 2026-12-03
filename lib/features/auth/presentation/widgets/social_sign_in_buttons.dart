import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/social_provider.dart';

/// "Continue with Google", Sign in with Apple (iOS only) and the terms notice
/// that applies to both.
class SocialSignInButtons extends StatelessWidget {
  const SocialSignInButtons({
    super.key,
    required this.inProgress,
    required this.enabled,
    required this.onSelected,
    required this.onTermsTap,
    required this.onPrivacyTap,
  });

  /// The provider being signed in with, which shows a spinner.
  final SocialProvider? inProgress;

  /// `false` while any sign-in is running.
  final bool enabled;

  final ValueChanged<SocialProvider> onSelected;
  final VoidCallback onTermsTap;
  final VoidCallback onPrivacyTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final spacing = context.spacing;
    const spinner = SizedBox.square(
      dimension: 18,
      child: CircularProgressIndicator(strokeWidth: 2),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          icon: inProgress == SocialProvider.google
              ? spinner
              : const Icon(Icons.account_circle_outlined),
          label: Text(l10n.authContinueWithGoogle),
          onPressed: enabled ? () => onSelected(SocialProvider.google) : null,
        ),
        if (defaultTargetPlatform == TargetPlatform.iOS) ...[
          SizedBox(height: spacing.md),
          if (inProgress == SocialProvider.apple)
            const Center(child: spinner)
          else
            // Apple's guidelines fix the colours: black on light screens,
            // white on dark ones.
            SignInWithAppleButton(
              text: l10n.authSignInWithApple,
              style: theme.brightness == Brightness.dark
                  ? SignInWithAppleButtonStyle.white
                  : SignInWithAppleButtonStyle.black,
              onPressed: enabled
                  ? () => onSelected(SocialProvider.apple)
                  : null,
            ),
        ],
        SizedBox(height: spacing.sm),
        Text(
          l10n.authSocialTermsNotice,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: spacing.sm,
          children: [
            TextButton(onPressed: onTermsTap, child: Text(l10n.authTermsLink)),
            TextButton(
              onPressed: onPrivacyTap,
              child: Text(l10n.authPrivacyLink),
            ),
          ],
        ),
      ],
    );
  }
}
