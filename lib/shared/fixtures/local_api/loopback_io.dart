import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

import 'loopback_server.dart';

/// Android / iOS / desktop: a real HTTP server bound to 127.0.0.1 on an
/// ephemeral port. Only reachable from this device.
Future<LoopbackServer?> startLoopbackServer(Handler handler) async {
  try {
    final server = await shelf_io.serve(handler, InternetAddress.loopbackIPv4, 0);
    return LoopbackServer(
      Uri.parse('http://${server.address.host}:${server.port}'),
      () => server.close(force: true),
    );
  } on SocketException {
    return null; // fall back to the in-process transport
  }
}
