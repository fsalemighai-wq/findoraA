import 'dart:io';

import 'package:findora/models/car_position.dart';
import 'package:findora/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Needs the native SQLite library on the machine running the tests
// (Linux: libsqlite3, macOS/Windows: bundled or sqlite3.dll).
void main() {
  setUpAll(() => sqfliteFfiInit());

  const car = CarPosition(
      mapId: 'sample_floor_0', slotCode: 'C5', x: 18.75, y: 26.5, savedAtMs: 1700000000000);

  Future<StorageService> mem() =>
      StorageService.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);

  test('saves, loads, overwrites and clears the car position', () async {
    final s = await mem();
    expect(await s.loadCar(), isNull);
    await s.saveCar(car);
    final r = (await s.loadCar())!;
    expect(r.slotCode, 'C5');
    expect(r.x, 18.75);
    expect(r.y, 26.5);
    expect(r.mapId, 'sample_floor_0');
    expect(r.savedAtMs, 1700000000000);

    await s.saveCar(CarPosition(
        mapId: 'sample_floor_0', slotCode: 'F10', x: 31.25, y: 6.5, savedAtMs: 1));
    expect((await s.loadCar())!.slotCode, 'F10'); // single row, replaced

    await s.clearCar();
    expect(await s.loadCar(), isNull);
    await s.close();
  });

  test('stores calibration and falls back on invalid values', () async {
    final s = await mem();
    expect(await s.loadStride(), 0.75);
    await s.saveStride(0.68);
    expect(await s.loadStride(), closeTo(0.68, 1e-9));
    await s.setString(StorageService.keyStride, '99');
    expect(await s.loadStride(), 0.75);
    await s.setString(StorageService.keyStride, 'abc');
    expect(await s.loadStride(), 0.75);
    await s.close();
  });

  test('saves and restores a PDR session; corrupted data yields null', () async {
    final s = await mem();
    const sess = PdrSession(x: 3, y: 4, originX: 1, originY: 2, steps: 10, distanceM: 7.5);
    await s.saveSession(sess);
    final r = (await s.loadSession())!;
    expect(r.steps, 10);
    expect(r.distanceM, 7.5);
    expect(r.x, 3);

    await s.setString(StorageService.keySession, 'not json');
    expect(await s.loadSession(), isNull);
    expect(await s.getString(StorageService.keySession), isNull);
    await s.close();
  });

  test('data survives closing and reopening the database file', () async {
    final dir = Directory.systemTemp.createTempSync('findora_test_');
    final path = '${dir.path}/findora.db';
    try {
      var s = await StorageService.open(factory: databaseFactoryFfi, path: path);
      await s.saveCar(car);
      await s.saveStride(0.7);
      await s.close();

      s = await StorageService.open(factory: databaseFactoryFfi, path: path);
      expect((await s.loadCar())!.slotCode, 'C5');
      expect(await s.loadStride(), closeTo(0.7, 1e-9));
      await s.close();
    } finally {
      dir.deleteSync(recursive: true);
    }
  });

  test('wipeAll removes car and settings', () async {
    final s = await mem();
    await s.saveCar(car);
    await s.saveStride(0.7);
    await s.wipeAll();
    expect(await s.loadCar(), isNull);
    expect(await s.loadStride(), 0.75);
    await s.close();
  });
}
