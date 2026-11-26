import 'dart:math' as math;

import '../models/sensor_models.dart';
import '../models/vec2.dart';
import '../utils/geo.dart';

/// Peak-based step detector working on accelerometer magnitude
/// (orientation independent).
///
/// Pipeline: |a| -> EMA low-pass -> subtract slow baseline (removes gravity)
/// -> local maximum detection with amplitude, peak-to-trough and minimum
/// interval validation. Thresholds are starting values that must be tuned on
/// real devices.
class StepDetector {
  StepDetector({
    this.threshold = 1.0,
    this.minPeakToTrough = 1.6,
    this.maxPeak = 9.0,
    this.minIntervalMs = 300,
    this.smoothing = 0.25,
    this.baselineRate = 0.02,
  });

  /// Minimum high-passed peak height in m/s^2.
  final double threshold;

  /// Minimum swing between previous valley and peak.
  final double minPeakToTrough;

  /// Peaks above this are treated as shocks/shaking, not steps.
  final double maxPeak;
  final int minIntervalMs;
  final double smoothing;
  final double baselineRate;

  bool _init = false;
  double _smooth = 0;
  double _base = 0;
  double _p1 = 0;
  double _p2 = 0;
  int _p1t = 0;
  int _lastStepMs = -1000000;
  double _trough = 0;

  void reset() {
    _init = false;
    _lastStepMs = -1000000;
    _trough = 0;
    _p1 = 0;
    _p2 = 0;
  }

  /// Feeds one accelerometer sample. Returns true when a step is detected.
  bool process(int tMs, Vec3 acc) {
    final mag = acc.norm;
    if (!_init) {
      _init = true;
      _smooth = mag;
      _base = mag;
      _p1 = 0;
      _p2 = 0;
      _p1t = tMs;
      _trough = 0;
      return false;
    }
    _smooth += smoothing * (mag - _smooth);
    _base += baselineRate * (mag - _base);
    final a = _smooth - _base;

    var step = false;
    final isPeak = _p1 > _p2 && _p1 >= a;
    if (isPeak &&
        _p1 > threshold &&
        _p1 < maxPeak &&
        (_p1 - _trough) >= minPeakToTrough &&
        (_p1t - _lastStepMs) >= minIntervalMs) {
      step = true;
      _lastStepMs = _p1t;
      _trough = a;
    }
    if (a < _trough) _trough = a;
    _p2 = _p1;
    _p1 = a;
    _p1t = tMs;
    return step;
  }
}

/// Magnetic heading estimator: gyroscope integration (smooth, drifts)
/// corrected by tilt-compensated magnetometer heading (noisy, absolute)
/// through a complementary filter.
///
/// Assumes the phone is held roughly flat with the top edge pointing in the
/// walking direction. Heading = azimuth of the device +Y axis, radians,
/// clockwise from magnetic north, range [0, 2*pi).
class HeadingEstimator {
  HeadingEstimator({
    this.fusedAlpha = 0.01,
    this.magOnlyAlpha = 0.15,
    this.minFieldUt = 20.0,
    this.maxFieldUt = 80.0,
  });

  /// Per-magnetometer-sample correction gain when the gyroscope is active.
  final double fusedAlpha;

  /// Gain when no gyroscope data is arriving (magnetometer-only mode).
  final double magOnlyAlpha;

  /// Plausible Earth-field range in microtesla. Outside this the sample is
  /// treated as indoor magnetic disturbance and ignored.
  final double minFieldUt;
  final double maxFieldUt;

  Vec3? _g;
  Vec3? _m;
  double? _heading;
  int _lastGyroMs = -1000000;
  bool _disturbed = false;

  double? get headingRad => _heading;
  bool get hasHeading => _heading != null;
  bool get magneticDisturbance => _disturbed;

  void reset() {
    _g = null;
    _m = null;
    _heading = null;
    _lastGyroMs = -1000000;
    _disturbed = false;
  }

  void onAccel(Vec3 a) {
    final g = _g;
    _g = g == null ? a : g.lerpTo(a, 0.1);
  }

