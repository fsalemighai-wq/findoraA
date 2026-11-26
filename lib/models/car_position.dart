import 'vec2.dart';

/// Saved car location (P0).
class CarPosition {
  final String mapId;
  final String slotCode;
  final double x;
  final double y;
  final int savedAtMs;

  const CarPosition({
    required this.mapId,
    required this.slotCode,
    required this.x,
    required this.y,
    required this.savedAtMs,
  });

  Vec2 get point => Vec2(x, y);

  Map<String, Object?> toMap() => {
        'id': 1,
        'map_id': mapId,
        'slot_code': slotCode,
        'x': x,
        'y': y,
        'saved_at': savedAtMs,
      };

  factory CarPosition.fromMap(Map<String, Object?> m) => CarPosition(
        mapId: m['map_id'] as String,
        slotCode: m['slot_code'] as String,
        x: (m['x'] as num).toDouble(),
        y: (m['y'] as num).toDouble(),
        savedAtMs: (m['saved_at'] as num).toInt(),
      );
}

/// Persisted PDR progress so tracking can be resumed after an interruption.
class PdrSession {
  final double x, y, originX, originY, distanceM;
  final int steps;
  const PdrSession({
    required this.x,
    required this.y,
    required this.originX,
    required this.originY,
    required this.steps,
    required this.distanceM,
  });

  Map<String, Object?> toJson() => {
        'x': x,
        'y': y,
        'ox': originX,
        'oy': originY,
        'steps': steps,
        'dist': distanceM,
      };

  factory PdrSession.fromJson(Map<String, dynamic> j) => PdrSession(
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        originX: (j['ox'] as num).toDouble(),
        originY: (j['oy'] as num).toDouble(),
        steps: (j['steps'] as num).toInt(),
        distanceM: (j['dist'] as num).toDouble(),
      );
}
