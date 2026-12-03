import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart' as shelf;

/// An `http.Client` that hands requests straight to a shelf [handler] - no
/// sockets. Used on web and in widget tests; the wire contract is identical.
class InProcessClient extends http.BaseClient {
  InProcessClient(this._handler);
  final shelf.Handler _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final bytes = await request.finalize().toBytes();
    final response = await _handler(shelf.Request(
      request.method,
      request.url,
      body: bytes,
      headers: request.headers,
    ));
    return http.StreamedResponse(
      response.read(),
      response.statusCode,
      headers: response.headers,
      request: request,
      contentLength: response.contentLength,
    );
  }
}
