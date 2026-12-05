import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/services/api_exception.dart';
import '../../../data/stores/tank_store.dart';
import '../../../domain/models/history_metric.dart';
import '../../../domain/models/history_range.dart';
import '../../../domain/models/tank_history.dart';
import '../../../l10n/l10n.dart';
import '../../core/theme.dart';
import '../../core/widgets/pastel_card.dart';
import '../chart_series.dart';
import '../history_screen.dart';
import 'history_chart.dart';

/// The way into a tank's history from the tank screen: a card with the
/// level of the last 24 hours as a small chart.
///
/// The chart is fetched once when the card appears and again on the way back
/// from the history, not polled with the level above it: a day's line does
/// not change visibly in a few seconds. When it cannot be fetched, or there
/// is nothing in it, the card still leads to the history - just without the
/// chart.
class HistoryEntryCard extends StatefulWidget {
  const HistoryEntryCard({super.key, required this.tankId});

  final int tankId;

  @override
  State<HistoryEntryCard> createState() => _HistoryEntryCardState();
}

class _HistoryEntryCardState extends State<HistoryEntryCard> {
  TankHistory? _history;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final tanks = context.read<TankStore>();
    final period = const PresetRange(HistoryPreset.day).resolve(DateTime.now());
    try {
      final history = await tanks.fetchHistory(
        widget.tankId,
        from: period.from,
        to: period.to,
      );
      if (!mounted) return;
      setState(() => _history = history);
    } on ApiException catch (e) {
      // The card works without its chart; the level card above already
      // says when the server cannot be reached.
      debugPrint('history preview for tank ${widget.tankId}: $e');
    }
  }

  Future<void> _open() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => HistoryScreen(tankId: widget.tankId)),
    );
    if (mounted) unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final tone = context.colors.water;
    final history = _history;
    final series = history == null
        ? null
        : ChartSeries.of(
            history.points,
            HistoryMetric.level,
            LevelUnit.percent,
            history.bucket,
          );

    return PastelCard(
      tone: tone,
      soft: true,
      title: l10n.historyTitle,
      icon: Icons.show_chart,
      trailing: const Icon(Icons.chevron_right),
      onTap: _open,
      child: history == null || series == null || series.isEmpty
          ? Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(l10n.historyEntryHint),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.historyEntryLast24h,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tone.onContainer,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 56,
                  child: HistoryChart(
                    series: series,
                    from: history.from,
                    to: history.to,
                    valueAxis: const (min: 0, max: 100),
                    tone: tone,
                    // The card's soft wash, as PastelCard paints it.
                    background: tone.soft(context.colors.background),
                    compact: true,
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ),
    );
  }
}
