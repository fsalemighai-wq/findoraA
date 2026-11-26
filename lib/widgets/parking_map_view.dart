import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/car_position.dart';
import '../models/parking_map.dart';
import '../models/vec2.dart';
import '../utils/theme.dart';

/// 2D floor plan drawn with CustomPainter. North/map +Y is up.
class ParkingMapView extends StatelessWidget {
  const ParkingMapView({
    super.key,
    required this.map,
    this.selectedCode,
    this.car,
    this.user,
    this.userHeadingRad,
    this.trail = const [],
    this.onSlotTap,
  });

  final ParkingMap map;
  final String? selectedCode;
  final CarPosition? car;
  final Vec2? user;
  final double? userHeadingRad;
  final List<Vec2> trail;
  final void Function(String code)? onSlotTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: FindoraColors.white,
        child: AspectRatio(
          aspectRatio: map.widthM / map.heightM,
          child: LayoutBuilder(builder: (context, cons) {
            final scale = cons.maxWidth / map.widthM;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: onSlotTap == null
                  ? null
                  : (d) {
                      final wx = d.localPosition.dx / scale;
                      final wy = map.heightM - d.localPosition.dy / scale;
                      final s = map.slotAt(wx, wy);
                      if (s != null) onSlotTap!(s.code);
                    },
              child: CustomPaint(
                size: cons.biggest,
                painter: _MapPainter(
                  map: map,
                  scale: scale,
                  selectedCode: selectedCode,
                  car: car,
                  user: user,
                  userHeadingRad: userHeadingRad,
                  trail: trail,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.map,
    required this.scale,
    required this.selectedCode,
    required this.car,
    required this.user,
    required this.userHeadingRad,
    required this.trail,
  });

  final ParkingMap map;
  final double scale;
  final String? selectedCode;
  final CarPosition? car;
  final Vec2? user;
  final double? userHeadingRad;
  final List<Vec2> trail;

  Offset _o(double x, double y) => Offset(x * scale, (map.heightM - y) * scale);

  void _text(Canvas canvas, String t, Offset c, double size, Color color,
      {FontWeight w = FontWeight.w500}) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(fontSize: size, color: color, fontWeight: w)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Floor.
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE9ECF1));

    // Lanes.
    final lanePaint = Paint()
      ..color = const Color(0xFFF8F9FB)
      ..strokeCap = StrokeCap.butt;
    for (final l in map.lanes) {
      lanePaint.strokeWidth = l.width * scale;
      canvas.drawLine(_o(l.x1, l.y1), _o(l.x2, l.y2), lanePaint);
    }

    // Slots.
    final fill = Paint()..color = FindoraColors.white;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = FindoraColors.border;
    for (final s in map.slots) {
      final r = Rect.fromCenter(
          center: _o(s.x, s.y), width: s.w * scale, height: s.h * scale);
      final sel = s.code == selectedCode;
      canvas.drawRect(
          r, sel ? (Paint()..color = FindoraColors.blueGray.withValues(alpha: 0.35)) : fill);
      canvas.drawRect(
          r,
          sel
              ? (Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2
                ..color = FindoraColors.navy)
              : stroke);
      _text(canvas, s.code, r.center, math.max(6.5, scale * 0.8),
          sel ? FindoraColors.navy : FindoraColors.blueGray,
          w: sel ? FontWeight.w800 : FontWeight.w500);
    }

    // Pillars.
    final pillar = Paint()..color = FindoraColors.blueGray;
    for (final p in map.pillars) {
      canvas.drawCircle(_o(p.x, p.y), math.max(2.0, p.r * scale), pillar);
    }

    // Entrance.
    final e = _o(map.entrance.x, map.entrance.y);
    canvas.drawCircle(e, 5, Paint()..color = FindoraColors.ok);
    _text(canvas, 'ورود', e + const Offset(0, -12), 9, FindoraColors.ok);

    // Trail.
    if (trail.length > 1) {
      final path = Path()..moveTo(_o(trail.first.x, trail.first.y).dx, _o(trail.first.x, trail.first.y).dy);
      for (final p in trail.skip(1)) {
        final o = _o(p.x, p.y);
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeJoin = StrokeJoin.round
            ..color = FindoraColors.blueGray.withValues(alpha: 0.7));
    }

    // Car P0.
    final c = car;
    if (c != null && c.mapId == map.id) {
      final o = _o(c.x, c.y);
      canvas.drawCircle(o, 11, Paint()..color = FindoraColors.navy);
      canvas.drawCircle(
          o,
          11,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = FindoraColors.white);
      _text(canvas, 'P0', o, 10, FindoraColors.white, w: FontWeight.w800);
    }

    // User.
    final u = user;
    if (u != null) {
      final o = _o(u.x, u.y);
      canvas.drawCircle(o, 12, Paint()..color = const Color(0xFF3B82F6).withValues(alpha: 0.18));
      final h = userHeadingRad;
      if (h != null) {
        // heading clockwise from +Y (up on screen).
        final tip = o + Offset(math.sin(h), -math.cos(h)) * 15;
        final left = o + Offset(math.sin(h - 2.5), -math.cos(h - 2.5)) * 8;
        final right = o + Offset(math.sin(h + 2.5), -math.cos(h + 2.5)) * 8;
        canvas.drawPath(
            Path()
              ..moveTo(tip.dx, tip.dy)
              ..lineTo(left.dx, left.dy)
              ..lineTo(right.dx, right.dy)
              ..close(),
            Paint()..color = const Color(0xFF2563EB));
      }
      canvas.drawCircle(o, 5, Paint()..color = const Color(0xFF2563EB));
      canvas.drawCircle(
          o,
          5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = FindoraColors.white);
    }

    // Sample-data watermark.
    if (map.isSample) {
      _text(canvas, 'داده آزمایشی - نقشه واقعی نیست',
          Offset(size.width / 2, size.height - 8), 9, FindoraColors.bad.withValues(alpha: 0.8));
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => true;
}
