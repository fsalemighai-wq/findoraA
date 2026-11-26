import 'package:flutter/material.dart';

import '../controllers/app_scope.dart';
import '../utils/theme.dart';
import '../widgets/common.dart';
import '../widgets/parking_map_view.dart';
import 'save_car_screen.dart';

/// Screen 3: choose floor and parking slot (tap on the map or pick from rows).
class SlotPickerScreen extends StatefulWidget {
  const SlotPickerScreen({super.key});

  @override
  State<SlotPickerScreen> createState() => _SlotPickerScreenState();
}

class _SlotPickerScreenState extends State<SlotPickerScreen> {
  String? _row;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final map = c.map!;
    final rows = map.rows;
    final row = _row ?? (c.selectedSlot != null ? c.selectedSlot!.substring(0, 1) : rows.first);

    return Scaffold(
      appBar: AppBar(title: const Text('انتخاب طبقه و جایگاه')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InfoCard(
            title: 'طبقه',
            child: Row(children: [
              const Icon(Icons.layers_outlined, color: FindoraColors.navy),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(map.floorLabel.isEmpty ? map.name : map.floorLabel,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
            ]),
          ),
          if (map.isSample) ...[
            const SizedBox(height: 10),
            const NoticeBanner(
                text: 'این نقشه داده آزمایشی است و نقشه واقعی هیچ پارکینگی نیست. '
                    'نسخه اول فقط یک طبقه مسطح را پشتیبانی می‌کند.'),
          ],
          const SizedBox(height: 12),
          ParkingMapView(
            map: map,
            selectedCode: c.selectedSlot,
            car: c.car,
            onSlotTap: (code) {
              c.selectSlot(code);
              setState(() => _row = code.substring(0, 1));
            },
          ),
          const SizedBox(height: 16),
          const Text('ردیف', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final r in rows)
                ChoiceChip(
                  label: Text(r, textDirection: TextDirection.ltr),
                  selected: r == row,
                  onSelected: (_) => setState(() => _row = r),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in map.slotsInRow(row))
                SizedBox(
                  width: 62,
                  height: 48,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(62, 48),
                      padding: EdgeInsets.zero,
                      backgroundColor:
                          s.code == c.selectedSlot ? FindoraColors.navy : null,
                      foregroundColor:
                          s.code == c.selectedSlot ? Colors.white : FindoraColors.navy,
                    ),
                    onPressed: () => c.selectSlot(s.code),
                    child: Text(s.code, textDirection: TextDirection.ltr),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          BigButton(
            label: c.selectedSlot == null
                ? 'یک جایگاه انتخاب کنید'
                : 'ادامه با جایگاه ${c.selectedSlot}',
            icon: Icons.arrow_back,
            onPressed: c.selectedSlot == null
                ? null
                : () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const SaveCarScreen())),
          ),
        ],
      ),
    );
  }
}
