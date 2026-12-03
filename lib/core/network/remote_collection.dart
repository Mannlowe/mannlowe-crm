import '../errors/failures.dart';
import '../utils/json_helpers.dart';
import 'api_client.dart';

/// Typed CRUD over one REST collection. Every feature datasource is built
/// from one or more of these.
class RemoteCollection<T> {
  RemoteCollection(
    this._api,
    this.path, {
    required this.decode,
    required this.encode,
    this.idField = 'id',
  });

  final ApiClient _api;
  final String path;
  final T Function(Json json) decode;
  final Json Function(T item) encode;
  final String idField;

  Future<List<T>> list({Map<String, String>? where}) async =>
      [for (final j in await _api.getList(path, query: where)) decode(j)];

  Future<T> get(String id) async => decode(await _api.getOne('$path/$id'));

  Future<T?> find(String id) async {
    try {
      return await get(id);
    } on NotFoundFailure {
      return null;
    }
  }

  /// POST. A blank id/number is assigned by the server; the stored record is returned.
  Future<T> create(T item) async {
    final json = encode(item);
    if (json[idField] == null || json[idField] == '') json.remove(idField);
    return decode(await _api.post(path, json));
  }

  Future<T> update(String id, T item) async => decode(await _api.put('$path/$id', encode(item)));

  Future<T> patch(String id, Json fields) async => decode(await _api.patch('$path/$id', fields));

  Future<void> remove(String id) => _api.delete('$path/$id');
}
