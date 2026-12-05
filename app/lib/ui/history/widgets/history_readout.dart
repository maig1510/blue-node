import 'package:flutter/material.dart';

import '../../../domain/models/history_metric.dart';
import '../../../domain/models/tank_history.dart';
import '../../../l10n/l10n.dart';
import '../../../utils/time_format.dart';
import '../../core/theme.dart';
import '../history_text.dart';
import 'history_chart.dart';

/// Above the charts: the values of every shown metric at the point being
/// read, or a hint that touching a chart picks one.
///
/// One readout for all charts rather than a tooltip in each: the point of
/// several charts on one time axis is to read them together - how high the
/// water stood when the frost came.
class HistoryReadout extends StatelessWidget {
  const HistoryReadout({
    super.key,
    required this.point,
    required this.bucket,
    required this.metrics,
    required this.unit,
    required this.onClose,
  });

  /// The point being read, or null for the hint.
  final HistoryPoint? point;

  final Duration bucket;

  /// The metrics shown, in panel order.
  final List<HistoryMetric> metrics;

  final LevelUnit unit;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final colors = context.colors;
    final muted = theme.colorScheme.onSurfaceVariant;
    final point = this.point;

    if (point == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.touch_app_outlined, size: 18, color: muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.historyTouchHint,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.formatPointTime(point.time, bucket),
                    style: theme.textTheme.labelMedium?.copyWith(color: muted),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      for (final metric in metrics)
                        _Value(
                          icon: historyMetricStyle(colors, metric).icon,
                          ink: historyMetricStyle(
                            colors,
                            metric,
                          ).tone.onContainer,
                          text: switch (point.valueOf(metric, unit)) {
                            final value? => l10n.formatMetric(
                              metric,
                              unit,
                              value.value,
                            ),
                            null => '—',
                          },
                          label: l10n.historyMetricName(metric),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onClose,
              icon: const Icon(Icons.close),
              tooltip: l10n.commonClose,
            ),
          ],
        ),
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value({
    required this.icon,
    required this.ink,
    required this.text,
    required this.label,
  });

  final IconData icon;
  final Color ink;
  final String text;

  /// The metric's name, for screen readers: the icon alone says nothing.
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label $text',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: ink),
          const SizedBox(width: 4),
          Text(
            text,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
