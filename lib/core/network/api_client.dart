import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors/failures.dart';
import '../utils/json_helpers.dart';

/// Thin JSON-over-HTTP client for the `/api/v1` REST API.
///
/// It knows nothing about who serves the API: pointing [baseUri] at a real
/// backend instead of the in-app local server needs no other change.
class ApiClient {
  ApiClient({required this.baseUri, required http.Client httpClient}) : _http = httpClient;

  final Uri baseUri;
  final http.Client _http;

  /// Called (once per unit of work) after any successful write so Riverpod
  /// can refresh every screen that shows server data.
  void Function()? onMutation;

  /// Bearer token of the signed-in session (set by the auth repository).
  String? authToken;

  /// Called when the server rejects the session (expired / missing token).
  void Function(SessionExpiredFailure failure)? onSessionExpired;

  int _batchDepth = 0;
  bool _dirty = false;

  Uri _uri(String path, [Map<String, String>? query]) => baseUri.replace(
        path: '/api/v1/$path',
        queryParameters: (query == null || query.isEmpty) ? null : query,
      );

  /// Groups several writes into one change notification.
  Future<T> batch<T>(Future<T> Function() work) async {
    _batchDepth++;
    try {
      return await work();
    } finally {
      _batchDepth--;
      if (_batchDepth == 0 && _dirty) {
        _dirty = false;
        onMutation?.call();
      }
    }
  }

  void _wrote() {
    if (_batchDepth > 0) {
      _dirty = true;
    } else {
      onMutation?.call();
    }
  }

  Future<List<Json>> getList(String path, {Map<String, String>? query}) async {
    final body = await _send('GET', path, query: query);
    return [for (final e in body as List) Map<String, dynamic>.from(e as Map)];
  }

  Future<Json> getOne(String path) async => Map<String, dynamic>.from(await _send('GET', path) as Map);

  Future<Json> post(String path, Json body) async =>
      Map<String, dynamic>.from(await _send('POST', path, body: body, write: true) as Map);

  Future<Json> put(String path, Json body) async =>
      Map<String, dynamic>.from(await _send('PUT', path, body: body, write: true) as Map);

  Future<Json> patch(String path, Json body) async =>
      Map<String, dynamic>.from(await _send('PATCH', path, body: body, write: true) as Map);

  Future<void> delete(String path) async => _send('DELETE', path, write: true);

  Future<Object?> _send(String method, String path, {Map<String, String>? query, Json? body, bool write = false}) async {
    final request = http.Request(method, _uri(path, query))..headers['accept'] = 'application/json';
    final token = authToken;
    if (token != null) request.headers['authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(await _http.send(request));
    } catch (e) {
      throw NetworkFailure('Could not reach the server: $e');
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (write) _wrote();
      return response.body.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw _failureFor(response);
  }

  AppFailure _failureFor(http.Response r) {
    var message = 'Request failed (${r.statusCode})';
    String? code;
    try {
      final decoded = jsonDecode(utf8.decode(r.bodyBytes));
      message = (decoded['error']['message'] as String?) ?? message;
      code = decoded['error']['code'] as String?;
    } catch (_) {}
    if (r.statusCode == 401 && (code == 'session_expired' || code == 'unauthenticated')) {
      final failure = SessionExpiredFailure(message);
      onSessionExpired?.call(failure);
      return failure;
    }
    return switch (r.statusCode) {
      401 || 403 => AuthFailure(message),
      404 => NotFoundFailure(message),
      400 || 422 => ValidationFailure(message),
      409 => RuleViolation(message),
      _ => NetworkFailure(message),
    };
}
}
