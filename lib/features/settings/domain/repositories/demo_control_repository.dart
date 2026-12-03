/// Demo-only controls of the local backend (reset data, expire sessions).
abstract interface class DemoControlRepository {
  /// Restores the pristine seed data and signs everyone out server-side.
  Future<void> resetDemoData();

  /// Marks every session expired so the next call returns "session expired".
  Future<void> expireSessions();

  /// Makes the next save fail with a server error (to demo error handling).
  Future<void> failNextSave();
  Future<Map<String, int>> recordCounts();
}
