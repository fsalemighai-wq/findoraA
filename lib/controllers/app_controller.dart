import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/car_position.dart';
import '../models/parking_map.dart';
import '../models/sensor_models.dart';
import '../models/vec2.dart';
import '../services/map_service.dart';
import '../services/pdr_service.dart';
import '../services/sensor_service.dart';
import '../services/storage_service.dart';
import '../utils/geo.dart';

enum TrackingState { idle, tracking, paused, calibrating }

/// Application state: glues sensors -> PDR engine -> storage -> UI.
class AppController extends ChangeNotifier with WidgetsBindingObserver {
  AppController({
    required this.storage,
    required this.mapService,
    required this.sensors,
  });

  final StorageService storage;
  final MapService mapService;
  final SensorService sensors;

  PdrEngine engine = PdrEngine();
  List<MapInfo> availableMaps = const [];
  ParkingMap? map;
  CarPosition? car;
  String? selectedSlot;
  TrackingState state = TrackingState.idle;
  SensorHealth health = SensorHealth.unknown;
  PdrSnapshot snap = PdrEngine().snapshot;
  String userName = '';
  double stride = 0.75;
  bool introSeen = false;

  /// One-shot message for the UI (warnings, errors). Cleared via [clearNotice].
  String? notice;

  StreamSubscription<SensorSample>? _sampleSub;
  StreamSubscription<SensorHealth>? _healthSub;
  int _lastNotifyMs = 0;
  bool _stepDirty = false;
  bool _disposed = false;

  bool get hasCar => car != null;
  bool get isTracking => state == TrackingState.tracking;

  Future<void> init() async {
    availableMaps = await mapService.listMaps();
    final lastMapId = await storage.getString(StorageService.keyMapId);
    final id = availableMaps.any((m) => m.id == lastMapId)
        ? lastMapId!
        : availableMaps.first.id;
    await _loadMap(id);
    stride = await storage.loadStride();
    userName = await storage.getString(StorageService.keyUserName) ?? '';
    introSeen = (await storage.getString(StorageService.keyIntroSeen)) == '1';
    car = await storage.loadCar();
    if (car != null && car!.mapId != map!.id) {
      // Saved car belongs to another map: load that map if available.
      if (availableMaps.any((m) => m.id == car!.mapId)) {
        await _loadMap(car!.mapId);
      }
    }
    engine.strideM = stride;
    await _restoreSession();

    engine.onChanged = () => _stepDirty = true;
    _sampleSub = sensors.samples.listen(_onSample);
    _healthSub = sensors.health.listen(_onHealth);
    WidgetsBinding.instance.addObserver(this);
    sensors.start();
    snap = engine.snapshot;
    _notify(force: true);
  }

  Future<void> _loadMap(String id) async {
    final m = await mapService.load(id);
    map = m;
    engine = PdrEngine(
      strideM: stride,
      northOffsetRad: deg2rad(m.northOffsetDeg),
      boundsW: m.widthM,
      boundsH: m.heightM,
    );
    engine.onChanged = () => _stepDirty = true;
    selectedSlot = null;
    await storage.setString(StorageService.keyMapId, id);
  }

  Future<void> _restoreSession() async {
    final c = car;
    if (c == null || c.mapId != map?.id) return;
    final s = await storage.loadSession();
    if (s == null) return;
    engine.restore(
      origin: Vec2(s.originX, s.originY),
      position: Vec2(s.x, s.y),
      steps: s.steps,
      distanceM: s.distanceM,
    );
    state = TrackingState.paused;
  }

  // ---------------------------------------------------------------- events

  void _onSample(SensorSample s) {
    try {
      engine.feed(s);
    } catch (e) {
      notice = 'خطا در پردازش حسگر: $e';
    }
    if (_stepDirty) {
      _stepDirty = false;
      if (state == TrackingState.tracking && engine.steps % 10 == 0) {
        _persistSession();
      }
      snap = engine.snapshot;
      _notify(force: true);
      return;
    }
    if (state == TrackingState.tracking || state == TrackingState.calibrating) {
      _notify();
    }
  }

