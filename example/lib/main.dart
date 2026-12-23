import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:api_inspector/api_inspector.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterApiInspector.initialize(config: InspectorConfig(enabled: kDebugMode));
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: FlutterApiInspector.navigatorKey,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final Dio _dio = Dio()..interceptors.add(FlutterApiInspector.dioInterceptor);

  Future<void> _call() async {
    try {
      await _dio.get('https://jsonplaceholder.typicode.com/todos/1');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('API Inspector example')),
      body: Center(
        child: ElevatedButton(
          onPressed: _call,
          child: const Text('Make API call'),
        ),
      ),
      floatingActionButton: FlutterApiInspector.showFloatingButton
          ? FloatingInspectorButton(manager: FlutterApiInspector.manager)
          : null,
    );
  }
}
