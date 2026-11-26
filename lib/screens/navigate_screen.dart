import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../controllers/app_scope.dart';
import '../utils/format.dart';
import '../utils/geo.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';
import '../widgets/parking_map_view.dart';

/// Screen 6: live return navigation to the car (P0).
class NavigateScreen extends StatelessWidget {
  const NavigateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final map = c.map!;
    final car = c.car;
    showNoticeIfAny(context, c.notice, c.clearNotice);

    if (car == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('مسیریابی بازگشت')),
        body: const Center(child: Text('موقعیتی برای خودرو ثبت نشده است.')),
      );
    }

    final snap = c.snap;
    final g = c.guidance;
    final tracking = c.state == TrackingState.tracking;
    final paused = c.state == TrackingState.paused;
    final arrived = g != null && g.distanceM <= 1.5 && snap.steps > 0;

    return Scaffold(
      appBar: AppBar(title: const Text('مسیریابی بازگشت')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SensorStatusBar(health: c.health),
          const SizedBox(height: 12),
          if (paused)
            const NoticeBanner(text: 'ردیابی متوقف است. برای ادامه دکمه «ادامه» را بزنید.'),
          if (!c.health.canTrack && (tracking || paused))
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: NoticeBanner(
                  bad: true, text: 'حسگر شتاب‌سنج یا قطب‌نما در دسترس نیست.'),
            ),
          if (tracking && snap.mapHeadingRad == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: NoticeBanner(
                  text: 'جهت هنوز مشخص نیست. گوشی را صاف نگه دارید؛ '
                      'قدم‌های بدون جهت محاسبه نمی‌شوند.'),
            ),
          if (snap.magneticDisturbance)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: NoticeBanner(
                  text: 'تداخل مغناطیسی شناسایی شد؛ جهت موقتاً فقط با ژیروسکوپ '
                      'تخمین زده می‌شود و ممکن است منحرف شود.'),
            ),
          if (c.health.gyroMissing && c.health.canTrack)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: NoticeBanner(
                  text: 'ژیروسکوپ فعال نیست؛ جهت فقط با قطب‌نما تخمین زده می‌شود '
                      'و ممکن است نوسان داشته باشد.'),
            ),
          const SizedBox(height: 12),
          InfoCard(
            child: Column(
              children: [
                SizedBox(
                  height: 150,
                  child: Center(
                    child: Transform.rotate(
                      angle: g?.relativeRad ?? 0,
                      child: Icon(
                        arrived ? Icons.check_circle : Icons.navigation,
                        size: 120,
                        color: g == null || snap.mapHeadingRad == null
                            ? FindoraColors.border
                            : FindoraColors.navy,
                      ),
                    ),
                  ),
                ),
                Text(g?.text ?? '—',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  g == null ? '—' : '${faNum(g.distanceM, frac: 1)} متر تا خودرو',
                  style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: FindoraColors.navy),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _Stat('قدم', faNum(snap.steps))),
            const SizedBox(width: 8),
            Expanded(child: _Stat('مسافت طی‌شده', '${faNum(snap.distanceM, frac: 1)} م')),
            const SizedBox(width: 8),
            Expanded(
                child: _Stat(
                    'جهت',
                    snap.magneticHeadingRad == null
                        ? '—'
                        : '${faNum(rad2deg(snap.magneticHeadingRad!), frac: 0)}°')),
          ]),
          const SizedBox(height: 12),
          ParkingMapView(
            map: map,
            car: car,
            user: snap.position,
            userHeadingRad: snap.mapHeadingRad,
            trail: c.engine.trail,
          ),
          const SizedBox(height: 16),
          if (tracking)
            BigButton(
              label: 'توقف موقت',
              icon: Icons.pause_circle_outline,
              onPressed: c.pauseTracking,
            )
          else if (paused)
            BigButton(
              label: 'ادامه مسیریابی',
              icon: Icons.play_circle_outline,
              onPressed: c.resumeTracking,
            ),
          const SizedBox(height: 12),
          BigButton(
            label: arrived ? 'پایان (به خودرو رسیدم)' : 'پایان مسیریابی',
            icon: Icons.flag_outlined,
            secondary: !arrived,
            onPressed: () async {
              await c.stopTracking();
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: 8),
          const Text(
            'تخمین موقعیت با راه‌رفتن دچار خطای انباشته می‌شود. در نزدیکی خودرو '
            'از دید و محیط کمک بگیرید.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: FindoraColors.blueGray, height: 1.6),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(children: [
          Text(value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 12, color: FindoraColors.blueGray)),
        ]),
      ),
    );
  }
}
