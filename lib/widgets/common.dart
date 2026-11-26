import 'package:flutter/material.dart';

import '../models/sensor_models.dart';
import '../utils/theme.dart';

class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.secondary = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    return secondary
        ? OutlinedButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label))
        : FilledButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label));
  }
}

class InfoCard extends StatelessWidget {
  const InfoCard({super.key, this.title, required this.child});
  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(title!,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: FindoraColors.blueGray)),
              const SizedBox(height: 10),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

class NoticeBanner extends StatelessWidget {
  const NoticeBanner({super.key, required this.text, this.bad = false});
  final String text;
  final bool bad;

  @override
  Widget build(BuildContext context) {
    final c = bad ? FindoraColors.bad : FindoraColors.warn;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: c, size: 22),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(color: c, height: 1.5))),
        ],
      ),
    );
  }
}

class SensorStatusBar extends StatelessWidget {
  const SensorStatusBar({super.key, required this.health});
  final SensorHealth health;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _chip('شتاب‌سنج', health.accel),
        _chip('ژیروسکوپ', health.gyro),
        _chip('قطب‌نما', health.mag),
      ],
    );
  }

  Widget _chip(String label, SensorState s) {
    late Color c;
    late String t;
    switch (s) {
      case SensorState.ok:
        c = FindoraColors.ok;
        t = 'فعال';
        break;
      case SensorState.stalled:
        c = FindoraColors.warn;
        t = 'قطع‌شده';
        break;
      case SensorState.unavailable:
        c = FindoraColors.bad;
        t = 'در دسترس نیست';
        break;
      case SensorState.unknown:
        c = FindoraColors.blueGray;
        t = 'در حال بررسی';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.4)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.circle, size: 9, color: c),
        const SizedBox(width: 6),
        Text('$label: $t', style: TextStyle(fontSize: 13, color: c)),
      ]),
    );
  }
}

/// Shows and clears the controller's one-shot notice as a SnackBar.
void showNoticeIfAny(BuildContext context, String? notice, VoidCallback clear) {
  if (notice == null) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(notice),
        duration: const Duration(seconds: 5),
      ));
    clear();
  });
}
