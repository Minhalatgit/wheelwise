import '../../domain/entities/geo_point.dart';

/// Google's encoded polyline format (5 decimal places, about 1 m).
abstract final class PolylineCodec {
  static const _factor = 1e5;

  static String encode(List<GeoPoint> points) {
    final out = StringBuffer();
    var lastLat = 0;
    var lastLng = 0;
    void write(int delta) {
      var value = delta < 0 ? ~(delta << 1) : delta << 1;
      while (value >= 0x20) {
        out.writeCharCode((0x20 | (value & 0x1f)) + 63);
        value >>= 5;
      }
      out.writeCharCode(value + 63);
    }

    for (final point in points) {
      final lat = (point.latitude * _factor).round();
      final lng = (point.longitude * _factor).round();
      write(lat - lastLat);
      write(lng - lastLng);
      lastLat = lat;
      lastLng = lng;
    }
    return out.toString();
  }

  /// Throws [FormatException] on a truncated string.
  static List<GeoPoint> decode(String encoded) {
    final points = <GeoPoint>[];
    var index = 0;
    int read() {
      var shift = 0;
      var result = 0;
      int chunk;
      do {
        if (index >= encoded.length) {
          throw const FormatException('Truncated polyline');
        }
        chunk = encoded.codeUnitAt(index++) - 63;
        result |= (chunk & 0x1f) << shift;
        shift += 5;
      } while (chunk >= 0x20);
      return result.isOdd ? ~(result >> 1) : result >> 1;
    }

    var lat = 0;
    var lng = 0;
    while (index < encoded.length) {
      lat += read();
      lng += read();
      points.add(GeoPoint(lat / _factor, lng / _factor));
    }
    return points;
  }
}
