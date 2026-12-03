import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import 'in_process_client.dart';
import 'json_store.dart';
import 'local_api_server.dart';
import 'loopback_server.dart';
import 'loopback_stub.dart' if (dart.library.io) 'loopback_io.dart';
import 'request_log.dart';

/// Everything the app needs to talk to its local backend.
///
/// Transport choice:
///  * `loopback`   - real HTTP over 127.0.0.1 (Android, iOS, desktop)
///  * `in-process` - same handler, no socket (web, widget tests)
///
/// Switching to a real backend later means building an ApiClient with the
/// real base URL and dropping this class.
class LocalBackend {
  LocalBackend._({
    required this.baseUri,
    required this.client,
    required this.store,
    required this.server,
    required this.log,
    required this.transport,
    required LoopbackServer? loopback,
  }) : _loopback = loopback;

  final Uri baseUri;
  final http.Client client;
  final JsonStore store;
  final LocalApiServer server;
  final RequestLog log;
  final String transport;
  final LoopbackServer? _loopback;

  static Future<LocalBackend> start({
    Future<String> Function(String path)? readAsset,
    bool preferLoopback = true,
    Duration latency = const Duration(milliseconds: 80),
    bool enforceAuth = true,
  }) async {
    final store = await JsonStore.load(readAsset ?? rootBundle.loadString);
    final log = RequestLog();
    final server = LocalApiServer(store: store, log: log, latency: latency, enforceAuth: enforceAuth);

    final loopback = preferLoopback ? await startLoopbackServer(server.handler) : null;
    if (loopback != null) {
      return LocalBackend._(
        baseUri: loopback.baseUri,
        client: http.Client(),
        store: store,
        server: server,
        log: log,
        transport: 'loopback',
        loopback: loopback,
      );
    }
    return LocalBackend._(
      baseUri: Uri.parse('http://local-api.fimer.care'),
      client: InProcessClient(server.handler),
      store: store,
      server: server,
      log: log,
      transport: 'in-process',
      loopback: null,
    );
  }

  Future<void> close() async {
    client.close();
    await _loopback?.close();
  }
}
