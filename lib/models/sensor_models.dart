import 'dart:math' as math;

class Vec3 {
  final double x;
  final double y;
  final double z;
  const Vec3(this.x, this.y, this.z);

  static const zero = Vec3(0, 0, 0);

  Vec3 operator +(Vec3 o) => Vec3(x + o.x, y + o.y, z + o.z);
  Vec3 operator -(Vec3 o) => Vec3(x - o.x, y - o.y, z - o.z);
  Vec3 operator *(double k) => Vec3(x * k, y * k, z * k);

  double get norm => math.sqrt(x * x + y * y + z * z);
  double dot(Vec3 o) => x * o.x + y * o.y + z * o.z;
  Vec3 cross(Vec3 o) =>
      Vec3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  /// Moves this vector towards [target] by factor [a] (0..1).
  Vec3 lerpTo(Vec3 target, double a) => this + (target - this) * a;
}

enum SensorKind { accelerometer, gyroscope, magnetometer }

class SensorSample {
  final SensorKind kind;

  /// Monotonic-ish milliseconds (wall clock at receipt).
  final int tMs;
  final Vec3 value;
  const SensorSample(this.kind, this.tMs, this.value);
}

enum SensorState { unknown, ok, stalled, unavailable }

class SensorHealth {
  final SensorState accel;
  final SensorState gyro;
  final SensorState mag;
  const SensorHealth(this.accel, this.gyro, this.mag);

  static const unknown = SensorHealth(
      SensorState.unknown, SensorState.unknown, SensorState.unknown);

  /// Tracking needs accelerometer (steps) and magnetometer (absolute heading).
  /// The gyroscope only improves stability; without it heading is mag-only.
  bool get canTrack =>
      accel == SensorState.ok && mag == SensorState.ok;

  bool get gyroMissing => gyro != SensorState.ok;

  SensorState of(SensorKind k) {
    switch (k) {
      case SensorKind.accelerometer:
        return accel;
      case SensorKind.gyroscope:
        return gyro;
      case SensorKind.magnetometer:
        return mag;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is SensorHealth &&
      other.accel == accel &&
      other.gyro == gyro &&
      other.mag == mag;

  @override
  int get hashCode => Object.hash(accel, gyro, mag);
}
