/// Placeholder for the optional online module (Telegram login / cloud sync).
///
/// Phase 2 only. The MVP never calls the network; the app uses
/// [DisabledSyncService]. A future implementation (e.g. Telegram Mini App +
/// Cloudflare backend) can implement this interface without touching the
/// offline core (PDR, storage, maps).
abstract class SyncService {
  bool get isAvailable;
  Future<void> pushCarPosition(Map<String, Object?> carPosition);
  Future<Map<String, Object?>?> pullCarPosition();
}

class DisabledSyncService implements SyncService {
  const DisabledSyncService();

  @override
  bool get isAvailable => false;

  @override
  Future<void> pushCarPosition(Map<String, Object?> carPosition) async {}

  @override
  Future<Map<String, Object?>?> pullCarPosition() async => null;
}
