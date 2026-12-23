# api_inspector

Reusable in-app API inspector for Flutter applications.

## Features

- Dio interceptor and `package:http` client wrapper
- In-memory request history, search and success/error filters
- Request/response headers and bodies
- Sensitive header and JSON-key redaction
- Best-effort caller file/function/line and captured stack frames
- Copyable request details and call stack
- Floating inspector button


## Quick setup for any app (notification + app-icon long-press)

1. `pubspec.yaml`
   ```yaml
   dependencies:
     api_inspector: ^0.4.0
   ```
2. `main()` (after `WidgetsFlutterBinding.ensureInitialized()`, before any API call):
   ```dart
   FlutterApiInspector.initialize(
     config: InspectorConfig(enabled: kDebugMode),
     navigatorKey: Get.key, // only for GetX apps; otherwise pass
                            // FlutterApiInspector.navigatorKey to MaterialApp(navigatorKey: ...)
   );
   ```
3. Attach to your HTTP layer:
   - `package:http` -> `final client = FlutterApiInspector.wrapHttpClient(existingClient);`
   - Dio -> `dio.interceptors.add(FlutterApiInspector.dioInterceptor);`
4. One-time native setup (cannot be done from a Dart-only package):
   - **Android** `AndroidManifest.xml`: `<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>`
     and enable core library desugaring in `android/app/build.gradle`
     (`isCoreLibraryDesugaringEnabled = true` + `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")`).
   - **iOS** `AppDelegate.swift`: `import UserNotifications` and, in
     `didFinishLaunchingWithOptions` before `return super...`:
     `UNUserNotificationCenter.current().delegate = self`

Result: a notification listing recent API calls (tap opens the inspector) and an
"API Inspector" item when long-pressing the app icon. Turn either off with
`InspectorConfig(showNotification: false, enableLongPressShortcut: false)`.
Optional shortcut icons: `shortcutIconIos` (asset name) / `shortcutIconAndroid` (drawable name).
When `enabled` is false nothing is captured, no notification is shown and no shortcut is registered.

## Add to a project

```yaml
dependencies:
  api_inspector: ^0.4.0
```

Or run `flutter pub add api_inspector`.

## Initialize

```dart
import 'package:flutter/foundation.dart';
import 'package:api_inspector/api_inspector.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterApiInspector.initialize(
    config: InspectorConfig(enabled: kDebugMode),
  );
  runApp(const MyApp());
}
```

## Dio integration

```dart
final dio = Dio()
  ..interceptors.add(FlutterApiInspector.dioInterceptor);
```

## package:http integration (including an existing pinned client)

Wrap the existing client; do not replace its TLS/certificate-pinning setup:

```dart
final http.Client pinnedClient = SslPinning.client;

final http.Client inspectedClient = InspectorHttpClient(
  inner: pinnedClient,
  manager: FlutterApiInspector.manager,
  config: InspectorConfig(enabled: kDebugMode),
);
```

Use `inspectedClient` for the existing requests where `pinnedClient` was used.
Keep ownership/closing behaviour consistent with the app's existing client lifecycle.

`InspectorHttpClient` buffers request and response bodies to capture them and replay
the response to the caller. It is intended for ordinary JSON API traffic. Do not use
it for large file downloads, uploads, or streaming endpoints without adapting the
capture strategy. Test certificate pinning and response parsing on real devices.

## Add the inspector button

```dart
Scaffold(
  body: const YourPage(),
  floatingActionButton: FlutterApiInspector.showFloatingButton
      ? FloatingInspectorButton(manager: FlutterApiInspector.manager)
      : null,
);
```

## Caller location caveat

Caller file/function/line and stack frames are best-effort debug diagnostics.
Dart async boundaries, optimizations and platform/runtime differences can omit
some application frames. The package displays captured frames; it cannot guarantee
a complete logical widget-to-controller-to-network call chain.

## Security

Keep capture disabled in production. Redaction is best-effort and key-based.
Logs are stored in memory only. Review captured payloads and avoid logging secrets.
