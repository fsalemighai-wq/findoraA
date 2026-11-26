import 'dart:convert';
import 'dart:io';

import 'package:findora/models/parking_map.dart';
import 'package:findora/services/map_service.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String> _fromDisk(String path) => File(path).readAsString();

void main() {
  group('offline map loading (sample data)', () {
    late ParkingMap map;

    setUpAll(() async {
      map = await MapService(loader: _fromDisk).load('sample_floor_0');
    });

    test('is flagged as sample data and has 60 slots A1..F10', () {
      expect(map.isSample, isTrue);
      expect(map.slots.length, 60);
      for (final r in 'ABCDEF'.split('')) {
        for (var i = 1; i <= 10; i++) {
          expect(map.slotByCode('$r$i'), isNotNull, reason: '$r$i missing');
        }
      }
      expect(map.rows, ['A', 'B', 'C', 'D', 'E', 'F']);
    });

    test('slots are inside the map and do not overlap', () {
      for (final s in map.slots) {
        expect(s.x - s.w / 2, greaterThanOrEqualTo(0));
        expect(s.x + s.w / 2, lessThanOrEqualTo(map.widthM));
        expect(s.y - s.h / 2, greaterThanOrEqualTo(0));
        expect(s.y + s.h / 2, lessThanOrEqualTo(map.heightM));
      }
      for (var i = 0; i < map.slots.length; i++) {
        for (var j = i + 1; j < map.slots.length; j++) {
          final a = map.slots[i], b = map.slots[j];
          final overlap = (a.x - b.x).abs() < (a.w + b.w) / 2 &&
              (a.y - b.y).abs() < (a.h + b.h) / 2;
          expect(overlap, isFalse, reason: '${a.code} overlaps ${b.code}');
        }
      }
    });

    test('hit-testing maps coordinates to slots', () {
      final c5 = map.slotByCode('C5')!;
      expect(map.slotAt(c5.x, c5.y)?.code, 'C5');
      expect(map.slotAt(0.1, 0.1), isNull);
    });

    test('has lanes, pillars and an entrance', () {
      expect(map.lanes, isNotEmpty);
      expect(map.pillars, isNotEmpty);
      expect(map.entrance.x, greaterThanOrEqualTo(0));
    });
  });

  group('map validation', () {
    Map<String, dynamic> base() => {
          'id': 't',
          'name': 't',
          'widthM': 10.0,
          'heightM': 10.0,
          'slots': [
            {'code': 'A1', 'x': 2.0, 'y': 2.0, 'w': 2.0, 'h': 4.0},
          ],
        };

    test('accepts a minimal valid map', () {
      expect(ParkingMap.fromJson(base()).slots.length, 1);
    });

    test('rejects duplicate slot codes', () {
      final j = base();
      (j['slots'] as List).add({'code': 'A1', 'x': 5.0, 'y': 5.0, 'w': 2.0, 'h': 4.0});
      expect(() => ParkingMap.fromJson(j), throwsFormatException);
    });

    test('rejects empty slot list and slots outside bounds', () {
      final a = base()..['slots'] = [];
      expect(() => ParkingMap.fromJson(a), throwsFormatException);
      final b = base();
      (b['slots'] as List).add({'code': 'A2', 'x': 50.0, 'y': 5.0, 'w': 2.0, 'h': 4.0});
      expect(() => ParkingMap.fromJson(b), throwsFormatException);
    });

    test('rejects structurally broken data', () {
      expect(() => ParkingMap.fromJson({'id': 'x'}), throwsFormatException);
    });

    test('service reports corrupted files and unknown ids as FormatException', () async {
      final svc = MapService(loader: (p) async {
        if (p.endsWith('index.json')) {
          return jsonEncode({
            'maps': [
              {'id': 'bad', 'file': 'bad.json', 'name': 'bad'}
            ]
          });
        }
        return '{ not json';
      });
      expect(() => svc.load('bad'), throwsFormatException);
      expect(() => svc.load('missing'), throwsFormatException);
    });
  });
}
