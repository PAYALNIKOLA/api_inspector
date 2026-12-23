class InspectorConfig {
  const InspectorConfig({
    this.enabled = true,
    this.showFloatingButton = true,
    this.showNotification = true,
    this.enableLongPressShortcut = true,
    this.shortcutTitle = 'API Inspector',
    this.shortcutSubtitle = 'View recent API calls',
    this.shortcutIconIos,
    this.shortcutIconAndroid,
    this.androidNotificationIcon = '@mipmap/ic_launcher',
    this.shortcutColdStartDelay = const Duration(seconds: 3),
    this.maxLogs = 500,
    this.maxBodyLength = 100000,
    this.redactedHeaders = const <String>{
      'authorization',
      'proxy-authorization',
      'cookie',
      'set-cookie',
      'x-api-key',
    },
    this.redactedKeys = const <String>{
      'password',
      'passwd',
      'token',
      'access_token',
      'refresh_token',
      'authorization',
      'otp',
      'secret',
      'api_key',
      'apikey',
    },
  }) : assert(maxLogs > 0),
       assert(maxBodyLength > 0);

  final bool enabled;
  final bool showFloatingButton;

  /// Show/update a notification with the latest API calls. Tapping it opens
  /// the inspector. Only active while [enabled] is true.
  final bool showNotification;

  /// Add an app-icon long-press shortcut that opens the inspector.
  final bool enableLongPressShortcut;
  final String shortcutTitle;
  final String shortcutSubtitle;

  /// Optional shortcut icons. iOS: image-set name in Assets.xcassets.
  /// Android: drawable resource name. Null = no icon.
  final String? shortcutIconIos;
  final String? shortcutIconAndroid;

  /// Android small icon used by the notification.
  final String androidNotificationIcon;

  /// When the app is cold-started from the shortcut, wait this long (for
  /// splash/login navigation to settle) before opening the inspector.
  final Duration shortcutColdStartDelay;
  final int maxLogs;
  final int maxBodyLength;
  final Set<String> redactedHeaders;
  final Set<String> redactedKeys;
}
