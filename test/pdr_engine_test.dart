import 'dart:math' as math;

import 'package:findora/models/sensor_models.dart';
import 'package:findora/models/vec2.dart';
import 'package:findora/services/pdr_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  group('HeadingEstimator', () {
    test('tilt-compensated heading for the four cardinal directions', () {
      const g = Vec3(0, 0, 9.81);
      expect(HeadingEstimator.tiltHeading(g, magNorth)!, closeTo(0, 1e-6));
      expect(HeadingEstimator.tiltHeading(g, magEast)!, closeTo(math.pi / 2, 1e-6));
      expect(HeadingEstimator.tiltHeading(g, magSouth)!, closeTo(math.pi, 1e-6));
      expect(HeadingEstimator.tiltHeading(g, magWest)!, closeTo(3 * math.pi / 2, 1e-6));
    });

    test('gyroscope integration turns heading clockwise for negative Z rate', () {
      final h = HeadingEstimator();
      h.onAccel(const Vec3(0, 0, 9.81));
      h.onMag(0, magNorth);
      expect(h.headingRad, closeTo(0, 1e-6));
      // 90 deg/s clockwise (seen from above) for 1 s, no magnetometer updates.
      for (var i = 1; i <= 50; i++) {
        h.onGyro(i * 20, const Vec3(0, 0, -math.pi / 2));
      }
      // First gyro sample only initialises the clock -> 49 integration steps.
      expect(h.headingRad, closeTo(math.pi / 2 * 49 / 50, 0.05));
    });

    test('magnetic disturbance (field out of range) is ignored and flagged', () {
      final h = HeadingEstimator();
      h.onAccel(const Vec3(0, 0, 9.81));
      h.onMag(0, const Vec3(0, 200, -40));
      expect(h.magneticDisturbance, isTrue);
      expect(h.headingRad, isNull);
      h.onMag(20, magNorth);
      expect(h.magneticDisturbance, isFalse);
      expect(h.headingRad, isNotNull);
    });
  });

  group('PdrEngine coordinates', () {
    test('walking magnetic north increases Y (north offset 0)', () {
      final e = PdrEngine(strideM: 0.75);
      final f = Feeder(e);
      f.still(500, magNorth);
      e.start(const Vec2(10, 10));
      f.walk(20, magNorth);
      expect(e.steps, inInclusiveRange(19, 20));
      expect(e.position.x, closeTo(10, 0.05));
      expect(e.position.y, closeTo(10 + e.steps * 0.75, 0.05));
    });

    test('walking east increases X', () {
      final e = PdrEngine(strideM: 0.75);
      final f = Feeder(e);
      f.still(500, magEast);
      e.start(const Vec2(10, 10));
      f.walk(20, magEast);
      expect(e.position.x, closeTo(10 + e.steps * 0.75, 0.05));
      expect(e.position.y, closeTo(10, 0.05));
    });

    test('map north offset rotates the frame (offset 90 deg: north = -X)', () {
      final e = PdrEngine(strideM: 0.75, northOffsetRad: math.pi / 2);
      final f = Feeder(e);
      f.still(500, magNorth);
      e.start(const Vec2(20, 20));
      f.walk(10, magNorth);
      expect(e.position.x, closeTo(20 - e.steps * 0.75, 0.05));
      expect(e.position.y, closeTo(20, 0.05));
    });

    test('distance = steps x stride', () {
      final e = PdrEngine(strideM: 0.6);
      final f = Feeder(e);
      f.still(500, magNorth);
      e.start(Vec2.zero);
      f.walk(15, magNorth);
      expect(e.snapshot.distanceM, closeTo(e.steps * 0.6, 1e-9));
    });

    test('out-and-back walk returns close to the origin', () {
      final e = PdrEngine(strideM: 0.75);
      final f = Feeder(e);
      f.still(500, magNorth);
      const p0 = Vec2(20, 20);
      e.start(p0);
      f.walk(40, magNorth);
      // Turn around: the estimator converges to the new magnetic heading.
      f.still(2000, magSouth);
      f.walk(40, magSouth);
      expect(e.position.distanceTo(p0), lessThan(1.6));
    });

    test('position is clamped to the map bounds', () {
      final e = PdrEngine(strideM: 0.75, boundsW: 10, boundsH: 10);
      final f = Feeder(e);
      f.still(500, magNorth);
      e.start(const Vec2(5, 9.5));
      f.walk(10, magNorth);
      expect(e.position.y, 10.0);
    });

    test('paused engine does not move; resume continues', () {
      final e = PdrEngine();
      final f = Feeder(e);
      f.still(500, magNorth);
      e.start(const Vec2(5, 5));
      f.walk(5, magNorth);
      final stepsBefore = e.steps;
      e.pause();
      f.walk(10, magNorth);
      expect(e.steps, stepsBefore);
      e.resume();
      f.still(1000, magNorth);
      f.walk(5, magNorth);
      expect(e.steps, greaterThan(stepsBefore));
    });

    test('steps without a known heading are counted separately, not applied', () {
      final e = PdrEngine();
      // No magnetometer data at all.
      for (var i = 0; i < 20; i++) {
        e.feed(SensorSample(SensorKind.accelerometer, i * 20, const Vec3(0, 0, 9.81)));
      }
      e.start(const Vec2(3, 3));
      for (var i = 0; i < 300; i++) {
        final a = 9.81 + 3 * math.sin(2 * math.pi * 1.8 * i * 0.02);
        e.feed(SensorSample(SensorKind.accelerometer, 1000 + i * 20, Vec3(0, 0, a)));
      }
      expect(e.steps, 0);
      expect(e.position, const Vec2(3, 3));
      expect(e.snapshot.stepsWithoutHeading, greaterThan(0));
    });

    test('restore sets the saved progress', () {
      final e = PdrEngine();
      e.restore(
          origin: const Vec2(1, 2),
          position: const Vec2(4, 6),
          steps: 12,
          distanceM: 9.0);
      expect(e.position, const Vec2(4, 6));
      expect(e.steps, 12);
      expect(e.running, isFalse);
    });
  });

  group('Stride calibration', () {
    test('computes stride = distance / counted steps and does not move position', () {
      final e = PdrEngine(strideM: 0.75);
      final f = Feeder(e);
      f.still(500, magNorth);
      e.startCalibration();
      f.walk(5, magNorth);
      final n = e.calibrationSteps;
      expect(n, inInclusiveRange(4, 5));
      expect(e.position, Vec2.zero);
      final s = e.finishCalibration(3.6);
      expect(s, closeTo(3.6 / n, 1e-9));
      expect(e.strideM, closeTo(3.6 / n, 1e-9));
    });

    test('rejects implausible results and keeps the previous stride', () {
      final e = PdrEngine(strideM: 0.75);
      final f = Feeder(e);
      f.still(500, magNorth);
      e.startCalibration();
      f.walk(5, magNorth);
      expect(e.finishCalibration(30), isNull); // > 1.3 m per step
      expect(e.strideM, 0.75);
      e.startCalibration();
      expect(e.finishCalibration(3.0), isNull); // too few steps counted
      expect(e.finishCalibration(0), isNull);
    });
  });
}
