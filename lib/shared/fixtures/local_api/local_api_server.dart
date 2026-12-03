import 'dart:async';
import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../../../core/utils/json_helpers.dart';
import 'json_store.dart';
import 'request_log.dart';

/// The in-app "backend": a REST API over [JsonStore].
///
/// ```text
/// GET    /api/v1/health
/// GET    /api/v1/{collection}?field=value&_sort=x&_order=desc&_limit=n
/// GET    /api/v1/{collection}/{id}
/// POST   /api/v1/{collection}           server assigns id / number
/// PUT    /api/v1/{collection}/{id}
/// PATCH  /api/v1/{collection}/{id}
/// DELETE /api/v1/{collection}/{id}
/// GET|PUT /api/v1/settings/{billing|role-permissions}
/// GET    /api/v1/_meta/counts    POST /api/v1/_meta/reset
/// POST   /api/v1/_meta/fail-next   (the next save answers 500, to demo retry)
/// ```
class LocalApiServer {
  LocalApiServer({
    required this.store,
    required this.log,
    this.latency = Duration.zero,
    this.enforceAuth = true,
  });

  final JsonStore store;
  final RequestLog log;

  /// When true every call except login / forgot-password / health / _meta needs a
  /// valid `Authorization: Bearer <token>` obtained from `/auth/login`.
  final bool enforceAuth;

  final Map<String, String> _sessions = {}; // token -> userId
  final Set<String> _expired = {};
  int _tokenCounter = 0;

  /// Simulated network latency so loading states are exercised.
  Duration latency;

  Handler get handler => const Pipeline().addMiddleware(_middleware).addHandler(_router.call);

  Router get _router {
    final r = Router();
    r.get('/api/v1/health', (Request _) => _json({'status': 'ok', 'service': 'fimer-care-local-api'}));
    r.get('/api/v1/_meta/counts', (Request _) => _json(store.counts()));
    r.post('/api/v1/_meta/reset', (Request _) {
      store.reset();
      // Keep people signed in unless their account no longer exists.
      final userIds = {for (final u in store.rows('users')) u['id']};
      _sessions.removeWhere((_, userId) => !userIds.contains(userId));
      _expired.removeWhere((token) => !_sessions.containsKey(token));
      _failNextWrite = false;
      return _json({'status': 'reset'});
    });
    r.post('/api/v1/_meta/fail-next', (Request _) {
      _failNextWrite = true;
      return _json({'armed': true});
    });
    r.post('/api/v1/_meta/expire-sessions', (Request _) {
      _expired.addAll(_sessions.keys);
      return _json({'expired': _expired.length});
    });
    r.get('/api/v1/auth/demo-accounts', _demoAccounts);
    r.post('/api/v1/auth/login', _login);
    r.post('/api/v1/auth/logout', _logout);
    r.post('/api/v1/auth/forgot-password', _forgotPassword);
    r.post('/api/v1/auth/change-password', _changePassword);
    // Settings documents must be registered before the generic /<collection>/<id> route.
    r.get('/api/v1/settings/<name>', _getSetting);
    r.put('/api/v1/settings/<name>', _putSetting);
    r.get('/api/v1/<collection>', _list);
    r.get('/api/v1/<collection>/<id>', _get);
    r.post('/api/v1/<collection>', _create);
    r.put('/api/v1/<collection>/<id>', _replace);
    r.patch('/api/v1/<collection>/<id>', _patch);
    r.delete('/api/v1/<collection>/<id>', _delete);
    return r;
  }

  // ------------------------------------------------------------ middleware

  Handler _middleware(Handler inner) => (Request request) async {
        final started = DateTime.now();
        if (latency > Duration.zero) await Future<void>.delayed(latency);
        Response response;
        try {
          response = _simulatedFailure(request) ?? _authorize(request) ?? await inner(request);
        } on FormatException catch (e) {
          response = _error(400, 'bad_request', e.message);
        } catch (e) {
          response = _error(500, 'server_error', '$e');
        }
        log.add(ApiLogEntry(
          at: started,
          method: request.method,
          path: '/${request.url.path}${request.url.hasQuery ? '?${request.url.query}' : ''}',
          status: response.statusCode,
          millis: DateTime.now().difference(started).inMilliseconds,
        ));
        return response.change(headers: {'content-type': 'application/json; charset=utf-8'});
      };

  bool _failNextWrite = false;

  /// Error-handling demo (KT 24): one write fails with a server error.
  Response? _simulatedFailure(Request req) {
    if (!_failNextWrite || req.method == 'GET' || req.url.path.startsWith('api/v1/_meta/')) return null;
    _failNextWrite = false;
    return _error(500, 'server_error', 'The server could not complete the request (simulated). Please try again.');
  }

  static const _openPaths = {
    'api/v1/health',
    'api/v1/auth/login',
    'api/v1/auth/forgot-password',
    'api/v1/auth/demo-accounts',
  };

  /// Returns a 401 response when the request is not allowed, else null.
  Response? _authorize(Request req) {
    if (!enforceAuth) return null;
    final path = req.url.path;
    if (_openPaths.contains(path) || path.startsWith('api/v1/_meta/')) return null;
    final token = _tokenOf(req);
    if (token == null || !_sessions.containsKey(token)) {
      return _error(401, 'unauthenticated', 'Please sign in to continue.');
    }
    if (_expired.contains(token)) {
      return _error(401, 'session_expired', 'Your session has expired. Please sign in again.');
    }
    return null;
  }

  String? _tokenOf(Request req) {
    final h = req.headers['authorization'];
    return (h != null && h.startsWith('Bearer ')) ? h.substring(7) : null;
  }