  void _onHealth(SensorHealth h) {
    health = h;
    if (state == TrackingState.tracking && !h.canTrack) {
      engine.pause();
      state = TrackingState.paused;
      _persistSession();
      notice = 'جریان حسگرها قطع شد؛ ردیابی موقتاً متوقف شد. '
          'پس از برقراری دوباره می‌توانید ادامه دهید.';
      WakelockPlus.disable().catchError((_) {});
    }
    if (state == TrackingState.calibrating && h.accel != SensorState.ok) {
      engine.cancelCalibration();
      state = TrackingState.idle;
      notice = 'شتاب‌سنج قطع شد؛ کالیبراسیون لغو شد.';
    }
    _notify(force: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) {
      // Android stops delivering sensor events to background apps without a
      // foreground service, so steps would be silently lost. Pause explicitly.
      if (state == TrackingState.tracking) {
        engine.pause();
        state = TrackingState.paused;
        _persistSession();
        notice = 'برنامه به پس‌زمینه رفت و ردیابی متوقف شد. '
            'برای دقت بهتر برنامه را باز نگه دارید و ادامه دهید.';
      }
      if (state == TrackingState.idle) sensors.stop();
    } else if (s == AppLifecycleState.resumed) {
      if (!sensors.running) sensors.start();
      _notify(force: true);
    }
  }

  // --------------------------------------------------------------- actions

  void selectSlot(String? code) {
    selectedSlot = code;
    _notify(force: true);
  }

