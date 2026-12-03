import '../utils/unit_of_work.dart';
import 'api_client.dart';

class ApiUnitOfWork implements UnitOfWork {
  ApiUnitOfWork(this._api);
  final ApiClient _api;

  @override
  Future<T> run<T>(Future<T> Function() work) => _api.batch(work);
}