  // ------------------------------------------------------------------ auth

  Future<Response> _login(Request req) async {
    final body = await _body(req);
    final email = '${body['email'] ?? ''}'.trim();
    final password = '${body['password'] ?? ''}';
    if (email.isEmpty || password.isEmpty) {
      return _error(400, 'bad_request', 'Enter your email or mobile number and password.');
    }
    final user = store.userByLogin(email);
    if (user == null || !store.passwordMatches('${user['id']}', password)) {
      return _error(401, 'invalid_credentials', 'Incorrect email or password.');
    }
    if (user['active'] == false) {
      return _error(403, 'account_disabled', 'This account has been deactivated. Contact an administrator.');
    }
    final token = 'demo-token-${user['id']}-${++_tokenCounter}';
    _sessions[token] = '${user['id']}';
    return _json({'token': token, 'user': user});
  }

  /// Public list behind the demo sign-in screen ("pick a demo account").
  /// Only directory fields - never a credential.
  Response _demoAccounts(Request _) {
    final rows = [
      for (final u in store.rows('users'))
        {
          'id': u['id'],
          'name': u['name'],
          'email': u['email'],
          'phone': u['phone'],
          'roles': u['roles'],
          'title': u['title'],
          'address': u['address'],
          'orgId': u['orgId'],
          'photoSeed': u['photoSeed'],
          'active': u['active'],
        },
    ];
    return _json(rows);
  }

  Response _logout(Request req) {
    final token = _tokenOf(req);
    if (token != null) {
      _sessions.remove(token);
      _expired.remove(token);
    }
    return _json({'status': 'signed_out'});
  }

  Future<Response> _forgotPassword(Request req) async {
    final body = await _body(req);
    final email = '${body['email'] ?? ''}'.trim();
    if (email.isEmpty) return _error(400, 'bad_request', 'Enter your email address.');
    // Same answer whether or not the account exists (no account enumeration).
    return _json({
      'status': 'accepted',
      'message': 'If an account exists for $email, a reset link has been sent. '
          '(Demo: no email is sent - the password stays ${store.defaultPassword}.)',
    }, status: 202);
  }

  Future<Response> _changePassword(Request req) async {
    final token = _tokenOf(req);
    final userId = token == null ? null : _sessions[token];
    if (userId == null) return _error(401, 'unauthenticated', 'Please sign in to continue.');
    final body = await _body(req);
    final current = '${body['currentPassword'] ?? ''}';
    final next = '${body['newPassword'] ?? ''}';
    if (!store.passwordMatches(userId, current)) {
      return _error(401, 'invalid_credentials', 'Your current password is incorrect.');
    }
    if (next.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(next) || !RegExp(r'\d').hasMatch(next)) {
      return _error(400, 'weak_password', 'Use at least 8 characters with a letter and a number.');
    }
    store.setPassword(userId, next);
    return _json({'status': 'changed'});
  }

  // -------------------------------------------------------------- handlers

  Response _list(Request req, String collection) {
    final spec = store.spec(collection);
    if (spec == null) return _unknown(collection);
    final rows = store.query(spec, req.url.queryParameters);
    return _json(rows, headers: {'x-total-count': '${rows.length}'});
  }

  Response _get(Request req, String collection, String id) {
    final spec = store.spec(collection);
    if (spec == null) return _unknown(collection);
    final row = store.find(spec, id);
    return row == null ? _notFound(collection, id) : _json(row);
  }

  Future<Response> _create(Request req, String collection) async {
    final spec = store.spec(collection);
    if (spec == null) return _unknown(collection);
    final body = await _body(req);
    final created = store.insert(spec, body);
    if (created == null) return _error(409, 'conflict', '$collection already has a record with that id');
    return _json(created, status: 201);
  }

  Future<Response> _replace(Request req, String collection, String id) async {
    final spec = store.spec(collection);
    if (spec == null) return _unknown(collection);
    final row = store.replace(spec, id, await _body(req));
    return row == null ? _notFound(collection, id) : _json(row);
  }

  Future<Response> _patch(Request req, String collection, String id) async {
    final spec = store.spec(collection);
    if (spec == null) return _unknown(collection);
    final row = store.patch(spec, id, await _body(req));
    return row == null ? _notFound(collection, id) : _json(row);
  }

  Response _delete(Request req, String collection, String id) {
    final spec = store.spec(collection);
    if (spec == null) return _unknown(collection);
    return store.remove(spec, id) ? _json({'deleted': id}) : _notFound(collection, id);
  }

  Response _getSetting(Request req, String name) {
    if (!store.isSettings(name)) return _unknown(name);
    return _json(store.setting(name)!);
  }

  Future<Response> _putSetting(Request req, String name) async {
    if (!store.isSettings(name)) return _unknown(name);
    return _json(store.putSetting(name, await _body(req)));
  }

  // --------------------------------------------------------------- helpers

  Future<Json> _body(Request req) async {
    final text = await req.readAsString();
    final decoded = jsonDecode(text);
    if (decoded is! Map) throw const FormatException('Request body must be a JSON object');
    return Map<String, dynamic>.from(decoded);
  }

  Response _json(Object body, {int status = 200, Map<String, String>? headers}) =>
      Response(status, body: jsonEncode(body), headers: {'content-type': 'application/json', ...?headers});

  Response _error(int status, String code, String message) =>
      _json({'error': {'code': code, 'message': message}}, status: status);

  Response _unknown(String name) => _error(404, 'unknown_resource', 'No such resource: $name');
  Response _notFound(String c, String id) => _error(404, 'not_found', 'No $c record with id "$id"');
}
