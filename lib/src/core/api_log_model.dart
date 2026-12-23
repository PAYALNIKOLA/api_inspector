class ApiLogModel {
  const ApiLogModel({
    required this.id,
    required this.startedAt,
    required this.method,
    required this.url,
    required this.requestHeaders,
    this.requestBody,
    this.statusCode,
    this.statusMessage,
    this.responseHeaders = const <String, dynamic>{},
    this.responseBody,
    this.duration,
    this.error,
    this.completedAt,
    this.callerFile,
    this.callerFunction,
    this.callerLine,
    this.callStack = const <String>[],
  });

  final int id;
  final DateTime startedAt;
  final String method;
  final String url;
  final Map<String, dynamic> requestHeaders;
  final dynamic requestBody;
  final int? statusCode;
  final String? statusMessage;
  final Map<String, dynamic> responseHeaders;
  final dynamic responseBody;
  final Duration? duration;
  final String? error;
  final DateTime? completedAt;
  final String? callerFile;
  final String? callerFunction;
  final int? callerLine;
  final List<String> callStack;

  bool get isCompleted => completedAt != null;
  bool get isError =>
      error != null || (statusCode != null && statusCode! >= 400);

  ApiLogModel copyWith({
    int? statusCode,
    String? statusMessage,
    Map<String, dynamic>? responseHeaders,
    dynamic responseBody,
    Duration? duration,
    String? error,
    DateTime? completedAt,
    String? callerFile,
    String? callerFunction,
    int? callerLine,
    List<String>? callStack,
  }) {
    return ApiLogModel(
      id: id,
      startedAt: startedAt,
      method: method,
      url: url,
      requestHeaders: requestHeaders,
      requestBody: requestBody,
      statusCode: statusCode ?? this.statusCode,
      statusMessage: statusMessage ?? this.statusMessage,
      responseHeaders: responseHeaders ?? this.responseHeaders,
      responseBody: responseBody ?? this.responseBody,
      duration: duration ?? this.duration,
      error: error ?? this.error,
      completedAt: completedAt ?? this.completedAt,
      callerFile: callerFile ?? this.callerFile,
      callerFunction: callerFunction ?? this.callerFunction,
      callerLine: callerLine ?? this.callerLine,
      callStack: callStack ?? this.callStack,
    );
  }
}
