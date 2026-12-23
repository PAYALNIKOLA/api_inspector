import 'dart:convert';

import 'inspector_config.dart';

class DataSanitizer {
  DataSanitizer(this.config);

  final InspectorConfig config;

  Map<String, dynamic> sanitizeHeaders(Map<String, dynamic> headers) {
    final result = <String, dynamic>{};
    for (final entry in headers.entries) {
      result[entry.key] = _isSensitiveHeader(entry.key)
          ? '***REDACTED***'
          : sanitize(entry.value);
    }
    return result;
  }

  dynamic sanitize(dynamic value, {int depth = 0}) {
    if (depth > 12) return '[Max depth reached]';
    if (value == null || value is num || value is bool) return value;
    if (value is String) return _truncate(value);

    if (value is Map) {
      final result = <String, dynamic>{};
      for (final entry in value.entries) {
        final key = entry.key.toString();
        result[key] = _isSensitiveKey(key)
            ? '***REDACTED***'
            : sanitize(entry.value, depth: depth + 1);
      }
      return result;
    }

    if (value is Iterable) {
      return value.map((item) => sanitize(item, depth: depth + 1)).toList();
    }
    return '[${value.runtimeType}]';
  }

  String encodeForDisplay(dynamic value) {
    final safeValue = sanitize(value);
    try {
      return _truncate(const JsonEncoder.withIndent('  ').convert(safeValue));
    } catch (_) {
      return _truncate(safeValue.toString());
    }
  }

  bool _isSensitiveHeader(String name) {
    final normalized = name.toLowerCase().trim();
    return config.redactedHeaders.any(
      (item) => normalized == item.toLowerCase(),
    );
  }

  bool _isSensitiveKey(String key) {
    final normalized = key.toLowerCase().replaceAll('-', '_').trim();
    return config.redactedKeys.any((item) {
      final candidate = item.toLowerCase().replaceAll('-', '_');
      return normalized == candidate || normalized.contains(candidate);
    });
  }

  String _truncate(String value) {
    if (value.length <= config.maxBodyLength) return value;
    return '${value.substring(0, config.maxBodyLength)}'
        '\n...[truncated; original length: ${value.length}]';
  }
}
