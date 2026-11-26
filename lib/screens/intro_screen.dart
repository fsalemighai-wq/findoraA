import 'package:flutter/material.dart';

import '../controllers/app_scope.dart';
import '../utils/theme.dart';

/// Screen 1: start / introduction.
class IntroScreen extends StatelessWidget {
  const IntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: FindoraColors.navy,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Icon(Icons.local_parking, color: Colors.white, size: 56),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Findora',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 34, fontWeight: FontWeight.w800, color: FindoraColors.navy)),
              const SizedBox(height: 8),
              const Text('خودروی خود را در پارکینگ مسقف پیدا کنید',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: FindoraColors.blueGray)),
              const SizedBox(height: 32),
              const _Point(Icons.wifi_off, 'بدون GPS و بدون اینترنت کار می‌کند'),
              const _Point(Icons.directions_walk, 'با حسگرهای گوشی، قدم‌ها و جهت شما را دنبال می‌کند'),
              const _Point(Icons.explore, 'مسیر بازگشت به خودرو را زنده نشان می‌دهد'),
              const SizedBox(height: 16),
              const Text(
                'نسخه اول فقط برای یک طبقه مسطح است. دقت بازگشت به شرایط گوشی و '
                'محیط بستگی دارد و تضمین‌شده نیست.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: FindoraColors.blueGray, height: 1.6),
              ),
              const Spacer(),
              FilledButton(
                // The root widget switches to the home screen when introSeen flips.
                onPressed: c.markIntroSeen,
                child: const Text('شروع'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Icon(icon, color: FindoraColors.navy),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 15, height: 1.5))),
      ]),
    );
  }
}
