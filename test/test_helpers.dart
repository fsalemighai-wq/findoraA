import 'dart:math' as math;

import 'package:findora/models/sensor_models.dart';
import 'package:findora/services/pdr_service.dart';

/// Device lying flat (gravity on +Z), top edge (+Y) pointing in walking
/// direction. Field magnitude ~47 uT. Values are device-frame magnetometer
/// readings for a device whose +Y axis points toward the named direction.
const magNorth = Vec3(0, 25, -40);
const magEast = Vec3(-25, 0, -40);
const magSouth = Vec3(0, -25, -40);
const magWest = Vec3(25, 0, -40);

/// Generates synthetic 50 Hz accelerometer + magnetometer streams.
class Feeder {
  Feeder(this.engine);
  final PdrEngine engine;
  int t = 0;
  static const dtMs = 20;

  void still(int ms, Vec3 mag) {
    for (var i = 0; i < ms ~/ dtMs; i++) {
      _tick(9.81, mag);
    }
  }

  /// Sinusoidal vertical acceleration, one cycle per step.
  void walk(int steps, Vec3 mag, {double f = 1.8, double amp = 3.0}) {
    final n = (steps / f * 1000) ~/ dtMs;
    for (var i = 0; i < n; i++) {
      final s = math.sin(2 * math.pi * f * (i * dtMs / 1000));
      _tick(9.81 + amp * s, mag);
    }
  }

  void _tick(double a, Vec3 mag) {
    t += dtMs;
    engine.feed(SensorSample(SensorKind.accelerometer, t, Vec3(0, 0, a)));
    engine.feed(SensorSample(SensorKind.magnetometer, t, mag));
  }
}
