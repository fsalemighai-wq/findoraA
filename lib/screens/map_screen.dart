import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../controllers/app_scope.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';
import '../widgets/parking_map_view.dart';

/// Screen 5: parking map.
class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final map = c.map!;
    final active = c.state == TrackingState.tracking || c.state == TrackingState.paused;

    return Scaffold(
      appBar: AppBar(title: const Text('نقشه پارکینگ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(map.name,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          if (map.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(map.description,
                style: const TextStyle(color: FindoraColors.blueGray, height: 1.5)),
          ],
          if (map.isSample) ...[
            const SizedBox(height: 10),
            const NoticeBanner(text: 'داده آزمایشی؛ نقشه واقعی یک پارکینگ نیست.'),
          ],
          const SizedBox(height: 12),
          ParkingMapView(
            map: map,
            selectedCode: c.selectedSlot,
            car: c.car,
            user: active ? c.snap.position : null,
            userHeadingRad: active ? c.snap.mapHeadingRad : null,
            trail: active ? c.engine.trail : const [],
            onSlotTap: (code) => c.selectSlot(code),
          ),
          const SizedBox(height: 12),
          const InfoCard(
            title: 'راهنما',
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _Legend(Icons.circle, FindoraColors.navy, 'P0 = خودرو'),
                _Legend(Icons.navigation, Color(0xFF2563EB), 'موقعیت شما'),
                _Legend(Icons.circle, FindoraColors.blueGray, 'ستون'),
                _Legend(Icons.square, Color(0xFFF8F9FB), 'مسیر عبور'),
              ],
            ),
          ),
          if (c.selectedSlot != null) ...[
            const SizedBox(height: 12),
            Text('جایگاه انتخاب‌شده: ${c.selectedSlot}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.icon, this.color, this.label);
  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 13)),
      ]);
}
