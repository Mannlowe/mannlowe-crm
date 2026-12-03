import 'package:shelf/shelf.dart';

import 'loopback_server.dart';

/// Web: browsers cannot open server sockets, so there is no loopback server.
Future<LoopbackServer?> startLoopbackServer(Handler handler) async => null;
