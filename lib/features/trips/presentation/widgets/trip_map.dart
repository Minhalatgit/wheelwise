import 'dart:developer';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/theme_extensions.dart';
import '../../../../core/utils/l10n_extension.dart';
import '../../domain/entities/geo_point.dart';

/// Creates the native map view.
typedef MapViewBuilder = Widget Function({
  required Key key,
  required String styleUri,
  required ViewportState viewport,
  required void Function(MapboxMap) onMapCreated,
  required void Function(StyleLoadedEventData) onStyleLoaded,
});

Widget _mapboxView({
  required Key key,
  required String styleUri,
  required ViewportState viewport,
  required void Function(MapboxMap) onMapCreated,
  required void Function(StyleLoadedEventData) onStyleLoaded,
}) => MapWidget(
  key: key,
  styleUri: styleUri,
  viewport: viewport,
  onMapCreated: onMapCreated,
  onStyleLoadedListener: onStyleLoaded,
);

/// A route on a Mapbox map.
///
/// Without an access token ([isAvailable] false) the map view is never
/// created and a placeholder shows. The token itself is set at startup.
class TripMap extends StatefulWidget {
  const TripMap({
    super.key,
    required this.route,
    required this.isAvailable,
    required this.unavailableMessage,
    required this.emptyMessage,
    this.followsEnd = false,
    this.mapViewBuilder = _mapboxView,
  });

  final List<GeoPoint> route;
  final bool isAvailable;
  final String unavailableMessage;

  /// Shown while there is no point to centre on.
  final String emptyMessage;

  /// Keeps the latest point in view (live trip) instead of the whole route.
  final bool followsEnd;

  /// Replaced in widget tests, which have no native map.
  final MapViewBuilder mapViewBuilder;

  @override
  State<TripMap> createState() => _TripMapState();
}

class _TripMapState extends State<TripMap> {
  static const _zoom = 15.0;
  static const _maxFitZoom = 17.0;
  static const _lineWidth = 5.0;
  static const _markerRadius = 7.0;
  static const _markerStrokeWidth = 2.0;
  static const _followDuration = Duration(milliseconds: 500);

  MapboxMap? _map;
  PolylineAnnotationManager? _lines;
  CircleAnnotationManager? _markers;
  Future<void> _drawing = Future<void>.value();

  // Kept across rebuilds: a new viewport would move the camera again and undo
  // the user's panning.
  ViewportState? _viewport;
  Brightness? _brightness;

  static Point _point(GeoPoint p) =>
      Point(coordinates: Position(p.longitude, p.latitude));

  @override
  void didUpdateWidget(TripMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (listEquals(widget.route, oldWidget.route)) return;
    _redraw();
    final end = widget.route.lastOrNull;
    if (widget.followsEnd && end != null && end != oldWidget.route.lastOrNull) {
      _map?.easeTo(
        CameraOptions(center: _point(end)),
        MapAnimationOptions(duration: _followDuration.inMilliseconds),
      );
    }
  }

  ViewportState _initialViewport() {
    final route = widget.route;
    if (widget.followsEnd || route.length < 2) {
      final target = widget.followsEnd ? route.last : route.first;
      return CameraViewportState(center: _point(target), zoom: _zoom);
    }
    return OverviewViewportState(
      geometry: LineString(
        coordinates: [for (final p in route) _point(p).coordinates],
      ),
      geometryPadding: EdgeInsets.all(context.spacing.xl),
      maxZoom: _maxFitZoom,
      animationDuration: Duration.zero,
    );
  }

  void _forgetMap() {
    _map = null;
    _lines = null;
    _markers = null;
  }

  void _onCreated(MapboxMap map) {
    _forgetMap();
    _map = map;
  }

  /// Annotations are set up only once the style has loaded: in release
  /// builds a route drawn earlier never appeared, and a saved trip draws
  /// only once.
  Future<void> _onStyleLoaded(StyleLoadedEventData _) async {
    final map = _map;
    if (map == null || _lines != null) return;
    try {
      await map.scaleBar.updateSettings(ScaleBarSettings(enabled: false));
      // Lines first, so that markers are drawn above the route.
      final lines = await map.annotations.createPolylineAnnotationManager();
      await lines.setLineJoin(LineJoin.ROUND);
      await lines.setLineCap(LineCap.ROUND);
      final markers = await map.annotations.createCircleAnnotationManager();
      // The map may have been replaced (theme change) or removed meanwhile.
      if (!mounted || _map != map) return;
      _lines = lines;
      _markers = markers;
      _redraw();
    } on Exception catch (e, s) {
      log('Could not set up the trip map', error: e, stackTrace: s);
    }
  }

  /// Draws one at a time, so that quick route updates can't interleave.
  void _redraw() => _drawing = _drawing.then((_) => _draw());

  Future<void> _draw() async {
    final lines = _lines;
    final markers = _markers;
    if (!mounted || lines == null || markers == null) return;
    final colors = Theme.of(context).colorScheme;
    final points = widget.route.map(_point).toList();

    CircleAnnotationOptions marker(Point point, Color color) =>
        CircleAnnotationOptions(
          geometry: point,
          circleColor: color.toARGB32(),
          circleRadius: _markerRadius,
          circleStrokeColor: colors.surface.toARGB32(),
          circleStrokeWidth: _markerStrokeWidth,
        );

    try {
      await lines.deleteAll();
      await markers.deleteAll();
      if (points.isEmpty) return;
      if (points.length > 1) {
        await lines.create(
          PolylineAnnotationOptions(
            geometry: LineString(
              coordinates: [for (final p in points) p.coordinates],
            ),
            lineColor: colors.secondary.toARGB32(),
            lineWidth: _lineWidth,
          ),
        );
      }
      await markers.createMulti([
        marker(points.first, colors.primary),
        if (points.length > 1) marker(points.last, colors.error),
      ]);
    } on Exception catch (e, s) {
      log('Could not draw the trip route', error: e, stackTrace: s);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isAvailable || widget.route.isEmpty) {
      _forgetMap();
      _viewport = null;
      return widget.isAvailable
          ? _Placeholder(widget.emptyMessage, Icons.gps_not_fixed_rounded)
          : _Placeholder(widget.unavailableMessage, Icons.map_outlined);
    }

    final brightness = Theme.of(context).brightness;
    if (_viewport == null || brightness != _brightness) {
      // A new map view follows; the old one's managers are gone with it.
      _forgetMap();
      _brightness = brightness;
      _viewport = _initialViewport();
    }
    return Semantics(
      label: context.l10n.tripMapLabel,
      child: widget.mapViewBuilder(
        // The style is only read when the view is created.
        key: ValueKey(brightness),
        styleUri: brightness == Brightness.dark
            ? MapboxStyles.DARK
            : MapboxStyles.LIGHT,
        viewport: _viewport!,
        onMapCreated: _onCreated,
        onStyleLoaded: _onStyleLoaded,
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
