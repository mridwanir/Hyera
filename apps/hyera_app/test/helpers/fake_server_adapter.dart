import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Membaca fixture sintetis dari `test/fixtures/`.
String fixture(String name) => File('test/fixtures/$name').readAsStringSync();

class FakeReply {
  const FakeReply(this.status, this.body, {this.headers = const {}});

  final int status;
  final String body;
  final Map<String, String> headers;
}

/// Adapter Dio palsu: tidak ada request jaringan sungguhan. Setiap request
/// dicatat dan dijawab dari tabel `'METHOD path' → FakeReply`.
class FakeServerAdapter implements HttpClientAdapter {
  FakeServerAdapter(this.routes);

  final Map<String, Object Function(RequestOptions)> routes;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final handler = routes['${options.method} ${options.path}'];
    if (handler == null) return ResponseBody.fromString('', 404);
    final reply = handler(options);
    if (reply is DioExceptionType) {
      throw DioException(requestOptions: options, type: reply);
    }
    final r = reply as FakeReply;
    return ResponseBody.fromString(
      r.body,
      r.status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        for (final h in r.headers.entries) h.key: [h.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
