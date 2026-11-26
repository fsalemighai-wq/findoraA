import 'dart:math' as math;

import 'package:findora/models/vec2.dart';
import 'package:findora/utils/geo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('angles', () {
    test('wrapPi / wrap2Pi / angleDiff', () {
      expect(wrapPi(3 * math.pi / 2), closeTo(-math.pi / 2, 1e-9));
      expect(wrap2Pi(-math.pi / 2), closeTo(3 * math.pi / 2, 1e-9));
      expect(angleDiff(0.1, 2 * math.pi - 0.1), closeTo(0.2, 1e-9));
      expect(deg2rad(180), closeTo(math.pi, 1e-12));
      expect(rad2deg(math.pi / 2), closeTo(90, 1e-12));
    });
  });

  group('ReturnGuidance', () {
    const user = Vec2(0, 0);

    test('target straight ahead', () {
      final g = ReturnGuidance.compute(user, const Vec2(0, 10), 0);
      expect(g.distanceM, closeTo(10, 1e-9));
      expect(g.relativeRad, closeTo(0, 1e-9));
      expect(g.text, 'مستقیم جلو بروید');
    });

    test('target to the right / left', () {
      final r = ReturnGuidance.compute(user, const Vec2(10, 0), 0);
      expect(r.relativeRad, closeTo(math.pi / 2, 1e-9));
      expect(r.text, 'به راست بپیچید');
      final l = ReturnGuidance.compute(user, const Vec2(-10, 0), 0);
      expect(l.relativeRad, closeTo(-math.pi / 2, 1e-9));
      expect(l.text, 'به چپ بپیچید');
    });

    test('target behind', () {
      final g = ReturnGuidance.compute(user, const Vec2(0, 10), math.pi);
      expect(g.text, 'دور بزنید');
    });

    test('arrival and unknown heading', () {
      expect(ReturnGuidance.compute(user, const Vec2(0, 1), 0).text, 'به خودرو رسیده‌اید');
      final u = ReturnGuidance.compute(user, const Vec2(0, 10), null);
      expect(u.text, 'جهت مشخص نیست');
      expect(u.distanceM, closeTo(10, 1e-9));
    });
  });
}