  void onGyro(int tMs, Vec3 w) {
    final dt = (tMs - _lastGyroMs) / 1000.0;
    _lastGyroMs = tMs;
    final h = _heading;
    final g = _g;
    if (h == null || g == null) return;
    if (dt <= 0 || dt > 0.5) return;
    final n = g.norm;
    if (n < 1e-3) return;
    // Rotation rate about the "up" axis. Counter-clockwise (seen from above)
    // is positive for the gyroscope; compass heading is clockwise -> subtract.
    final wUp = w.dot(g * (1.0 / n));
    _heading = wrap2Pi(h - wUp * dt);
  }

  void onMag(int tMs, Vec3 m) {
    final n = m.norm;
    _disturbed = n < minFieldUt || n > maxFieldUt;
    if (_disturbed) return;
    final prev = _m;
    final ms = prev == null ? m : prev.lerpTo(m, 0.3);
    _m = ms;
    final g = _g;
    if (g == null) return;
    final mh = tiltHeading(g, ms);
    if (mh == null) return;
    final h = _heading;
    if (h == null) {
      _heading = mh;
      return;
    }
    final gyroActive = (tMs - _lastGyroMs) < 500;
    final alpha = gyroActive ? fusedAlpha : magOnlyAlpha;
    _heading = wrap2Pi(h + alpha * angleDiff(mh, h));
  }

  /// Tilt-compensated magnetic azimuth of the device +Y axis
  /// (same maths as Android's SensorManager.getRotationMatrix/getOrientation).
  /// [g] is the accelerometer vector (gravity, pointing "up" in device frame).
  static double? tiltHeading(Vec3 g, Vec3 m) {
    final east = m.cross(g);
    final en = east.norm;
    if (en < 0.1 * m.norm * g.norm || en < 1e-6) return null;
    final e = east * (1.0 / en);
    final gn = g * (1.0 / g.norm);
    final north = gn.cross(e);
    return wrap2Pi(math.atan2(e.y, north.y));
  }
}

class PdrSnapshot {
  final Vec2 position;
  final Vec2 origin;

  /// Heading in the map frame (clockwise from map +Y), null if unknown.
  final double? mapHeadingRad;
  final double? magneticHeadingRad;
  final int steps;
  final double distanceM;
  final double strideM;
  final bool running;
  final bool calibrating;
  final int calibrationSteps;
  final bool magneticDisturbance;
  final int stepsWithoutHeading;

  const PdrSnapshot({
    required this.position,
    required this.origin,
    required this.mapHeadingRad,
    required this.magneticHeadingRad,
    required this.steps,
    required this.distanceM,
    required this.strideM,
    required this.running,
    required this.calibrating,
    required this.calibrationSteps,
    required this.magneticDisturbance,
    required this.stepsWithoutHeading,
  });
}

/// Pedestrian dead reckoning engine (pure Dart, no Flutter dependencies).
///
/// On each detected step:
///   X += L * sin(theta),  Y += L * cos(theta)
/// where theta is the map-frame heading (magnetic heading minus the map's
/// north offset), measured clockwise from map +Y; X = map east, Y = map north.
class PdrEngine {
  PdrEngine({
    double strideM = 0.75,
    double northOffsetRad = 0,
    this.boundsW,
    this.boundsH,
    StepDetector? detector,
    HeadingEstimator? heading,
  })  : _stride = strideM,
        northOffsetRad = northOffsetRad,
        detector = detector ?? StepDetector(),
        heading = heading ?? HeadingEstimator();

  final StepDetector detector;
  final HeadingEstimator heading;
  double northOffsetRad;

  /// Optional map size used to clamp the estimate inside the floor plan.
  double? boundsW;
  double? boundsH;

  /// Called whenever a step changes the state.
  void Function()? onChanged;

  double _stride;
  Vec2 _pos = Vec2.zero;
  Vec2 _origin = Vec2.zero;
  int _steps = 0;
  double _dist = 0;
  int _stepsNoHeading = 0;
  bool _running = false;
  bool _calibrating = false;
  int _calSteps = 0;
  final List<Vec2> _trail = [];

