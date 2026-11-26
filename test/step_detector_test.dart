import 'dart:math' as math;

import 'package:findora/models/sensor_models.dart';
import 'package:findora/services/pdr_service.dart';
import 'package:flutter_test/flutter_test.dart';

int _count(double Function(int i) magAt, int samples) {
  final d = StepDetector();
  var steps = 0;
  for (var i = 0; i < samples; i++) {
    if (d.process(i * 20, Vec3(0, 0, magAt(i)))) steps++;
  }
  return steps;
}

void main() {
  group('StepDetector', () {
    test('counts steps of a regular 1.8 Hz walking signal', () {
      // 10 s at 50 Hz -> ~18 steps.
      final n = _count((i) => 9.81 + 3.0 * math.sin(2 * math.pi * 1.8 * i * 0.02), 500);
      expect(n, inInclusiveRange(16, 19));
    });

    test('ignores a stationary phone with sensor noise', () {
      final r = math.Random(42);
      final n = _count((i) => 9.81 + (r.nextDouble() - 0.5) * 0.6, 1000);
      expect(n, 0);
    });

    test('rejects high-frequency low-amplitude vibration (10 Hz)', () {
      final n = _count((i) => 9.81 + 1.0 * math.sin(2 * math.pi * 10 * i * 0.02), 500);
      expect(n, 0);
    });

    test('enforces a minimum interval between steps', () {
      // 5 Hz large oscillation: faster than any plausible walking cadence
      // limit (300 ms) -> at most one step per 300 ms.
      final n = _count((i) => 9.81 + 4.0 * math.sin(2 * math.pi * 5 * i * 0.02), 500);
      expect(n, lessThanOrEqualTo(10000 ~/ 300));
    });
  });
}
