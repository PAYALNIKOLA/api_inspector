import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_log_model.dart';
import 'inspector_style.dart';

class RequestDetailsScreen extends StatelessWidget {
  const RequestDetailsScreen({super.key, required this.log});

  final ApiLogModel log;

  String _pretty(dynamic value) {
    if (value == null) return 'No data';
    try {
      if (value is String) {
        try {
          final decoded = jsonDecode(value);
          return const JsonEncoder.withIndent('  ').convert(decoded);
        } catch (_) {
          return value;
        }
      }
      return const JsonEncoder.withIndent('  ').convert(value);
    } catch (_) {
      return value.toString();
    }
  }

  Future<void> _copy(BuildContext context, String value, String label) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label copied')));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final requestText = _pretty(log.requestBody);
    final responseText = _pretty(log.responseBody);
    final callChain = log.callStack.isEmpty
        ? 'Call stack not available'
        : log.callStack.join('\n');

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: scheme.surfaceContainerLowest,
        appBar: AppBar(
          backgroundColor: scheme.surface,
          foregroundColor: InspectorStyle.onColor(scheme.surface),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: BackButton(color: InspectorStyle.onColor(scheme.surface)),
          title: const Text(
            'Request details',
            style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black),
          ),
          actions: [
            IconButton(
              tooltip: 'Copy URL',
              onPressed: () => _copy(context, log.url, 'URL'),
              icon: const Icon(Icons.link_rounded),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: Column(
          children: [
            _SummaryCard(log: log),
            const _TabSwitcher(),
            Expanded(
              child: TabBarView(
                children: [
                  _DetailsList(
                    sections: [
                      _DetailSection(
                        title: 'Request URL',
                        icon: Icons.link_rounded,
                        value: log.url,
                        onCopy: () => _copy(context, log.url, 'URL'),
                      ),
                      // _DetailSection(
                      //   title: 'Where it was called from',
                      //   icon: Icons.place_outlined,
                      //   value: _callerLocation(),
                      //   onCopy: () => _copy(
                      //     context,
                      //     _callerLocation(),
                      //     'API call location',
                      //   ),
                      // ),
                      _DetailSection(
                        title: 'Request headers',
                        icon: Icons.list_alt_rounded,
                        value: _pretty(log.requestHeaders),
                        onCopy: () => _copy(
                          context,
                          _pretty(log.requestHeaders),
                          'Request headers',
                        ),
                      ),
                      _DetailSection(
                        title: 'Request body',
                        icon: Icons.upload_rounded,
                        value: requestText,
                        onCopy: () =>
                            _copy(context, requestText, 'Request body'),
                      ),
                      _DetailSection(
                        title: 'Call chain',
                        icon: Icons.account_tree_outlined,
                        value: callChain,
                        collapsed: true,
                        onCopy: () =>
                            _copy(context, callChain, 'API call chain'),
                      ),
                    ],
                  ),
                  _DetailsList(
                    sections: [
                      if (log.error != null)
                        _DetailSection(
                          title: 'Error',
                          icon: Icons.error_outline_rounded,
                          value: log.error!,
                          accent: InspectorStyle.error,
                          onCopy: () => _copy(context, log.error!, 'Error'),
                        ),
                      _DetailSection(
                        title: 'Response body',
                        icon: Icons.download_rounded,
                        value: responseText,
                        onCopy: () =>
                            _copy(context, responseText, 'Response body'),
                      ),
                      _DetailSection(
                        title: 'Response headers',
                        icon: Icons.list_alt_rounded,
                        value: _pretty(log.responseHeaders),
                        collapsed: true,
                        onCopy: () => _copy(
                          context,
                          _pretty(log.responseHeaders),
                          'Response headers',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Big header: outcome in plain words, plus method, code, time and URL.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.log});

  final ApiLogModel log;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = InspectorStyle.statusColor(log);
    final url = InspectorStyle.splitUrl(log.url);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(InspectorStyle.statusIcon(log), color: color, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  InspectorStyle.statusText(log),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              InspectorPill(
                label: log.method.toUpperCase(),
                color: InspectorStyle.methodColor(log.method),
                filled: true,
              ),
              const SizedBox(width: 8),
              InspectorPill(
                label: InspectorStyle.statusLabel(log),
                color: color,
                filled: true,
              ),
              const Spacer(),
              Icon(
                Icons.timer_outlined,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                InspectorStyle.duration(log.duration),
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            url.path,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (url.host.isNotEmpty)
            Text(
              url.host,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// Pill-style Request / Response switcher.
class _TabSwitcher extends StatelessWidget {
  const _TabSwitcher();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: scheme.primary,
          borderRadius: BorderRadius.circular(11),
        ),
        labelColor: scheme.onPrimary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700),
        splashBorderRadius: BorderRadius.circular(11),
        tabs: const [
          Tab(height: 38, text: 'Request  ↑'),
          Tab(height: 38, text: 'Response  ↓'),
        ],
      ),
    );
  }
}

class _DetailsList extends StatelessWidget {
  const _DetailsList({required this.sections});

  final List<_DetailSection> sections;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: sections.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _SectionCard(section: sections[i]),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section});

  final _DetailSection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = section.accent ?? scheme.primary;

    final code = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SelectableText(
        section.value,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 12,
          height: 1.5,
        ),
      ),
    );

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: !section.collapsed,
          tilePadding: const EdgeInsets.fromLTRB(14, 2, 6, 2),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          leading: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(section.icon, size: 18, color: accent),
          ),
          title: Text(
            section.title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Copy',
                visualDensity: VisualDensity.compact,
                onPressed: section.onCopy,
                icon: Icon(
                  Icons.copy_rounded,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Icon(Icons.expand_more_rounded, color: scheme.onSurfaceVariant),
              const SizedBox(width: 6),
            ],
          ),
          children: [code],
        ),
      ),
    );
  }
}

class _DetailSection {
  const _DetailSection({
    required this.title,
    required this.icon,
    required this.value,
    required this.onCopy,
    this.collapsed = false,
    this.accent,
  });

  final String title;
  final IconData icon;
  final String value;
  final VoidCallback onCopy;
  final bool collapsed;
  final Color? accent;
}
