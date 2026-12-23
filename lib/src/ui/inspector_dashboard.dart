import 'package:flutter/material.dart';

import '../core/api_log_model.dart';
import '../core/log_manager.dart';
import 'inspector_style.dart';
import 'request_details_screen.dart';

class InspectorDashboard extends StatefulWidget {
  const InspectorDashboard({super.key, required this.manager});

  final ApiLogManager manager;

  @override
  State<InspectorDashboard> createState() => _InspectorDashboardState();
}

class _InspectorDashboardState extends State<InspectorDashboard> {
  final TextEditingController _searchController = TextEditingController();
  String _filter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isSuccess(ApiLogModel log) => !log.isError && log.statusCode != null;

  List<ApiLogModel> _filteredLogs() {
    final query = _searchController.text.trim().toLowerCase();
    return widget.manager.logs.where((log) {
      final matchesQuery =
          query.isEmpty ||
          log.url.toLowerCase().contains(query) ||
          log.method.toLowerCase().contains(query) ||
          (log.statusCode?.toString().contains(query) ?? false);
      final matchesFilter = switch (_filter) {
        'Errors' => log.isError,
        'Success' => _isSuccess(log),
        _ => true,
      };
      return matchesQuery && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        foregroundColor: InspectorStyle.onColor(scheme.surface),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: BackButton(color: InspectorStyle.onColor(scheme.surface)),
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.network_check_rounded,
                size: 20,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'API Inspector',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Clear history',
            icon: const Icon(Icons.delete_sweep_rounded),
            onPressed: widget.manager.length == 0
                ? null
                : () => _confirmClear(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: AnimatedBuilder(
        animation: widget.manager,
        builder: (context, _) {
          final all = widget.manager.logs;
          final logs = _filteredLogs();
          final errors = all.where((l) => l.isError).length;
          final success = all.where(_isSuccess).length;
          final durations = all
              .where((l) => l.duration != null)
              .map((l) => l.duration!.inMilliseconds)
              .toList();
          final avg = durations.isEmpty
              ? null
              : Duration(
                  milliseconds:
                      durations.reduce((a, b) => a + b) ~/ durations.length,
                );

          return Column(
            children: [
              _StatsRow(
                total: all.length,
                success: success,
                errors: errors,
                average: avg,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search by URL, method or status',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                    filled: true,
                    fillColor: scheme.surface,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: scheme.outlineVariant),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: scheme.outlineVariant),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: scheme.primary, width: 1.6),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    _filterChip('All', all.length),
                    const SizedBox(width: 8),
                    _filterChip('Success', success),
                    const SizedBox(width: 8),
                    _filterChip('Errors', errors),
                  ],
                ),
              ),
              Expanded(
                child: logs.isEmpty
                    ? _EmptyState(
                        hasLogs: all.isNotEmpty,
                        onClearSearch: () {
                          _searchController.clear();
                          setState(() => _filter = 'All');
                        },
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: logs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final log = logs[index];
                          return _ApiLogTile(
                            log: log,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => RequestDetailsScreen(log: log),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _filterChip(String value, int count) {
    final selected = _filter == value;
    final scheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text('$value · $count'),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _filter = value),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
      ),
      selectedColor: scheme.primary,
      backgroundColor: scheme.surface,
      side: BorderSide(
        color: selected ? scheme.primary : scheme.outlineVariant,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(
          Icons.delete_sweep_rounded,
          color: InspectorStyle.error,
          size: 32,
        ),
        title: const Text('Clear API history?'),
        content: const Text(
          'This removes all captured requests. It cannot be undone.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: InspectorStyle.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (confirmed == true) widget.manager.clear();
  }
}

/// Four small summary tiles shown at the top of the dashboard.
class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.total,
    required this.success,
    required this.errors,
    required this.average,
  });

  final int total;
  final int success;
  final int errors;
  final Duration? average;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          _StatTile(
            label: 'Total',
            value: '$total',
            icon: Icons.swap_vert_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          _StatTile(
            label: 'Success',
            value: '$success',
            icon: Icons.check_circle_rounded,
            color: InspectorStyle.success,
          ),
          const SizedBox(width: 8),
          _StatTile(
            label: 'Errors',
            value: '$errors',
            icon: Icons.error_rounded,
            color: InspectorStyle.error,
          ),
          const SizedBox(width: 8),
          _StatTile(
            label: 'Avg time',
            value: InspectorStyle.duration(average),
            icon: Icons.bolt_rounded,
            color: InspectorStyle.warning,
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApiLogTile extends StatelessWidget {
  const _ApiLogTile({required this.log, required this.onTap});

  final ApiLogModel log;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColor = InspectorStyle.statusColor(log);
    final url = InspectorStyle.splitUrl(log.url);

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: statusColor, width: 4)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InspectorPill(
                    label: log.method.toUpperCase(),
                    color: InspectorStyle.methodColor(log.method),
                  ),
                  const SizedBox(width: 8),
                  InspectorPill(
                    label: InspectorStyle.statusLabel(log),
                    color: statusColor,
                    icon: InspectorStyle.statusIcon(log),
                  ),
                  const Spacer(),
                  Text(
                    InspectorStyle.timeAgo(log.startedAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                url.path,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (url.host.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  url.host,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    log.duration == null
                        ? 'In progress'
                        : InspectorStyle.duration(log.duration),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: scheme.outline,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasLogs, required this.onClearSearch});

  final bool hasLogs;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasLogs
                    ? Icons.search_off_rounded
                    : Icons.network_check_rounded,
                size: 44,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              hasLogs ? 'No matching requests' : 'No API calls yet',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              hasLogs
                  ? 'Try a different search or filter.'
                  : 'Use your app and every API call will show up here.',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (hasLogs) ...[
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: onClearSearch,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reset filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
