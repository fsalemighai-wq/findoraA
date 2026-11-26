import 'dart:async';

import 'package:findora/models/sensor_models.dart';
import 'package:findora/services/sensor_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _v = Vec3(0, 0, 9.81);
Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  late StreamController<Vec3> a, g, m;
  late SensorService svc;

  setUp(() {
    a = StreamController<Vec3>.broadcast();
    g = StreamController<Vec3>.broadcast();
    m = StreamController<Vec3>.broadcast();
    svc = SensorService(
      sources: SensorSources(
          accel: () => a.stream, gyro: () => g.stream, mag: () => m.stream),
      watchdogPeriod: const Duration(milliseconds: 20),
      stallAfter: const Duration(milliseconds: 80),
      startupGrace: const Duration(milliseconds: 80),
    );
  });

  tearDown(() async {
    await svc.dispose();
    await a.close();
    await g.close();
    await m.close();
  });

  test('forwards samples and reports healthy sensors', () async {
    final got = <SensorKind>[];
    svc.samples.listen((s) => got.add(s.kind));
    svc.start();
    a.add(_v);
    g.add(_v);
    m.add(_v);
    await _wait(10);
    expect(got, containsAll(SensorKind.values));
    expect(svc.currentHealth.canTrack, isTrue);
    expect(svc.currentHealth.gyroMissing, isFalse);
  });

  test('flags a sensor that never produces data as unavailable', () async {
    svc.start();
    a.add(_v);
    g.add(_v);
    // magnetometer never emits
    await _wait(70);
    expect(svc.currentHealth.mag, isNot(SensorState.ok));
    await _wait(200);
    expect(svc.currentHealth.mag, SensorState.unavailable);
    expect(svc.currentHealth.canTrack, isFalse);
  });

  test('flags a stream error as unavailable', () async {
    svc.start();
    a.add(_v);
    m.add(_v);
    await _wait(10);
    expect(svc.currentHealth.canTrack, isTrue);
    m.addError(StateError('sensor gone'));
    await _wait(10);
    expect(svc.currentHealth.mag, SensorState.unavailable);
  });

  test('detects a stalled stream and recovers when data resumes', () async {
    svc.start();
    a.add(_v);
    g.add(_v);
    m.add(_v);
    await _wait(10);
    expect(svc.currentHealth.canTrack, isTrue);

    await _wait(250); // no data -> stalled
    expect(svc.currentHealth.accel, SensorState.stalled);
    expect(svc.currentHealth.canTrack, isFalse);

    a.add(_v);
    m.add(_v);
    await _wait(10);
    expect(svc.currentHealth.canTrack, isTrue);
  });

  test('emits health changes on the health stream', () async {
    final states = <bool>[];
    svc.health.listen((h) => states.add(h.canTrack));
    svc.start();
    a.add(_v);
    m.add(_v);
    await _wait(10);
    await _wait(250);
    expect(states, contains(true));
    expect(states.last, isFalse);
  });
}
