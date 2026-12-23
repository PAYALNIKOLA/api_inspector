import 'package:flutter/foundation.dart';

import 'api_log_model.dart';
import 'inspector_config.dart';

class ApiLogManager extends ChangeNotifier {
  ApiLogManager({this.config = const InspectorConfig()});

  final InspectorConfig config;
  final List<ApiLogModel> _logs = <ApiLogModel>[];
  int _nextId = 1;

  List<ApiLogModel> get logs => List<ApiLogModel>.unmodifiable(_logs);
  int get length => _logs.length;

  ApiLogModel? findById(int id) {
    for (final log in _logs) {
      if (log.id == id) return log;
    }
    return null;
  }

  int createId() => _nextId++;

  int add(ApiLogModel log) {
    if (!config.enabled) return -1;
    _logs.insert(0, log);
    if (_logs.length > config.maxLogs) {
      _logs.removeRange(config.maxLogs, _logs.length);
    }
    notifyListeners();
    return log.id;
  }

  void update(int id, ApiLogModel Function(ApiLogModel current) updater) {
    final index = _logs.indexWhere((item) => item.id == id);
    if (index == -1) return;
    _logs[index] = updater(_logs[index]);
    notifyListeners();
  }

  void clear() {
    _logs.clear();
    notifyListeners();
  }
}
