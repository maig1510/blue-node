import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/stores/settings_store.dart';
import '../../data/stores/tank_store.dart';
import '../../domain/models/history_metric.dart';
import '../../domain/models/history_range.dart';
import '../../domain/models/tank.dart';
import '../../domain/models/tank_history.dart';
import '../../l10n/l10n.dart';
import '../../utils/time_format.dart';
import '../core/api_error_text.dart';
import '../core/polling_state.dart';
import '../core/theme.dart';
import '../core/widgets/gone_screen.dart';
import 'chart_series.dart';
import 'history_controller.dart';
import 'history_text.dart';
import 'widgets/history_chart.dart';
import 'widgets/history_panel.dart';
import 'widgets/history_readout.dart';

/// A tank's history: one chart per chosen metric, over one of the preset
/// periods or over days the user picked.
///
/// Which metrics, percent or litres, and the preset are remembered
/// (SettingsStore); a custom period is not - it answers one question, and
/// the next visit starts from the preset again.
///
/// A period that reaches up to now is refreshed every minute, which is as
/// often as its points can change; one that has ended is loaded once.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.tankId});

  final int tankId;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with PollingState<HistoryScreen> {
  // Created on first use - the first poll, from PollingState's initState.
  late final HistoryController _controller = HistoryController(
    context.read<TankStore>(),
    widget.tankId,
    PresetRange(context.read<SettingsStore>().historyPreset),
  );

  @override
  Duration get pollInterval => const Duration(minutes: 1);

  @override
  Future<void> poll() async {
    // A period that has ended does not change; it was loaded when chosen.
    if (!_controller.isLive && _controller.history != null) return;
    await _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _show(HistoryRange range) {
    _controller.setRange(range);
    unawaited(_controller.load());
  }

  void _choosePreset(HistoryPreset preset) {
    unawaited(context.read<SettingsStore>().setHistoryPreset(preset));
    _show(PresetRange(preset));
  }

  /// Switch one chart on or off. The current choice is read from the store,
  /// not from the build the chip was made in: two taps can land before the
  /// screen is rebuilt in between.
  void _toggleMetric(
    SettingsStore settings,
    HistoryMetric metric, {
    required bool on,
  }) {
    final metrics = {
      ...settings.historyMetrics.where((m) => m != metric),
      if (on) metric,
    };
    if (metrics.isEmpty) return;
    unawaited(settings.setHistoryMetrics(metrics));
  }

  Future<void> _pickDays(Tank tank) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = switch (_controller.range) {
      final CustomRange range => range,
      final PresetRange range => range.asDays(now),
    };
    // Nothing was measured before the tank existed; the calendar starts there.
    final created = tank.createdAt.toLocal();
    final firstDate = DateTime(created.year, created.month, created.day);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: today,
      initialDateRange: DateTimeRange(
        start: current.firstDay.isBefore(firstDate)
            ? firstDate
            : current.firstDay,
        end: current.lastDay,
      ),
      helpText: context.l10n.historyPickDays,
    );
    if (picked == null || !mounted) return;
    _show(CustomRange(picked.start, picked.end));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tankStore = context.watch<TankStore>();
    final tank = tankStore.byId(widget.tankId);
    if (tank == null) {
      return tankStore.loaded
          ? GoneScreen(title: l10n.tankGone)
          : const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final settings = context.watch<SettingsStore>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.historyScreenTitle(tank.name))),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => _buildBody(context, tank, settings),
      ),
    );
  }

  Widget _buildBody(BuildContext context, Tank tank, SettingsStore settings) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final now = DateTime.now();
    final range = _controller.range;
    final history = _controller.history;
    final error = _controller.error;
    final metrics = [
      for (final metric in HistoryMetric.values)
        if (settings.historyMetrics.contains(metric)) metric,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            // Compact, tight and without the check mark - the fill marks the
            // choice - so the five fit on one line of a phone.
            for (final preset in HistoryPreset.values)
              ChoiceChip(
                label: Text(l10n.historyPresetChip(preset)),
                selected: range == PresetRange(preset),
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                onSelected: (_) => _choosePreset(preset),
              ),
            ChoiceChip(
              avatar: const Icon(Icons.calendar_month_outlined),
              label: Text(l10n.historyCustom),
              selected: range is CustomRange,
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              onSelected: (_) => _pickDays(tank),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            IconButton(
              onPressed:
                  // No earlier period once this one starts before the tank.
                  range.resolve(now).from.isAfter(tank.createdAt)
                  ? () => _show(range.shifted(-1, now))
                  : null,
              icon: const Icon(Icons.chevron_left),
              tooltip: l10n.historyPrevious,
            ),
            Expanded(
              child: Text(
                l10n.historyRangeLabel(range),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              onPressed: range.canShiftForward(now)
                  ? () => _show(range.shifted(1, now))
                  : null,
              icon: const Icon(Icons.chevron_right),
              tooltip: l10n.historyNext,
            ),
            if (range is CustomRange)
              IconButton(
                onPressed: () => _show(PresetRange(settings.historyPreset)),
                icon: const Icon(Icons.close),
                tooltip: l10n.historyClearCustom,
              ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final metric in HistoryMetric.values)
              _metricChip(
                context,
                metric,
                selected: metrics.contains(metric),
                // The last chart stays: a chart screen without a chart
                // would only look broken.
                onSelected: metrics.length == 1 && metrics.contains(metric)
                    ? null
                    : (on) => _toggleMetric(settings, metric, on: on),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (error != null) ...[
          Card(
            margin: EdgeInsets.zero,
            color: theme.colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(l10n.apiError(error)),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_controller.loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (history != null)
          ..._buildCharts(context, history, metrics, settings),
      ],
    );
  }

  /// A metric's chip, in the hue of its panel: the icon in the tone's ink
  /// always, and the whole chip filled with it while the chart is shown.
  Widget _metricChip(
    BuildContext context,
    HistoryMetric metric, {
    required bool selected,
    required ValueChanged<bool>? onSelected,
  }) {
    final tone = historyMetricStyle(context.colors, metric).tone;
    return FilterChip(
      avatar: Icon(
        historyMetricStyle(context.colors, metric).icon,
        color: tone.onContainer,
      ),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      label: Text(context.l10n.historyMetricName(metric)),
      labelStyle: selected ? TextStyle(color: tone.onContainer) : null,
      selectedColor: tone.selected,
      selected: selected,
      onSelected: onSelected,
    );
  }

  List<Widget> _buildCharts(
    BuildContext context,
    TankHistory history,
    List<HistoryMetric> metrics,
    SettingsStore settings,
  ) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    if (history.points.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Column(
            children: [
              Icon(
                Icons.timeline,
                size: 40,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.historyEmpty,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ];
    }

    final timeAxis = TimeAxis.forSpan(history.to.difference(history.from));
    final selectedTime = _controller.selected;
    final selected = selectedTime == null
        ? null
        : history.points.where((p) => p.time == selectedTime).firstOrNull;
    final selectedX = selected == null
        ? null
        : pointX(selected, history.bucket);

    void select(double x) => _controller.select(
      nearestPoint(history.points, history.bucket, x)?.time,
    );

    return [
      HistoryReadout(
        point: selected,
        bucket: history.bucket,
        metrics: metrics,
        unit: settings.historyLevelUnit,
        onClose: () => _controller.select(null),
      ),
      for (final metric in metrics) ...[
        const SizedBox(height: 12),
        HistoryPanel(
          metric: metric,
          unit: settings.historyLevelUnit,
          history: history,
          timeAxis: timeAxis,
          selectedX: selectedX,
          onSelect: select,
          onUnitChanged: (unit) =>
              unawaited(settings.setHistoryLevelUnit(unit)),
        ),
      ],
      const SizedBox(height: 12),
      Text(
        l10n.historyBucket(l10n.formatBucket(history.bucket)),
        textAlign: TextAlign.center,
        style: muted,
      ),
    ];
  }
}
