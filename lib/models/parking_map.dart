import 'vec2.dart';

class Slot {
  final String code;
  final String row;

  /// Centre of the slot in map metres.
  final double x;
  final double y;
  final double w;
  final double h;
  const Slot(
      {required this.code,
      required this.row,
      required this.x,
      required this.y,
      required this.w,
      required this.h});

  Vec2 get center => Vec2(x, y);

  bool contains(double px, double py) =>
      px >= x - w / 2 && px <= x + w / 2 && py >= y - h / 2 && py <= y + h / 2;

  factory Slot.fromJson(Map<String, dynamic> j) => Slot(
        code: j['code'] as String,
        row: (j['row'] as String?) ?? (j['code'] as String).substring(0, 1),
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        w: (j['w'] as num).toDouble(),
        h: (j['h'] as num).toDouble(),
      );
}

class Lane {
  final double x1, y1, x2, y2, width;
  const Lane(this.x1, this.y1, this.x2, this.y2, this.width);

  factory Lane.fromJson(Map<String, dynamic> j) => Lane(
        (j['x1'] as num).toDouble(),
        (j['y1'] as num).toDouble(),
        (j['x2'] as num).toDouble(),
        (j['y2'] as num).toDouble(),
        (j['width'] as num).toDouble(),
      );
}

class Pillar {
  final double x, y, r;
  const Pillar(this.x, this.y, this.r);

  factory Pillar.fromJson(Map<String, dynamic> j) => Pillar(
        (j['x'] as num).toDouble(),
        (j['y'] as num).toDouble(),
        (j['r'] as num).toDouble(),
      );
}

class ParkingMap {
  final String id;
  final String name;
  final String description;
  final bool isSample;
  final String floorLabel;
  final double widthM;
  final double heightM;

  /// Angle (degrees, clockwise) from magnetic north to the map's +Y axis.
  /// Includes any magnetic declination; the app does not model declination.
  final double northOffsetDeg;
  final Vec2 entrance;
  final List<Slot> slots;
  final List<Lane> lanes;
  final List<Pillar> pillars;

  const ParkingMap({
    required this.id,
    required this.name,
    required this.description,
    required this.isSample,
    required this.floorLabel,
    required this.widthM,
    required this.heightM,
    required this.northOffsetDeg,
    required this.entrance,
    required this.slots,
    required this.lanes,
    required this.pillars,
  });

  Slot? slotByCode(String code) {
    for (final s in slots) {
      if (s.code == code) return s;
    }
    return null;
  }

  Slot? slotAt(double x, double y) {
    for (final s in slots) {
      if (s.contains(x, y)) return s;
    }
    return null;
  }

  List<String> get rows {
    final r = <String>[];
    for (final s in slots) {
      if (!r.contains(s.row)) r.add(s.row);
    }
    return r;
  }

  List<Slot> slotsInRow(String row) {
    final l = slots.where((s) => s.row == row).toList();
    l.sort((a, b) => a.x.compareTo(b.x));
    return l;
  }

  /// Parses and validates a map. Throws [FormatException] on bad data.
  factory ParkingMap.fromJson(Map<String, dynamic> j) {
    try {
      final w = (j['widthM'] as num).toDouble();
      final h = (j['heightM'] as num).toDouble();
      if (w <= 0 || h <= 0) {
        throw const FormatException('ابعاد نقشه نامعتبر است');
      }
      final slots = (j['slots'] as List)
          .map((e) => Slot.fromJson(e as Map<String, dynamic>))
          .toList();
      if (slots.isEmpty) {
        throw const FormatException('نقشه هیچ جایگاهی ندارد');
      }
      final seen = <String>{};
      for (final s in slots) {
        if (!seen.add(s.code)) {
          throw FormatException('کد جایگاه تکراری: ${s.code}');
        }
        if (s.x < 0 || s.x > w || s.y < 0 || s.y > h) {
          throw FormatException('جایگاه ${s.code} خارج از محدوده نقشه است');
        }
      }
      final ent = (j['entrance'] as Map<String, dynamic>?) ??
          <String, dynamic>{'x': 0, 'y': 0};
      return ParkingMap(
        id: j['id'] as String,
        name: j['name'] as String,
        description: (j['description'] as String?) ?? '',
        isSample: (j['isSample'] as bool?) ?? false,
        floorLabel: (j['floorLabel'] as String?) ?? '',
        widthM: w,
        heightM: h,
        northOffsetDeg: ((j['northOffsetDeg'] as num?) ?? 0).toDouble(),
        entrance: Vec2((ent['x'] as num).toDouble(), (ent['y'] as num).toDouble()),
        slots: slots,
        lanes: ((j['lanes'] as List?) ?? [])
            .map((e) => Lane.fromJson(e as Map<String, dynamic>))
            .toList(),
        pillars: ((j['pillars'] as List?) ?? [])
            .map((e) => Pillar.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('ساختار فایل نقشه نامعتبر است: $e');
    }
  }
}

class MapInfo {
  final String id;
  final String file;
  final String name;
  final bool isSample;
  const MapInfo(
      {required this.id,
      required this.file,
      required this.name,
      required this.isSample});
}
