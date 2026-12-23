import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/api_log_model.dart';
import '../core/call_site_info.dart';
import '../core/data_sanitizer.dart';
import '../core/inspector_config.dart';
import '../core/log_manager.dart';

/// Captures package:http traffic while delegating the actual network request
/// to [inner]. Keep [inner] as the application's existing pinned client.
///
/// This implementation buffers request and response bodies. It is suitable
/// for typical JSON APIs, but do not wrap large downloads or streaming APIs.
class InspectorHttpClient extends http.BaseClient {
  InspectorHttpClient({
    required http.Client inner,
    required this.manager,
    this.config = const InspectorConfig(),
  }) : _inner = inner,
       _sanitizer = DataSanitizer(config);

  final http.Client _inner;
  final ApiLogManager manager;
  final InspectorConfig config;
  final DataSanitizer _sanitizer;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (!config.enabled) return _inner.send(request);

    final startedAt = DateTime.now();
    final callSite = CallSiteInfo.capture();
    final logId = manager.createId();

    Uint8List requestBytes;
    try {
      requestBytes = await request.finalize().toBytes();
    } catch (error, stack) {
      _addFailure(
        logId: logId,
        startedAt: startedAt,
        request: request,
        callSite: callSite,
        error: 'Unable to read request body: $error\n$stack',
      );
      rethrow;
    }

    final requestBodyText = _decode(requestBytes);
    manager.add(
      ApiLogModel(
        id: logId,
        startedAt: startedAt,
        method: request.method,
        url: request.url.toString(),
        requestHeaders: _sanitizer.sanitizeHeaders(request.headers),
        requestBody: requestBodyText.isEmpty
            ? null
            : _sanitizer.sanitize(requestBodyText),
        callerFile: callSite.file,
        callerFunction: callSite.function,
        callerLine: callSite.line,
        callStack: callSite.frames,
      ),
    );

    final replay = http.StreamedRequest(request.method, request.url)
      ..headers.addAll(request.headers)
      ..followRedirects = request.followRedirects
      ..maxRedirects = request.maxRedirects
      ..persistentConnection = request.persistentConnection
      ..contentLength = requestBytes.length;
    replay.sink.add(requestBytes);
    // Do not await: close() only completes once the stream is consumed,
    // which happens inside _inner.send(); awaiting here would deadlock.
    unawaited(replay.sink.close());

    try {
      final response = await _inner.send(replay);
      final responseBytes = await response.stream.toBytes();
      final completedAt = DateTime.now();
      final responseText = _decode(responseBytes);
      manager.update(
        logId,
        (current) => current.copyWith(
          statusCode: response.statusCode,
          responseHeaders: _sanitizer.sanitizeHeaders(
            response.headers.map((key, value) => MapEntry(key, value)),
          ),
          responseBody: responseText.isEmpty
              ? null
              : _sanitizer.sanitize(responseText),
          duration: completedAt.difference(startedAt),
          completedAt: completedAt,
          error: response.statusCode >= 400
              ? 'HTTP ${response.statusCode}'
              : null,
        ),
      );

      return http.StreamedResponse(
        Stream<List<int>>.value(responseBytes),
        response.statusCode,
        contentLength: response.contentLength,
        request: response.request,
        headers: response.headers,
        isRedirect: response.isRedirect,
        persistentConnection: response.persistentConnection,
        reasonPhrase: response.reasonPhrase,
      );
    } catch (error, stack) {
      final completedAt = DateTime.now();
      manager.update(
        logId,
        (current) => current.copyWith(
          error: '$error\n$stack',
          duration: completedAt.difference(startedAt),
          completedAt: completedAt,
        ),
      );
      rethrow;
    }
  }

  void _addFailure({
    required int logId,
    required DateTime startedAt,
    required http.BaseRequest request,
    required CallSiteInfo callSite,
    required String error,
  }) {
    manager.add(
      ApiLogModel(
        id: logId,
        startedAt: startedAt,
        method: request.method,
        url: request.url.toString(),
        requestHeaders: _sanitizer.sanitizeHeaders(request.headers),
        callerFile: callSite.file,
        callerFunction: callSite.function,
        callerLine: callSite.line,
        callStack: callSite.frames,
        error: error,
        completedAt: DateTime.now(),
      ),
    );
  }

  String _decode(List<int> bytes, [Encoding? encoding]) {
    if (bytes.isEmpty) return '';
    try {
      return (encoding ?? utf8).decode(bytes);
    } catch (_) {
      return '[Binary data: ${bytes.length} bytes]';
    }
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}
