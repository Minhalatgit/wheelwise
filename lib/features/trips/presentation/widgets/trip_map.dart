import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/geo_point.dart';

/// A route on a Google map.
///
/// Without an API key ([isAvailable] false) the map view is never created —
/// on iOS creating one without a key crashes — and a placeholder shows.
class TripMap extends StatefulWidget {
  const TripMap({
    super.key,
    required this.route,
    required this.isAvailable,
    required this.unavailableMessage,
    required this.emptyMessage,
    this.followsEnd = false,
  });

  final List<GeoPoint> route;
  final bool isAvailable;
  final String unavailableMessage;

  /// Shown while there is no point to centre on.
  final String emptyMessage;

  /// Keeps the latest point in view (live trip) instead of the whole route.
  final bool followsEnd;

  @override
  State<TripMap> createState() => _TripMapState();
}

class _TripMapState extends State<TripMap> {
  GoogleMapController? _controller;

  static LatLng _latLng(GeoPoint p) => LatLng(p.latitude, p.longitude);

  @override
  void didUpdateWidget(TripMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final end = widget.route.lastOrNull;
    if (widget.followsEnd && end != null && end != oldWidget.route.lastOrNull) {
      _controller?.animateCamera(CameraUpdate.newLatLng(_latLng(end)));
    }
  }

  void _onCreated(GoogleMapController controller) {
    _controller = controller;
    if (widget.followsEnd || widget.route.length < 2) return;
    var south = widget.route.first.latitude;
    var north = south;
    var west = widget.route.first.longitude;
    var east = west;
    for (final p in widget.route) {
      if (p.latitude < south) south = p.latitude;
      if (p.latitude > north) north = p.latitude;
      if (p.longitude < west) west = p.longitude;
      if (p.longitude > east) east = p.longitude;
    }
    controller.moveCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(south, west),
          northeast: LatLng(north, east),
        ),
        context.spacing.xl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isAvailable) {
      return _Placeholder(widget.unavailableMessage, Icons.map_outlined);
    }
    if (widget.route.isEmpty) {
      return _Placeholder(widget.emptyMessage, Icons.gps_not_fixed_rounded);
    }

    final points = widget.route.map(_latLng).toList();
    return Semantics(
      label: context.l10n.tripMapLabel,
      child: GoogleMap(
        initialCameraPosition: CameraPosition(
          target: widget.followsEnd ? points.last : points.first,
          zoom: 15,
        ),
        onMapCreated: _onCreated,
        zoomControlsEnabled: false,
        myLocationButtonEnabled: false,
        polylines: {
          Polyline(
            polylineId: const PolylineId('route'),
            points: points,
            color: Theme.of(context).colorScheme.secondary,
            width: 5,
          ),
        },
        markers: {
          Marker(markerId: const MarkerId('start'), position: points.first),
          if (points.length > 1)
            Marker(markerId: const MarkerId('end'), position: points.last),
        },
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder(this.message, this.icon);

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spacing = context.spacing;
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        // The map area gets short on small screens.
        child: SingleChildScrollView(
          padding: EdgeInsets.all(spacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: theme.colorScheme.onSurfaceVariant),
              SizedBox(height: spacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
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
