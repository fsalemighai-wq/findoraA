import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../controllers/app_scope.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';

/// Screen 7: step-length calibration.
///
/// The user walks about 5 straight steps, taps "finish", then enters the real
/// distance walked. stride = distance / counted steps.
class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key});

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  final _dist = TextEditingController();
  bool _counted = false; // counting finished, waiting for distance input
  int _steps = 0;
  String? _result;

  @override
  void dispose() {
    _dist.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final calibrating = c.state == TrackingState.calibrating;
    showNoticeIfAny(context, c.notice, c.clearNotice);

    return Scaffold(
      appBar: AppBar(title: const Text('کالیبراسیون طول قدم')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InfoCard(
            title: 'طول قدم فعلی',
            child: Text('${faNum(c.stride, frac: 2)} متر',
                style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: FindoraColors.navy)),
          ),
          const SizedBox(height: 12),
          const InfoCard(
            title: 'روش کار',
            child: Text(
              '۱. روی یک مسیر صاف، شروع و پایان را با متر یا کاشی‌های مشخص علامت بزنید.\n'
              '۲. «شروع» را بزنید و با گام‌های عادی حدود ۵ قدم مستقیم راه بروید '
              '(گوشی صاف در دست).\n'
              '۳. «پایان قدم‌شماری» را بزنید و فاصله واقعی را به متر وارد کنید.\n'
              'طول قدم = فاصله ÷ تعداد قدم‌های شمرده‌شده.',
              style: TextStyle(height: 1.8),
            ),
          ),
          const SizedBox(height: 12),
          SensorStatusBar(health: c.health),
          const SizedBox(height: 16),
          if (calibrating || _counted)
            InfoCard(
              title: 'قدم‌های شمرده‌شده',
              child: Text(faNum(_counted ? _steps : c.snap.calibrationSteps),
                  style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w800)),
            ),
          const SizedBox(height: 12),
          if (!calibrating && !_counted)
            BigButton(
              label: 'شروع کالیبراسیون',
              icon: Icons.play_arrow,
              onPressed: () {
                final ok = c.beginCalibration();
                if (ok) setState(() => _result = null);
              },
            ),
          if (calibrating && !_counted) ...[
            BigButton(
              label: 'پایان قدم‌شماری',
              icon: Icons.stop,
              onPressed: () {
                final n = c.endCalibrationCounting();
                setState(() {
                  _steps = n;
                  _counted = true;
                });
              },
            ),
            const SizedBox(height: 12),
            BigButton(
              label: 'انصراف',
              icon: Icons.close,
              secondary: true,
              onPressed: c.cancelCalibration,
            ),
          ],
          if (_counted) ...[
            TextField(
              controller: _dist,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: 'فاصله واقعی (متر)',
                helperText: _steps < 2
                    ? 'تعداد قدم کم است؛ دوباره تلاش کنید.'
                    : 'مثال: 3.6',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            BigButton(
              label: 'ذخیره طول قدم',
              icon: Icons.save_outlined,
              onPressed: () async {
                final raw = _dist.text.trim().replaceAll('٫', '.').replaceAll(',', '.');
                final d = double.tryParse(raw);
                if (d == null || d <= 0) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('فاصله معتبر وارد کنید.')));
                  return;
                }
                final s = await c.finishCalibration(d);
                if (!mounted) return;
                setState(() {
                  _counted = false;
                  _dist.clear();
                  _result = s == null
                      ? null
                      : 'طول قدم جدید ذخیره شد: ${faNum(s, frac: 2)} متر';
                });
              },
            ),
            const SizedBox(height: 12),
            BigButton(
              label: 'انصراف',
              icon: Icons.close,
              secondary: true,
              onPressed: () {
                c.cancelCalibration();
                setState(() => _counted = false);
              },
            ),
          ],
          if (_result != null) ...[
            const SizedBox(height: 12),
            NoticeBanner(text: _result!),
          ],
          const SizedBox(height: 12),
          if (!calibrating && !_counted)
            BigButton(
              label: 'بازگشت به مقدار پیش‌فرض (۰٫۷۵ متر)',
              icon: Icons.restart_alt,
              secondary: true,
              onPressed: () => c.setStride(0.75),
            ),
        ],
      ),
    );
  }
}
