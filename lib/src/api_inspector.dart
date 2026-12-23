import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'clients/inspector_http_client.dart';
import 'core/inspector_config.dart';
import 'core/log_manager.dart';
import 'interceptors/dio_inspector_interceptor.dart';
import 'notifications/inspector_notifier.dart';
import 'ui/inspector_dashboard.dart';

/// Global entry point for the package.
class FlutterApiInspector {
  FlutterApiInspector._();

  static ApiLogManager? _manager;
  static DioInspectorInterceptor? _interceptor;
  static InspectorConfig? _config;
  static GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  static bool _opening = false;

  static bool get isInitialized => _manager != null;

  /// Pass this (or your own key via [initialize]) as `navigatorKey:` of
  /// MaterialApp / GetMaterialApp so notification and shortcut taps can open
  /// the inspector from outside the widget tree.
  static GlobalKey<NavigatorState> get navigatorKey => _navigatorKey;

  static ApiLogManager get manager {
    final value = _manager;
    if (value == null) {
      throw StateError(
        'Call FlutterApiInspector.initialize() before using the inspector.',
      );
    }
    return value;
  }

  /// Call once in `main()` after `WidgetsFlutterBinding.ensureInitialized()`.
  ///
  /// When [InspectorConfig.enabled] is true this also starts the API-log
  /// notification and the app-icon long-press shortcut (each can be turned
  /// off in the config). Pass [navigatorKey] if your app already has one
  /// (e.g. `Get.key`).
  static void initialize({
    InspectorConfig config = const InspectorConfig(),
    GlobalKey<NavigatorState>? navigatorKey,
  }) {
    _manager?.dispose();
    _config = config;
    if (navigatorKey != null) _navigatorKey = navigatorKey;
    _manager = ApiLogManager(config: config);
    _interceptor = DioInspectorInterceptor(manager: _manager!, config: config);

    if (config.enabled &&
        (config.showNotification || config.enableLongPressShortcut)) {
      unawaited(
        InspectorNotifier.start(
          manager: _manager!,
          config: config,
          openInspector: openInspectorGlobal,
        ).catchError((Object e, StackTrace s) {
          debugPrint('FlutterApiInspector: notification setup failed: $e');
        }),
      );
    }
  }

  static Interceptor get dioInterceptor {
    final value = _interceptor;
    if (value == null) {
      throw StateError(
        'Call FlutterApiInspector.initialize() before accessing dioInterceptor.',
      );
    }
    return value;
  }

  /// Wraps an existing `package:http` client (keeps its TLS/pinning setup).
  /// Returns [inner] untouched if the inspector is not initialized/enabled.
  static http.Client wrapHttpClient(http.Client inner) {
    final config = _config;
    if (_manager == null || config == null || !config.enabled) return inner;
    return InspectorHttpClient(
      inner: inner,
      manager: _manager!,
      config: config,
    );
  }

  static void openInspector(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InspectorDashboard(manager: manager),
      ),
    );
  }

  /// Opens the inspector without a BuildContext (uses [navigatorKey]).
  static Future<void> openInspectorGlobal() async {
    final navigator = _navigatorKey.currentState;
    if (_manager == null || navigator == null || _opening) return;
    _opening = true;
    try {
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => InspectorDashboard(manager: manager),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  static bool get showFloatingButton => _config?.showFloatingButton ?? false;
}