  /// Saves the selected slot centre as P0.
  Future<bool> saveCar() async {
    final m = map;
    final code = selectedSlot;
    if (m == null || code == null) {
      notice = 'ابتدا یک جایگاه انتخاب کنید.';
      _notify(force: true);
      return false;
    }
    final slot = m.slotByCode(code);
    if (slot == null) {
      notice = 'جایگاه نامعتبر است.';
      _notify(force: true);
      return false;
    }
    try {
      final c = CarPosition(
        mapId: m.id,
        slotCode: code,
        x: slot.x,
        y: slot.y,
        savedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      await storage.saveCar(c);
      await storage.clearSession();
      engine.stop();
      engine.restore(origin: c.point, position: c.point, steps: 0, distanceM: 0);
      car = c;
      state = TrackingState.idle;
      snap = engine.snapshot;
      _notify(force: true);
      return true;
    } catch (e) {
      notice = 'ذخیره موقعیت ناموفق بود: $e';
      _notify(force: true);
      return false;
    }
  }

  Future<bool> startTracking() async {
    final c = car;
    if (c == null) {
      notice = 'ابتدا موقعیت خودرو را ثبت کنید.';
      _notify(force: true);
      return false;
    }
    if (!sensors.running) sensors.start();
    if (!health.canTrack) {
      notice = 'شتاب‌سنج یا قطب‌نما فعال نیست؛ ردیابی ممکن نیست.';
      _notify(force: true);
      return false;
    }
    engine.start(c.point);
    state = TrackingState.tracking;
    await _persistSession();
    _keepAwake(true);
    snap = engine.snapshot;
    _notify(force: true);
    return true;
  }

  Future<void> pauseTracking() async {
    if (state != TrackingState.tracking) return;
    engine.pause();
    state = TrackingState.paused;
    await _persistSession();
    _keepAwake(false);
    snap = engine.snapshot;
    _notify(force: true);
  }

  Future<void> resumeTracking() async {
    if (state != TrackingState.paused) return;
    if (!health.canTrack) {
      notice = 'حسگرها هنوز فعال نیستند.';
      _notify(force: true);
      return;
    }
    engine.resume();
    state = TrackingState.tracking;
    _keepAwake(true);
    snap = engine.snapshot;
    _notify(force: true);
  }

  Future<void> stopTracking() async {
    engine.stop();
    state = TrackingState.idle;
    await storage.clearSession();
    _keepAwake(false);
    final c = car;
    if (c != null) {
      engine.restore(origin: c.point, position: c.point, steps: 0, distanceM: 0);
    }
    snap = engine.snapshot;
    _notify(force: true);
  }

  Future<void> clearCar() async {
    await stopTracking();
    await storage.clearCar();
    car = null;
    selectedSlot = null;
    _notify(force: true);
  }

  Future<void> wipeAllData() async {
    await stopTracking();
    await storage.wipeAll();
    car = null;
    selectedSlot = null;
    stride = 0.75;
    engine.strideM = stride;
    userName = '';
    introSeen = false;
    _notify(force: true);
  }

  Future<void> changeMap(String id) async {
    if (isTracking) await pauseTracking();
    try {
      await _loadMap(id);
      if (car != null && car!.mapId != id) {
        notice = 'موقعیت ذخیره‌شده مربوط به نقشه دیگری است.';
      }
    } catch (e) {
      notice = 'بارگذاری نقشه ناموفق بود: $e';
    }
    _notify(force: true);
  }

  // ----------------------------------------------------------- calibration

  bool beginCalibration() {
    if (state == TrackingState.tracking || state == TrackingState.paused) {
      notice = 'ابتدا ردیابی فعلی را پایان دهید.';
      _notify(force: true);
      return false;
    }
    if (!sensors.running) sensors.start();
    if (health.accel != SensorState.ok) {
      notice = 'شتاب‌سنج فعال نیست.';
      _notify(force: true);
      return false;
    }
    engine.startCalibration();
    state = TrackingState.calibrating;
    _keepAwake(true);
    snap = engine.snapshot;
    _notify(force: true);
    return true;
  }

  /// Stops counting; returns the number of steps counted.
  int endCalibrationCounting() {
    engine.freezeCalibration();
    snap = engine.snapshot;
    _notify(force: true);
    return engine.calibrationSteps;
  }

  /// Applies the measured distance. Returns the new stride or null on failure.
  Future<double?> finishCalibration(double measuredDistanceM) async {
    final s = engine.finishCalibration(measuredDistanceM);
    state = TrackingState.idle;
    _keepAwake(false);
    if (s == null) {
      notice = 'کالیبراسیون ناموفق بود: تعداد قدم یا فاصله معتبر نیست.';
    } else {
      stride = s;
      await storage.saveStride(s);
    }
    snap = engine.snapshot;
    _notify(force: true);
    return s;
  }

  void cancelCalibration() {
    engine.cancelCalibration();
    state = TrackingState.idle;
    _keepAwake(false);
    snap = engine.snapshot;
    _notify(force: true);
  }

  Future<void> setStride(double v) async {
    stride = v.clamp(0.3, 1.3).toDouble();
    engine.strideM = stride;
    await storage.saveStride(stride);
    _notify(force: true);
  }

  Future<void> setUserName(String v) async {
    userName = v.trim();
    await storage.setString(StorageService.keyUserName, userName);
    _notify(force: true);
  }

  Future<void> markIntroSeen() async {
    introSeen = true;
    await storage.setString(StorageService.keyIntroSeen, '1');
    _notify(force: true);
  }

  void clearNotice() {
    notice = null;
  }

  // --------------------------------------------------------------- helpers

  ReturnGuidance? get guidance {
    final c = car;
    if (c == null) return null;
    return ReturnGuidance.compute(snap.position, c.point, snap.mapHeadingRad);
  }

  Future<void> _persistSession() async {
    try {
      final c = car;
      if (c == null) return;
      final p = engine.position;
      await storage.saveSession(PdrSession(
        x: p.x,
        y: p.y,
        originX: c.x,
        originY: c.y,
        steps: engine.steps,
        distanceM: snap.distanceM,
      ));
    } catch (_) {
      // Persistence is best-effort; tracking must not stop because of it.
    }
  }

  void _keepAwake(bool on) {
    (on ? WakelockPlus.enable() : WakelockPlus.disable()).catchError((_) {});
  }

  void _notify({bool force = false}) {
    if (_disposed) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force && now - _lastNotifyMs < 100) return;
    _lastNotifyMs = now;
    snap = engine.snapshot;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _sampleSub?.cancel();
    _healthSub?.cancel();
    sensors.dispose();
    storage.close();
    super.dispose();
  }
}
