import '../../../../core/network/api_client.dart';
import '../../domain/repositories/demo_control_repository.dart';

class DemoControlRepositoryImpl implements DemoControlRepository {
  DemoControlRepositoryImpl(this._api);
  final ApiClient _api;

  @override
  Future<void> resetDemoData() async {
    await _api.post('_meta/reset', {});
  }

  @override
  Future<void> failNextSave() async {
    await _api.post('_meta/fail-next', {});
  }

  @override
  Future<void> expireSessions() async {
    await _api.post('_meta/expire-sessions', {});
  }

  @override
  Future<Map<String, int>> recordCounts() async {
    final json = await _api.getOne('_meta/counts');
    return {for (final e in json.entries) e.key: e.value as int};
  }
}
