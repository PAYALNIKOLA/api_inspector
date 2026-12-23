import 'package:flutter/material.dart';

import '../core/log_manager.dart';
import 'inspector_dashboard.dart';

/// Place this widget in a host Scaffold's `floatingActionButton` slot.
class FloatingInspectorButton extends StatelessWidget {
  const FloatingInspectorButton({
    super.key,
    required this.manager,
    this.label = 'API Inspector',
  });

  final ApiLogManager manager;
  final String label;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: 'api_inspector_fab',
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => InspectorDashboard(manager: manager),
          ),
        );
      },
      icon: const Icon(Icons.network_check),
      label: Text(label),
    );
  }
}
