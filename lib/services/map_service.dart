import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/parking_map.dart';

typedef AssetLoader = Future<String> Function(String path);

/// Loads parking maps from local JSON assets (no network).
///
/// `assets/maps/index.json` lists the available maps:
/// `{"maps":[{"id","file","name","isSample"}]}`.
class MapService {
  MapService({AssetLoader? loader, this.basePath = 'assets/maps'})
      : _loader = loader ?? ((path) => rootBundle.loadString(path));

  final AssetLoader _loader;
  final String basePath;
  final Map<String, ParkingMap> _cache = {};
  List<MapInfo>? _index;

  Future<List<MapInfo>> listMaps() async {
    final cached = _index;
    if (cached != null) return cached;
    try {
      final raw = await _loader('$basePath/index.json');
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final list = (j['maps'] as List).map((e) {
        final m = e as Map<String, dynamic>;
        return MapInfo(
          id: m['id'] as String,
          file: m['file'] as String,
          name: m['name'] as String,
          isSample: (m['isSample'] as bool?) ?? false,
        );
      }).toList();
      _index = list;
      return list;
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('خواندن فهرست نقشه‌ها ممکن نشد: $e');
    }
  }

  Future<ParkingMap> load(String id) async {
    final hit = _cache[id];
    if (hit != null) return hit;
    final index = await listMaps();
    final info = index.where((m) => m.id == id).toList();
    if (info.isEmpty) {
      throw FormatException('نقشه‌ای با شناسه $id پیدا نشد');
    }
    try {
      final raw = await _loader('$basePath/${info.first.file}');
      final map = ParkingMap.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      _cache[id] = map;
      return map;
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('بارگذاری نقشه ناموفق بود: $e');
    }
  }
}
