import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/failure_message.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../../../core/utils/snackbar.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/submit_button.dart';
import '../../domain/entities/active_trip.dart';
import '../../domain/entities/location_access.dart';
import '../bloc/trip_recording_bloc.dart';
import '../widgets/trip_figure.dart';
import '../widgets/trip_labels.dart';
import '../widgets/trip_map.dart';

/// The running trip: map, figures and End trip. Before a trip starts it also
/// holds the location permission steps.
class LiveTripPage extends StatefulWidget {
  const LiveTripPage({super.key, required this.isMapAvailable});

  final bool isMapAvailable;

  @override
  State<LiveTripPage> createState() => _LiveTripPageState();
}

class _LiveTripPageState extends State<LiveTripPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => _add(const TripPermissionRechecked()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _add(TripRecordingActionEvent event) =>
      context.read<TripRecordingBloc>().add(event);

  /// Opened from the notification there is nothing to go back to.
  void _close() =>
      context.canPop() ? context.pop() : context.goNamed(AppRouteNames.home);

  Future<void> _discard() async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.tripDiscardTitle,
      message: l10n.tripDiscardMessage,
      confirmLabel: l10n.tripDiscardAction,
    );
    if (confirmed && mounted) _add(const TripDiscardRequested());
  }

  void _listen(BuildContext context, TripRecordingState state) {
    final l10n = context.l10n;
    switch (state) {
      case TripSaveSuccess():
        context.showAppSnackBar(l10n.tripSaved);
        _close();
      case TripDiscardSuccess():
        context.showAppSnackBar(l10n.tripDiscarded);
        _close();
      case TripInProgress(:final failure?) || TripStartFailure(:final failure):
        context.showAppSnackBar(failure.localizedMessage(l10n));
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: _close),
        title: Text(l10n.tripLiveTitle),
      ),
      body: SafeArea(
        child: BlocConsumer<TripRecordingBloc, TripRecordingState>(
          listener: _listen,
          builder: (context, state) => switch (state) {
            TripRecordingInitial() ||
            TripStartInProgress() => const LoadingView(),
            TripIdle() || TripStartFailure() => EmptyView(
              message: l10n.tripNone,
              icon: Icons.route_outlined,
              actionLabel: l10n.tripStartAction,
              onAction: () => _add(const TripStartRequested()),
            ),
            TripSaveSuccess() ||
            TripDiscardSuccess() => const SizedBox.shrink(),
            TripPermissionExplanation() => _Permission(
              title: l10n.tripPermissionTitle,
              message: l10n.tripPermissionExplanation,
              actionLabel: l10n.tripPermissionContinue,
              onAction: () => _add(const TripPermissionRequested()),
            ),
            TripPermissionBlocked(:final access) => _Permission(
              title: l10n.tripPermissionTitle,
              message: switch (access) {
                LocationAccess.imprecise => l10n.tripLocationImprecise,
                LocationAccess.serviceOff => l10n.tripLocationOff,
                _ => l10n.tripLocationDenied,
              },
              actionLabel: l10n.tripOpenSettings,
              onAction: () => _add(const TripPermissionSettingsOpened()),
            ),
            TripInProgress(:final trip, :final isBusy) => _live(trip, isBusy),
          },
        ),
      ),
    );
  }

  Widget _live(ActiveTrip trip, bool isBusy) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final spacing = context.spacing;
    final (status, note) = switch (trip.status) {
      ActiveTripStatus.recording => (
        l10n.tripRecording,
        l10n.tripRecordingHint,
      ),
      ActiveTripStatus.interrupted => (
        l10n.tripInterrupted,
        l10n.tripInterruptedMessage,
      ),
      ActiveTripStatus.unsaved => (l10n.tripUnsaved, l10n.tripUnsavedMessage),
    };

    return LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          Expanded(
            child: TripMap(
              route: trip.route,
              isAvailable: widget.isMapAvailable,
              followsEnd: true,
              unavailableMessage: l10n.tripMapUnavailable,
              emptyMessage: l10n.tripMapWaiting,
            ),
          ),
          // Scrolls on small screens and with large text.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.7),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(spacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.homeActivitySubtitle(status, trip.vehicleName),
                    style: theme.textTheme.titleSmall,
                  ),
                  SizedBox(height: spacing.sm),
                  Wrap(
                    spacing: spacing.lg,
                    runSpacing: spacing.sm,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      TripFigure(
                        label: l10n.tripDistanceLabel,
                        value: l10n.tripDistanceKm(trip.distanceKm),
                      ),
                      TripFigure(
                        label: l10n.tripDurationLabel,
                        value: tripDurationLabel(trip.duration, l10n),
                      ),
                      TripFigure(
                        label: l10n.tripAverageSpeedLabel,
                        value: l10n.tripSpeedKmh(trip.averageSpeedKmh.round()),
                      ),
                    ],
                  ),
                  SizedBox(height: spacing.md),
                  SubmitButton(
                    label: trip.status == ActiveTripStatus.unsaved
                        ? l10n.tripSaveAction
                        : l10n.tripEndAction,
                    isLoading: isBusy,
                    onPressed: isBusy
                        ? null
                        : () => _add(const TripEndRequested()),
                  ),
                  if (trip.status == ActiveTripStatus.interrupted)
                    TextButton(
                      onPressed: isBusy
                          ? null
                          : () => _add(const TripResumeRequested()),
                      child: Text(l10n.tripResumeAction),
                    ),
                  TextButton(
                    onPressed: isBusy ? null : _discard,
                    child: Text(l10n.tripDiscardAction),
                  ),
                  Text(
                    note,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Permission extends StatelessWidget {
  const _Permission({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spacing = context.spacing;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(spacing.lg),
        child: Column(
          children: [
            Icon(
              Icons.location_on_outlined,
              size: spacing.xl * 2,
              color: theme.colorScheme.secondary,
            ),
            SizedBox(height: spacing.md),
            Text(title, style: theme.textTheme.titleLarge),
            SizedBox(height: spacing.sm),
            Text(message, textAlign: TextAlign.center),
            SizedBox(height: spacing.lg),
            FilledButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
