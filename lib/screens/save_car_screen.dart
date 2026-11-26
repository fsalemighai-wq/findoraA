import 'package:flutter/material.dart';

import '../controllers/app_scope.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';
import 'navigate_screen.dart';

/// Screen 4: save the car position (P0).
class SaveCarScreen extends StatefulWidget {
  const SaveCarScreen({super.key});

  @override
  State<SaveCarScreen> createState() => _SaveCarScreenState();
}

class _SaveCarScreenState extends State<SaveCarScreen> {
  bool _saved = false;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final map = c.map!;
    final code = c.selectedSlot ?? c.car?.slotCode;
    final slot = code == null ? null : map.slotByCode(code);
    showNoticeIfAny(context, c.notice, c.clearNotice);

    return Scaffold(
      appBar: AppBar(title: const Text('ثبت موقعیت خودرو')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InfoCard(
            title: 'جایگاه انتخاب‌شده',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(code ?? '-',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        color: FindoraColors.navy)),
                if (slot != null)
                  Text(
                    'نقطه مبدأ P0 = (${faNum(slot.x, frac: 1)}، ${faNum(slot.y, frac: 1)}) متر',
                    style: const TextStyle(color: FindoraColors.blueGray),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const InfoCard(
            title: 'قبل از شروع',
            child: Text(
              '• کنار خودرو بایستید و گوشی را صاف در دست بگیرید؛ لبه بالای گوشی '
              'به سمت جلو (جهت راه رفتن) باشد.\n'
              '• گوشی را در جیب یا کیف نگذارید و در حین مسیر جهت آن را عوض نکنید.\n'
              '• هنگام مسیریابی برنامه را باز نگه دارید.',
              style: TextStyle(height: 1.8),
            ),
          ),
          const SizedBox(height: 16),
          if (!_saved)
            BigButton(
              label: _busy ? 'در حال ذخیره…' : 'ثبت موقعیت خودرو',
              icon: Icons.check_circle_outline,
              onPressed: (_busy || code == null)
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      final ok = await c.saveCar();
                      if (!mounted) return;
                      setState(() {
                        _busy = false;
                        _saved = ok;
                      });
                    },
            )
          else ...[
            const NoticeBanner(text: 'موقعیت خودرو ذخیره شد و بدون اینترنت در دسترس است.'),
            const SizedBox(height: 12),
            BigButton(
              label: 'شروع ردیابی و دور شدن از خودرو',
              icon: Icons.directions_walk,
              onPressed: () async {
                final ok = await c.startTracking();
                if (ok && context.mounted) {
                  Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const NavigateScreen()));
                }
              },
            ),
            const SizedBox(height: 12),
            BigButton(
              label: 'بازگشت به صفحه اصلی',
              icon: Icons.home_outlined,
              secondary: true,
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ],
        ],
      ),
    );
  }
}
