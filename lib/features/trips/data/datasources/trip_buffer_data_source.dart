import 'dart:convert';
import 'dart:io';

import '../../../../core/error/exceptions.dart';
import '../models/track_point_model.dart';
import '../models/trip_session_model.dart';

/// The unfinished trip on disk: a description file and an append-only file
/// of points, so it survives the app being killed. Errors are
/// [CacheException]s.
///
/// On Android the points are written by the service's isolate and read by
/// the app's isolate, so reads only use complete lines.
abstract interface class TripBufferDataSource {
  Future<TripSessionModel?> readSession();

  /// Replaces the description. Points are kept.
  Future<void> writeSession(TripSessionModel session);

  Future<List<TrackPointModel>> readPoints();

  Future<void> appendPoint(TrackPointModel point);

  /// Deletes the description and the points.
  Future<void> clear();
}

final class TripBufferDataSourceImpl implements TripBufferDataSource {
  TripBufferDataSourceImpl(this._directory);

  /// An app-private folder (from `path_provider`).
  final Future<Directory> Function() _directory;

  static const _sessionFile = 'active_trip.json';
  static const _pointsFile = 'active_trip_points.jsonl';

  // What has been parsed so far, so a long trip isn't re-read every second.
  final List<TrackPointModel> _cache = [];
  int _readBytes = 0;
  List<int> _firstLine = const [];

  Future<File> _file(String name) async =>
      File('${(await _directory()).path}/$name');

  @override
  Future<TripSessionModel?> readSession() => _guard(() async {
    final file = await _file(_sessionFile);
    if (!file.existsSync()) return null;
    try {
      return TripSessionModel.fromJson(
        jsonDecode(await file.readAsString()) as Map<String, dynamic>,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  });

  @override
  Future<void> writeSession(TripSessionModel session) => _guard(() async {
    final file = await _file(_sessionFile);
    // Written aside and renamed, so a kill can't leave half a file.
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(session.toJson()), flush: true);
    await temp.rename(file.path);
  });

  @override
  Future<List<TrackPointModel>> readPoints() => _guard(() async {
    final file = await _file(_pointsFile);
    if (!file.existsSync()) {
      _forget();
      return const [];
    }
    final bytes = await file.readAsBytes();
    // A different or shorter file is a new trip.
    if (bytes.length < _readBytes || !_startsWith(bytes, _firstLine)) {
      _forget();
    }
    final end = bytes.lastIndexOf(10) + 1;
    if (end > _readBytes) {
      if (_readBytes == 0) {
        _firstLine = bytes.sublist(0, bytes.indexOf(10) + 1);
      }
      final text = utf8.decode(
        bytes.sublist(_readBytes, end),
        allowMalformed: true,
      );
      for (final line in const LineSplitter().convert(text)) {
        final point = _parse(line);
        if (point != null) _cache.add(point);
      }
      _readBytes = end;
    }
    return List.of(_cache);
  });

  static bool _startsWith(List<int> bytes, List<int> prefix) {
    if (bytes.length < prefix.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[i] != prefix[i]) return false;
    }
    return true;
  }

  /// A line cut off by a kill is skipped.
  static TrackPointModel? _parse(String line) {
    try {
      return TrackPointModel.fromJson(jsonDecode(line) as Map<String, dynamic>);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  @override
  Future<void> appendPoint(TrackPointModel point) => _guard(() async {
    final file = await _file(_pointsFile);
    await file.writeAsString(
      '${jsonEncode(point.toJson())}\n',
      mode: FileMode.append,
      flush: true,
    );
  });

  @override
  Future<void> clear() => _guard(() async {
    for (final name in [_sessionFile, _pointsFile]) {
      final file = await _file(name);
      if (file.existsSync()) await file.delete();
    }
    _forget();
  });

  void _forget() {
    _cache.clear();
    _readBytes = 0;
    _firstLine = const [];
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FileSystemException catch (e) {
      throw CacheException(e.toString());
    }
  }
}
