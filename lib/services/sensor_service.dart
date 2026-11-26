import 'dart:async';

import 'package:sensors_plus/sensors_plus.dart';

import '../models/sensor_models.dart';

typedef VecStreamFactory = Stream<Vec3> Function();

/// Where raw sensor streams come from. Injectable so tests can use fakes.
class SensorSources {
  final VecStreamFactory accel;
  final VecStreamFactory gyro;
  final VecStreamFactory mag;
  const SensorSources({required this.accel, required this.gyro, required this.mag});

  /// Real device sensors (sensors_plus), ~50 Hz.
  factory SensorSources.platform() => SensorSources(
        accel: () => accelerometerEventStream(
                samplingPeriod: SensorInterval.gameInterval)
            .map((e) => Vec3(e.x, e.y, e.z)),
        gyro: () => gyroscopeEventStream(
                samplingPeriod: SensorInterval.gameInterval)
            .map((e) => Vec3(e.x, e.y, e.z)),
        mag: () => magnetometerEventStream(
                samplingPeriod: SensorInterval.gameInterval)
            .map((e) => Vec3(e.x, e.y, e.z)),
      );
}

/// Streams sensor samples and monitors their health.
///
/// A watchdog flags a sensor as `stalled` when no sample arrives for
/// [stallAfter], and as `unavailable` when it errors or never produces data
/// within [startupGrace]. Stalled/unavailable sensors are re-subscribed on
/// every watchdog tick so a sensor that comes back is picked up again.
class SensorService {
  SensorService({
    SensorSources? sources,
    this.watchdogPeriod = const Duration(seconds: 1),
    this.stallAfter = const Duration(seconds: 2),
    this.startupGrace = const Duration(seconds: 3),
    int Function()? clock,
  })  : _sources = sources ?? SensorSources.platform(),
        _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  final SensorSources _sources;
  final Duration watchdogPeriod;
  final Duration stallAfter;
  final Duration startupGrace;
  final int Function() _clock;

  final _samples = StreamController<SensorSample>.broadcast();
  final _healthCtrl = StreamController<SensorHealth>.broadcast();
  final Map<SensorKind, StreamSubscription<Vec3>?> _subs = {};
  final Map<SensorKind, int?> _lastMs = {};
  final Map<SensorKind, SensorState> _states = {
    for (final k in SensorKind.values) k: SensorState.unknown,
  };
  Timer? _timer;
  int _startedMs = 0;
  bool _running = false;
  SensorHealth _lastEmitted = SensorHealth.unknown;

  Stream<SensorSample> get samples => _samples.stream;
  Stream<SensorHealth> get health => _healthCtrl.stream;
  bool get running => _running;

  SensorHealth get currentHealth => SensorHealth(
        _states[SensorKind.accelerometer]!,
        _states[SensorKind.gyroscope]!,
        _states[SensorKind.magnetometer]!,
      );

  VecStreamFactory _factory(SensorKind k) {
    switch (k) {
      case SensorKind.accelerometer:
        return _sources.accel;
      case SensorKind.gyroscope:
        return _sources.gyro;
      case SensorKind.magnetometer:
        return _sources.mag;
    }
  }

  void start() {
    if (_running) return;
    _running = true;
    _startedMs = _clock();
    for (final k in SensorKind.values) {
      _lastMs[k] = null;
      _states[k] = SensorState.unknown;
      _subscribe(k);
    }
    _timer = Timer.periodic(watchdogPeriod, (_) => _check());
    _emitIfChanged();
  }

  void _subscribe(SensorKind k) {
    _subs[k]?.cancel();
    _subs[k] = null;
    try {
      _subs[k] = _factory(k)().listen(
        (v) {
          final t = _clock();
          _lastMs[k] = t;
          _states[k] = SensorState.ok;
          if (!_samples.isClosed) _samples.add(SensorSample(k, t, v));
        },
        onError: (Object e) {
          _states[k] = SensorState.unavailable;
          _emitIfChanged();
        },
        cancelOnError: false,
      );
    } catch (_) {
      _states[k] = SensorState.unavailable;
    }
  }

  void _check() {
    final now = _clock();
    for (final k in SensorKind.values) {
      final last = _lastMs[k];
      if (last == null) {
        if (now - _startedMs > startupGrace.inMilliseconds) {
          _states[k] = SensorState.unavailable;
          _subscribe(k);
        }
      } else if (now - last > stallAfter.inMilliseconds) {
        _states[k] = SensorState.stalled;
        _subscribe(k);
      }
    }
    _emitIfChanged();
  }

  void _emitIfChanged() {
    final h = currentHealth;
    if (h != _lastEmitted) {
      _lastEmitted = h;
      if (!_healthCtrl.isClosed) _healthCtrl.add(h);
    }
  }

  Future<void> stop() async {
    _running = false;
    _timer?.cancel();
    _timer = null;
    for (final k in SensorKind.values) {
      await _subs[k]?.cancel();
      _subs[k] = null;
      _states[k] = SensorState.unknown;
    }
    _emitIfChanged();
  }

  Future<void> dispose() async {
    await stop();
    await _samples.close();
    await _healthCtrl.close();
  }
}
