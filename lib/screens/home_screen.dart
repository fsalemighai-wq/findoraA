import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../controllers/app_scope.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';
import 'calibration_screen.dart';
import 'map_screen.dart';
import 'navigate_screen.dart';
import 'settings_screen.dart';
import 'slot_picker_screen.dart';

/// Screen 2: home.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    showNoticeIfAny(context, c.notice, c.clearNotice);
    final car = c.car;
    final tracking = c.state == TrackingState.tracking || c.state == TrackingState.paused;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Findora', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'تنظیمات',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (c.userName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('سلام ${c.userName}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            ),
          InfoCard(
            title: 'خودروی ذخیره‌شده',
            child: car == null
                ? const Text('هنوز موقعیتی ثبت نشده است.',
                    style: TextStyle(fontSize: 16))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('جایگاه ${car.slotCode}',
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: FindoraColors.navy)),
                      const SizedBox(height: 4),
                      Text('ثبت‌شده در ${faDateTime(car.savedAtMs)}',
                          style: const TextStyle(color: FindoraColors.blueGray)),
                      if (tracking) ...[
                        const SizedBox(height: 4),
                        Text(
                            c.state == TrackingState.tracking
                                ? 'ردیابی فعال است'
                                : 'ردیابی متوقف است',
                            style: const TextStyle(color: FindoraColors.blueGray)),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          InfoCard(
            title: 'وضعیت حسگرها و ذخیره‌سازی',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SensorStatusBar(health: c.health),
                const SizedBox(height: 10),
                Row(children: [
                  const Icon(Icons.storage_outlined, size: 18, color: FindoraColors.ok),
                  const SizedBox(width: 6),
                  Text(
                      'ذخیره‌سازی محلی فعال است · گام: ${faNum(c.stride * 100)} سانتی‌متر',
                      style: const TextStyle(fontSize: 13)),
                ]),
                if (!c.health.canTrack && c.sensors.running)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: NoticeBanner(
                        text: 'برای ردیابی، شتاب‌سنج و قطب‌نمای گوشی باید فعال باشند. '
                            'اگر گوشی این حسگرها را ندارد، ردیابی ممکن نیست.'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          BigButton(
            label: 'ثبت موقعیت خودرو',
            icon: Icons.local_parking,
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SlotPickerScreen())),
          ),
          const SizedBox(height: 12),
          BigButton(
            label: tracking ? 'ادامه مسیریابی بازگشت' : 'مسیریابی بازگشت به خودرو',
            icon: Icons.navigation_outlined,
            onPressed: car == null
                ? null
                : () async {
                    if (c.state == TrackingState.idle) {
                      final ok = await c.startTracking();
                      if (!ok) return;
                    }
                    if (context.mounted) {
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const NavigateScreen()));
                    }
                  },
          ),
          const SizedBox(height: 12),
          BigButton(
            label: 'نقشه پارکینگ',
            icon: Icons.map_outlined,
            secondary: true,
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const MapScreen())),
          ),
          const SizedBox(height: 12),
          BigButton(
            label: 'کالیبراسیون طول قدم',
            icon: Icons.straighten,
            secondary: true,
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const CalibrationScreen())),
          ),
          if (car != null) ...[
            const SizedBox(height: 12),
            BigButton(
              label: 'پاک کردن موقعیت ذخیره‌شده',
              icon: Icons.delete_outline,
              secondary: true,
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('پاک کردن موقعیت'),
                    content: const Text('موقعیت خودرو و پیشرفت ردیابی حذف شود؟'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('انصراف')),
                      FilledButton(
                          style: FilledButton.styleFrom(minimumSize: const Size(90, 44)),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('پاک شود')),
                    ],
                  ),
                );
                if (ok == true) await c.clearCar();
              },
            ),
          ],
        ],
      ),
    );
  }
}
