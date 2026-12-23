import 'package:dio/dio.dart';

import '../core/api_log_model.dart';
import '../core/call_site_info.dart';
import '../core/data_sanitizer.dart';
import '../core/inspector_config.dart';
import '../core/log_manager.dart';

class DioInspectorInterceptor extends Interceptor {
  DioInspectorInterceptor({
    required this.manager,
    this.config = const InspectorConfig(),
  }) : _sanitizer = DataSanitizer(config);

  static const String _logIdKey = '_api_inspector_log_id';
  static const String _startedAtKey = '_api_inspector_started_at';

  final ApiLogManager manager;
  final InspectorConfig config;
  final DataSanitizer _sanitizer;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (config.enabled) {
      final startedAt = DateTime.now();
      final callSite = CallSiteInfo.capture();
      final logId = manager.createId();
      options.extra[_logIdKey] = logId;
      options.extra[_startedAtKey] = startedAt;
      manager.add(
        ApiLogModel(
          id: logId,
          startedAt: startedAt,
          method: options.method,
          url: options.uri.toString(),
          requestHeaders: _sanitizer.sanitizeHeaders(options.headers),
          requestBody: _sanitizer.sanitize(options.data),
          callerFile: callSite.file,
          callerFunction: callSite.function,
          callerLine: callSite.line,
          callStack: callSite.frames,
        ),
      );
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _complete(
      response.requestOptions,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      responseHeaders: response.headers.map,
      responseBody: response.data,
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final response = err.response;
    _complete(
      err.requestOptions,
      statusCode: response?.statusCode,
      statusMessage: response?.statusMessage,
      responseHeaders: response?.headers.map ?? const <String, List<String>>{},
      responseBody: response?.data,
      error: err.message ?? err.type.name,
    );
    handler.next(err);
  }

  void _complete(
    RequestOptions options, {
    int? statusCode,
    String? statusMessage,
    Map<String, List<String>> responseHeaders = const <String, List<String>>{},
    dynamic responseBody,
    String? error,
  }) {
    final logId = options.extra[_logIdKey];
    final startedAt = options.extra[_startedAtKey];
    if (logId is! int || startedAt is! DateTime) return;

    final completedAt = DateTime.now();
    manager.update(
      logId,
      (current) => current.copyWith(
        statusCode: statusCode,
        statusMessage: statusMessage,
        responseHeaders: _sanitizer.sanitizeHeaders(responseHeaders),
        responseBody: _sanitizer.sanitize(responseBody),
        duration: completedAt.difference(startedAt),
        error: error,
        completedAt: completedAt,
      ),
    );
  }
}