  double get strideM => _stride;
  set strideM(double v) => _stride = v.clamp(0.3, 1.3).toDouble();
  bool get running => _running;
  bool get calibrating => _calibrating;
  int get steps => _steps;
  int get calibrationSteps => _calSteps;
  Vec2 get position => _pos;
  List<Vec2> get trail => List.unmodifiable(_trail);

  void start(Vec2 p0) {
    _origin = p0;
    _pos = p0;
    _steps = 0;
    _dist = 0;
    _stepsNoHeading = 0;
    _trail
      ..clear()
      ..add(p0);
    detector.reset();
    _calibrating = false;
    _running = true;
    onChanged?.call();
  }

  void restore({
    required Vec2 origin,
    required Vec2 position,
    required int steps,
    required double distanceM,
  }) {
    _origin = origin;
    _pos = position;
    _steps = steps;
    _dist = distanceM;
    _stepsNoHeading = 0;
    _trail
      ..clear()
      ..add(origin)
      ..add(position);
    _running = false;
    _calibrating = false;
  }

  void pause() {
    _running = false;
    onChanged?.call();
  }

  void resume() {
    detector.reset();
    _running = true;
    onChanged?.call();
  }

  void stop() {
    _running = false;
    _calibrating = false;
  }

  void startCalibration() {
    detector.reset();
    _calSteps = 0;
    _calibrating = true;
    _running = false;
    onChanged?.call();
  }

  void cancelCalibration() {
    _calibrating = false;
    _calSteps = 0;
    onChanged?.call();
  }

  /// Stops counting steps but keeps the count, so the user can enter the
  /// measured distance without further movement changing the result.
  void freezeCalibration() {
    _calibrating = false;
    onChanged?.call();
  }

  /// Finishes calibration. Returns the new stride length (m) or null if too
  /// few steps were detected or the distance is invalid. Does not mutate the
  /// stride when it returns null.
  double? finishCalibration(double measuredDistanceM) {
    _calibrating = false;
    if (_calSteps < 2 || measuredDistanceM <= 0) {
      onChanged?.call();
      return null;
    }
    final s = measuredDistanceM / _calSteps;
    if (s < 0.3 || s > 1.3) {
      onChanged?.call();
      return null;
    }
    _stride = s;
    onChanged?.call();
    return s;
  }

  void feed(SensorSample s) {
    switch (s.kind) {
      case SensorKind.gyroscope:
        heading.onGyro(s.tMs, s.value);
        break;
      case SensorKind.magnetometer:
        heading.onMag(s.tMs, s.value);
        break;
      case SensorKind.accelerometer:
        heading.onAccel(s.value);
        if ((_running || _calibrating) && detector.process(s.tMs, s.value)) {
          _onStep();
        }
        break;
    }
  }

  void _onStep() {
    if (_calibrating) {
      _calSteps++;
      onChanged?.call();
      return;
    }
    final mh = heading.headingRad;
    if (mh == null) {
      _stepsNoHeading++;
      onChanged?.call();
      return;
    }
    final theta = wrapPi(mh - northOffsetRad);
    var nx = _pos.x + _stride * math.sin(theta);
    var ny = _pos.y + _stride * math.cos(theta);
    final w = boundsW;
    final h = boundsH;
    if (w != null) nx = nx.clamp(0.0, w).toDouble();
    if (h != null) ny = ny.clamp(0.0, h).toDouble();
    _pos = Vec2(nx, ny);
    _steps++;
    _dist += _stride;
    _trail.add(_pos);
    if (_trail.length > 2000) _trail.removeRange(1, 501);
    onChanged?.call();
  }

  PdrSnapshot get snapshot {
    final mh = heading.headingRad;
    return PdrSnapshot(
      position: _pos,
      origin: _origin,
      mapHeadingRad: mh == null ? null : wrapPi(mh - northOffsetRad),
      magneticHeadingRad: mh,
      steps: _steps,
      distanceM: _dist,
      strideM: _stride,
      running: _running,
      calibrating: _calibrating,
      calibrationSteps: _calSteps,
      magneticDisturbance: heading.magneticDisturbance,
      stepsWithoutHeading: _stepsNoHeading,
    );
  }
}
