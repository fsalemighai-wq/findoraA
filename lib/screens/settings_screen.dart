import 'package:flutter/material.dart';

import '../controllers/app_scope.dart';
import '../utils/format.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';

/// Screen 8: settings.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _name = TextEditingController();
  double? _strideDraft;
  bool _nameLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_nameLoaded) {
      _nameLoaded = true;
      _name.text = AppScope.of(context).userName;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final stride = _strideDraft ?? c.stride;

    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InfoCard(
            title: 'اطلاعات کاربر (فقط روی همین گوشی ذخیره می‌شود)',
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: 'نام',
                    filled: true,
                    fillColor: FindoraColors.lightGray,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(80, 52)),
                onPressed: () async {
                  await c.setUserName(_name.text);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(content: Text('ذخیره شد')));
                  }
                },
                child: const Text('ذخیره'),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          InfoCard(
            title: 'طول قدم',
            child: Column(children: [
              Text('${faNum(stride, frac: 2)} متر',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Slider(
                min: 0.4,
                max: 1.1,
                divisions: 70,
                value: stride.clamp(0.4, 1.1).toDouble(),
                onChanged: (v) => setState(() => _strideDraft = v),
                onChangeEnd: (v) async {
                  await c.setStride(v);
                  if (mounted) setState(() => _strideDraft = null);
                },
              ),
              const Text('برای دقت بهتر از صفحه کالیبراسیون استفاده کنید.',
                  style: TextStyle(fontSize: 12, color: FindoraColors.blueGray)),
            ]),
          ),
          const SizedBox(height: 12),
          InfoCard(
            title: 'نقشه',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final m in c.availableMaps)
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: m.id,
                    groupValue: c.map?.id,
                    title: Text(m.name),
                    subtitle: m.isSample ? const Text('داده آزمایشی') : null,
                    onChanged: (v) {
                      if (v != null) c.changeMap(v);
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          InfoCard(
            title: 'وضعیت حسگرها',
            child: SensorStatusBar(health: c.health),
          ),
          const SizedBox(height: 12),
          const InfoCard(
            title: 'ورود با تلگرام و همگام‌سازی آنلاین',
            child: Text('در فاز بعد به‌صورت ماژول جداگانه اضافه می‌شود. '
                'نسخه فعلی هیچ ارتباط اینترنتی ندارد.',
                style: TextStyle(height: 1.6)),
          ),
          const SizedBox(height: 12),
          const InfoCard(
            title: 'محدودیت‌ها',
            child: Text(
              '• فقط یک طبقه مسطح؛ بدون چندطبقه.\n'
              '• گوشی باید صاف در دست و لبه بالای آن به سمت جلو باشد.\n'
              '• خطا با مسافت انباشته می‌شود؛ هدف آزمایشی بازگشت در ۵۰ تا ۱۰۰ متر، '
              'خطای کمتر از ۳ تا ۵ متر است و دقت تضمین‌شده نیست.\n'
              '• تداخل مغناطیسی ستون‌ها، آهن‌آلات و خودروها جهت را منحرف می‌کند.\n'
              '• نقشه نمونه داده آزمایشی است و نقشه واقعی پارکینگ نیست.\n'
              '• تشخیص خودکار نزدیک‌ترین پارکینگ پیاده‌سازی نشده است (بدون GPS داده‌ای برای آن نیست).',
              style: TextStyle(height: 1.8, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),
          BigButton(
            label: 'پاک کردن موقعیت ذخیره‌شده',
            icon: Icons.delete_outline,
            secondary: true,
            onPressed: c.car == null
                ? null
                : () async {
                    await c.clearCar();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(const SnackBar(content: Text('موقعیت پاک شد')));
                    }
                  },
          ),
          const SizedBox(height: 12),
          BigButton(
            label: 'پاک کردن همه داده‌ها',
            icon: Icons.delete_forever_outlined,
            secondary: true,
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('پاک کردن همه داده‌ها'),
                  content: const Text(
                      'موقعیت خودرو، کالیبراسیون و اطلاعات کاربر حذف می‌شود.'),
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
              if (ok == true) {
                await c.wipeAllData();
                _name.clear();
              }
            },
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text('Findora 0.1.0 (MVP)',
                style: TextStyle(color: FindoraColors.blueGray, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
