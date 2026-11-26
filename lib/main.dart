import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'controllers/app_controller.dart';
import 'controllers/app_scope.dart';
import 'screens/home_screen.dart';
import 'screens/intro_screen.dart';
import 'services/map_service.dart';
import 'services/sensor_service.dart';
import 'services/storage_service.dart';
import 'utils/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FindoraApp());
}

class FindoraApp extends StatefulWidget {
  const FindoraApp({super.key});

  @override
  State<FindoraApp> createState() => _FindoraAppState();
}

class _FindoraAppState extends State<FindoraApp> {
  AppController? _controller;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final storage = await StorageService.open();
      final c = AppController(
        storage: storage,
        mapService: MapService(),
        sensors: SensorService(),
      );
      await c.init();
      if (!mounted) return;
      setState(() {
        _controller = c;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return MaterialApp(
      title: 'Findora',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: _loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _error != null || c == null
              ? _BootError(error: _error, onRetry: _boot)
              : AppScope(controller: c, child: const _Root()),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    return c.introSeen ? const HomeScreen() : const IntroScreen();
  }
}

class _BootError extends StatelessWidget {
  const _BootError({required this.error, required this.onRetry});
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 56, color: FindoraColors.bad),
            const SizedBox(height: 16),
            const Text('اجرای Findora با خطا مواجه شد',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text('$error', textAlign: TextAlign.center, textDirection: TextDirection.ltr),
            const SizedBox(height: 24),
            FilledButton(onPressed: onRetry, child: const Text('تلاش دوباره')),
          ],
        ),
      ),
    );
  }
}
