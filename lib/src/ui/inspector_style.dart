import 'package:flutter/material.dart';

import '../core/api_log_model.dart';

/// Shared colours and small helpers so every inspector screen looks the same.
class InspectorStyle {
  const InspectorStyle._();

  static const Color success = Color(0xFF16A34A);
  static const Color redirect = Color(0xFF0284C7);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color pending = Color(0xFF64748B);

  /// Readable foreground for [background], whatever the host app's theme says.
  static Color onColor(Color background) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? Colors.white
      : const Color(0xFF1C1B1F);

  /// Colour for an HTTP method badge (GET = blue, POST = green, ...).
  static Color methodColor(String method) {
    switch (method.toUpperCase()) {
      case 'GET':
        return const Color(0xFF2563EB);
      case 'POST':
        return const Color(0xFF16A34A);
      case 'PUT':
        return const Color(0xFFD97706);
      case 'PATCH':
        return const Color(0xFF7C3AED);
      case 'DELETE':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF64748B);
    }
  }

  /// Colour that reflects the outcome of a request.
  static Color statusColor(ApiLogModel log) {
    final code = log.statusCode;
    if (code == null) return log.isCompleted ? error : pending;
    if (code >= 500) return error;
    if (code >= 400) return warning;
    if (code >= 300) return redirect;
    return success;
  }

  /// Short label, e.g. "200" or "Failed" or "Pending".
  static String statusLabel(ApiLogModel log) =>
      log.statusCode?.toString() ?? (log.isCompleted ? 'Failed' : 'Pending');

  /// Plain-language explanation anyone can read.
  static String statusText(ApiLogModel log) {
    final code = log.statusCode;
    if (code == null) {
      return log.isCompleted
          ? 'The request failed before a response arrived'
          : 'Waiting for the server to respond…';
    }
    if (code >= 500) return 'Server error — something broke on the server';
    if (code >= 400) return 'Request error — the server rejected this request';
    if (code >= 300) return 'Redirect — the server sent us somewhere else';
    return 'Success — everything worked';
  }

  static IconData statusIcon(ApiLogModel log) {
    final code = log.statusCode;
    if (code == null) {
      return log.isCompleted
          ? Icons.error_rounded
          : Icons.hourglass_top_rounded;
    }
    if (code >= 400) return Icons.error_rounded;
    if (code >= 300) return Icons.subdirectory_arrow_right_rounded;
    return Icons.check_circle_rounded;
  }

  static String duration(Duration? d) {
    if (d == null) return '—';
    final ms = d.inMilliseconds;
    return ms >= 1000 ? '${(ms / 1000).toStringAsFixed(2)} s' : '$ms ms';
  }

  static String timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 5) return 'just now';
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  /// Splits a URL into a readable host and path.
  static ({String host, String path}) splitUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return (host: '', path: url);
    final path = uri.path.isEmpty ? '/' : uri.path;
    return (host: uri.host, path: uri.hasQuery ? '$path?${uri.query}' : path);
  }
}

/// Small rounded pill, used for methods and status codes.
class InspectorPill extends StatelessWidget {
  const InspectorPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.filled = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
