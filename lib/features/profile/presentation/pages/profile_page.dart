import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../notifications/presentation/bloc/notification_badge_bloc.dart';
import '../../../notifications/presentation/widgets/notification_menu_tile.dart';
import '../../../theme/presentation/bloc/theme_bloc.dart';
import '../../domain/entities/profile.dart';
import '../bloc/profile_bloc.dart';
import '../widgets/appearance_sheet.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/profile_menu_section.dart';

/// The Profile tab: the user's photo, name and email, and the account and
/// help menu.
///
/// The menu works even when the profile fails to load, so the user can
/// always log out or delete the account. Log out goes through the app-wide
/// [AuthBloc]; Appearance through the app-wide [ThemeBloc].
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.appVersion});

  /// Shown at the bottom, e.g. "Wheelwise v1.0.0".
  final String appVersion;

  Future<void> _openEditProfile(BuildContext context) async {
    final saved = await context.pushNamed<bool>(AppRouteNames.editProfile);
    if (saved == true && context.mounted) {
      context.read<ProfileBloc>().add(const ProfileRefreshed());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final spacing = context.spacing;
    final themeMode = context.select((ThemeBloc bloc) => bloc.state.mode);

    return MultiBlocListener(
      listeners: [
        BlocListener<ProfileBloc, ProfileState>(
          listenWhen: (_, current) => current is ProfileRefreshFailure,
          listener: (context, state) {
            if (state case ProfileRefreshFailure(:final failure)) {
              context.showAppSnackBar(failure.localizedMessage(l10n));
            }
          },
        ),
        BlocListener<AuthBloc, AuthState>(
          listenWhen: (_, current) => current is AuthSignOutFailure,
          listener: (context, state) {
            if (state case AuthSignOutFailure(:final failure)) {
              context.showAppSnackBar(failure.localizedMessage(l10n));
            }
          },
        ),
        BlocListener<ThemeBloc, ThemeState>(
          listenWhen: (_, current) => current is ThemeUpdateFailure,
          listener: (context, state) {
            if (state case ThemeUpdateFailure(:final failure)) {
              context.showAppSnackBar(failure.localizedMessage(l10n));
            }
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.profileTitle)),
        body: RefreshIndicator.adaptive(
          onRefresh: () async {
            context.read<ProfileBloc>().add(const ProfileRefreshed());
            context.read<NotificationBadgeBloc>().add(
              const NotificationBadgeRequested(),
            );
          },
          child: ListView(
            padding: EdgeInsets.all(spacing.md),
            children: [
              BlocBuilder<ProfileBloc, ProfileState>(
                builder: (context, state) => switch (state) {
                  ProfileInitial() || ProfileLoadInProgress() => const Card(
                    margin: EdgeInsets.zero,
                    child: SizedBox(
                      height: 88,
                      child: Center(
                        child: CircularProgressIndicator.adaptive(),
                      ),
                    ),
                  ),
                  ProfileLoadFailure(:final failure) => Card(
                    margin: EdgeInsets.zero,
                    child: ErrorView(
                      failure: failure,
                      onRetry: () => context.read<ProfileBloc>().add(
                        const ProfileRequested(),
                      ),
                    ),
                  ),
                  ProfileLoaded(:final profile) => _ProfileHeader(
                    profile: profile,
                    onTap: () => _openEditProfile(context),
                  ),
                },
              ),
              SizedBox(height: spacing.lg),
              ProfileMenuSection(
                title: l10n.profileSectionAccount,
                children: [
                  ProfileMenuTile(
                    icon: Icons.person_outline_rounded,
                    label: l10n.profileEditProfile,
                    onTap: () => _openEditProfile(context),
                  ),
                  const NotificationMenuTile(),
                  ProfileMenuTile(
                    icon: Icons.route_outlined,
                    label: l10n.tripSettingsTitle,
                    onTap: () => context.pushNamed(AppRouteNames.tripSettings),
                  ),
                  ProfileMenuTile(
                    icon: Icons.contrast_rounded,
                    label: l10n.profileAppearance,
                    value: appThemeModeLabel(themeMode, l10n),
                    onTap: () => showAppearanceSheet(context),
                  ),
                ],
              ),
              SizedBox(height: spacing.lg),
              ProfileMenuSection(
                title: l10n.profileSectionHelp,
                children: [
                  ProfileMenuTile(
                    icon: Icons.help_outline_rounded,
                    label: l10n.profileFaqs,
                    onTap: () => context.pushNamed(AppRouteNames.faqs),
                  ),
                  ProfileMenuTile(
                    icon: Icons.mail_outline_rounded,
                    label: l10n.profileContactSupport,
                    onTap: () => context.pushNamed(AppRouteNames.support),
                  ),
                ],
              ),
              SizedBox(height: spacing.lg),
              ProfileMenuSection(
                children: [
                  ProfileMenuTile(
                    icon: Icons.logout_rounded,
                    label: l10n.profileLogOut,
                    onTap: () => context.read<AuthBloc>().add(
                      const AuthSignOutRequested(),
                    ),
                  ),
                  ProfileMenuTile(
                    icon: Icons.delete_outline_rounded,
                    label: l10n.profileDeleteAccount,
                    destructive: true,
                    onTap: () => context.pushNamed(AppRouteNames.deleteAccount),
                  ),
                ],
              ),
              SizedBox(height: spacing.lg),
              Text(
                l10n.profileAppVersion(appVersion),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Photo, name and email; tapping it opens Edit profile.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile, required this.onTap});

  final Profile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spacing = context.spacing;
    final l10n = context.l10n;
    final name = profile.fullName.trim();

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(spacing.md),
          child: Row(
            children: [
              ProfileAvatar(name: name, imageUrl: profile.avatarUrl),
              SizedBox(width: spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? l10n.profileNoName : name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: spacing.xs),
                    Text(
                      profile.email,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              SizedBox(width: spacing.sm),
              Text(l10n.profileEditShort, style: theme.textTheme.labelLarge),
            ],
          ),
        ),
      ),
    );
  }
}
