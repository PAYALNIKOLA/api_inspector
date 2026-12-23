import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:quick_actions/quick_actions.dart';

import '../core/api_log_model.dart';
import '../core/inspector_config.dart';
import '../core/log_manager.dart';

/// Shows a notification with recent API calls and registers the app-icon
/// long-press shortcut. Created and driven by `FlutterApiInspector`.
class InspectorNotifier {
  InspectorNotifier._();

  static const int _notificationId = 7001;
  // v2: Android cannot change a channel's importance after creation, so a new
  // id is needed to move from LOW (silent, no banner) to HIGH (heads-up banner).
  static const String _channelId = 'api_inspector_v2';
  static const String _channelName = 'API Inspector';
  static const String _shortcutType = 'open_api_inspector';
  static const int _inboxLines = 5;

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _pluginReady = false;
  static ApiLogManager? _manager;
  static InspectorConfig _config = const InspectorConfig();
  static VoidCallback? _openInspector;
  static Timer? _throttle;

  static Future<void> start({
    required ApiLogManager manager,
    required InspectorConfig config,
    required VoidCallback openInspector,
  }) async {
    if (kIsWeb) return;
    _manager?.removeListener(_onLogsChanged);
    _manager = manager;
    _config = config;
    _openInspector = openInspector;

    if (config.showNotification) {
      if (!_pluginReady) {
        await _plugin.initialize(
          InitializationSettings(
            android: AndroidInitializationSettings(
              config.androidNotificationIcon,
            ),
            iOS: const DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false,
            ),
          ),
          onDidReceiveNotificationResponse: (_) => _openInspector?.call(),
        );
        _pluginReady = true;
      }
      await _requestPermission();
      manager.addListener(_onLogsChanged);

      // App was launched by tapping the notification while terminated.
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        Future<void>.delayed(
          config.shortcutColdStartDelay,
          () => _openInspector?.call(),
        );
      }
    }

    if (config.enableLongPressShortcut) _setupShortcut();
  }

  static Future<void> _requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: false, sound: false);
  }

  static void _setupShortcut() {
    final quickActions = QuickActions();
    quickActions.initialize((type) {
      if (type != _shortcutType) return;
      // Cold start: wait for splash/login navigation to settle.
      Future<void>.delayed(
        _config.shortcutColdStartDelay,
        () => _openInspector?.call(),
      );
    });
    final icon = defaultTargetPlatform == TargetPlatform.iOS
        ? _config.shortcutIconIos
        : _config.shortcutIconAndroid;
    quickActions.setShortcutItems([
      ShortcutItem(
        type: _shortcutType,
        localizedTitle: _config.shortcutTitle,
        localizedSubtitle: _config.shortcutSubtitle,
        icon: icon,
      ),
    ]);
  }

  // At most one notification update per 400 ms.
  static void _onLogsChanged() {
    if (_throttle?.isActive ?? false) return;
    _throttle = Timer(const Duration(milliseconds: 400), _show);
  }

  static Future<void> _show() async {
    final logs = _manager?.logs ?? const <ApiLogModel>[];
    if (logs.isEmpty) {
      await _plugin.cancel(_notificationId);
      return;
    }
    final failed = logs.where((l) => l.isError).length;
    final title = failed > 0
        ? 'API Inspector • ${logs.length} calls • $failed failed'
        : 'API Inspector • ${logs.length} calls';

    await _plugin.show(
      _notificationId,
      title,
      _line(logs.first),
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'Recent API calls (debug only)',
          importance: Importance.high, // heads-up banner on Android
          priority: Priority.high,
          onlyAlertOnce: true, // banner once; later updates are silent
          visibility: NotificationVisibility.public,
          playSound: false,
          enableVibration: false,
          styleInformation: InboxStyleInformation(
            logs.take(_inboxLines).map(_line).toList(),
            contentTitle: title,
            summaryText: 'Tap to open inspector',
          ),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: false,
          presentSound: false,
        ),
      ),
    );
  }

  static String _line(ApiLogModel log) {
    final status = log.statusCode?.toString() ?? (log.isError ? 'ERR' : '...');
    final uri = Uri.tryParse(log.url);
    final path = uri == null || uri.path.isEmpty ? log.url : uri.path;
    return '${log.method} $status  $path';
  }
}
