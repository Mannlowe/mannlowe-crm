/// Handle to a running real socket server.
class LoopbackServer {
  LoopbackServer(this.baseUri, this.close);
  final Uri baseUri;
  final Future<void> Function() close;
}
