import 'dart:math' as math;
import '../models/vec2.dart';

double deg2rad(double d) => d * math.pi / 180.0;
double rad2deg(double r) => r * 180.0 / math.pi;

/// Wraps to (-pi, pi].
double wrapPi(double a) {
  var x = a % (2 * math.pi); // Dart: result is non-negative for positive divisor
  if (x > math.pi) x -= 2 * math.pi;
  return x;
}

/// Wraps to [0, 2*pi).
double wrap2Pi(double a) => a % (2 * math.pi);

/// Shortest signed difference target - current in (-pi, pi].
double angleDiff(double target, double current) => wrapPi(target - current);

/// Guidance from the user's position back to the car.
class ReturnGuidance {
  final double distanceM;

  /// Absolute bearing to target in map frame (clockwise from map +Y).
  final double bearingRad;

  /// Bearing relative to the user's heading; positive = target is to the right.
  final double relativeRad;
  final String text;

  const ReturnGuidance(this.distanceM, this.bearingRad, this.relativeRad, this.text);

  static ReturnGuidance compute(Vec2 user, Vec2 target, double? headingRad,
      {double arrivalM = 1.5}) {
    final dx = target.x - user.x;
    final dy = target.y - user.y;
    final dist = math.sqrt(dx * dx + dy * dy);
    final bearing = wrap2Pi(math.atan2(dx, dy));
    if (headingRad == null) {
      return ReturnGuidance(dist, bearing, 0, 'جهت مشخص نیست');
    }
    final rel = angleDiff(bearing, headingRad);
    return ReturnGuidance(dist, bearing, rel, describe(rel, dist, arrivalM));
  }

  static String describe(double rel, double dist, double arrivalM) {
    if (dist <= arrivalM) return 'به خودرو رسیده‌اید';
    final d = rad2deg(rel).abs();
    final right = rel > 0;
    if (d < 20) return 'مستقیم جلو بروید';
    if (d < 70) return right ? 'کمی به راست بپیچید' : 'کمی به چپ بپیچید';
    if (d < 130) return right ? 'به راست بپیچید' : 'به چپ بپیچید';
    if (d < 160) return right ? 'به راست و عقب بچرخید' : 'به چپ و عقب بچرخید';
    return 'دور بزنید';
  }
}
