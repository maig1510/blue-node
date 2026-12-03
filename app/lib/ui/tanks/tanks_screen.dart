import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/stores/tank_store.dart';
import '../../domain/models/tank.dart';
import '../../domain/models/tank_level.dart';
import '../../l10n/l10n.dart';
import '../../utils/formatters.dart';
import '../core/api_error_text.dart';
import '../core/widgets/async_view.dart';
import '../core/widgets/brand.dart';
import '../core/widgets/icon_badge.dart';
import '../core/widgets/list_card.dart';
import '../core/widgets/status_chip.dart';
import '../settings/widgets/settings_button.dart';
import 'tank_detail_screen.dart';
import 'tank_form_screen.dart';
import 'tank_shape_text.dart';
import 'widgets/level_gauge.dart';
import 'widgets/tank_chips.dart';

/// Every tank, with how full it is.
///
/// The levels come from TankStore, which fetches them after every refresh, in
/// parallel. They are not polled here - that would be one request per tank
/// per tick; the detail screen is where the live view lives, and its polling
/// keeps the store's entry fresh for when the user comes back.
class TanksScreen extends StatelessWidget {
  const TanksScreen({super.key});

  Future<void> _refresh(BuildContext context) =>
      context.read<TankStore>().refresh();

  Future<void> _openForm(BuildContext context) => Navigator.of(context)
      .push<void>(MaterialPageRoute(builder: (_) => const TankFormScreen()));

  Future<void> _openDetail(BuildContext context, Tank tank) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => TankDetailScreen(tankId: tank.id)),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        // The screen's name is on the navigation bar; the top carries the brand.
        title: const BlueNodeWordmark(),
        actions: [
          IconButton(
            onPressed: () => _refresh(context),
            icon: const Icon(Icons.refresh),
            tooltip: l10n.commonRefresh,
          ),
          const SettingsButton(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.tanksAdd),
      ),
      // Only the list rebuilds on a store change; the app bar and button do not
      // depend on it.
      body: Consumer<TankStore>(
        builder: (context, store, _) {
          return AsyncView(
            loading: store.loading,
            loaded: store.loaded,
            error: store.error == null ? null : l10n.apiError(store.error!),
            isEmpty: store.tanks.isEmpty,
            emptyMessage: l10n.tanksEmpty,
            onRetry: () => _refresh(context),
            child: RefreshIndicator(
              onRefresh: () => _refresh(context),
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: store.tanks.length,
                itemBuilder: (context, index) {
                  final tank = store.tanks[index];
                  return _TankTile(
                    tank: tank,
                    level: store.levels[tank.id],
                    onTap: () => _openDetail(context, tank),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TankTile extends StatelessWidget {
  const _TankTile({
    required this.tank,
    required this.level,
    required this.onTap,
  });

  final Tank tank;
  final TankLevel? level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final level = this.level;

    return ListCard(
      // The footprint icon says what shape this is.
      leading: IconBadge(icon: tank.shapeInfo.icon),
      title: tank.name,
      subtitle: l10n.tankShapeName(tank.shapeInfo),
      trailing: _levelChip(l10n, level),
      bar: LevelBar(fraction: level?.fraction ?? 0),
      footerStart: Text(
        level == null ? '—' : l10n.formatPercent(level.percent),
      ),
      footerEnd: level == null
          ? null
          : Text(l10n.formatVolumeOfCapacity(level.volumeL, level.capacityL)),
      onTap: onTap,
    );
  }
}

/// What a row says about its level - only when there is something to say: a
/// warning when the water runs low, or that there is no reading at all. A tank
/// that is fine gets no chip.
StatusChip? _levelChip(AppLocalizations l10n, TankLevel? level) {
  if (level == null) return noReadingChip(l10n);
  return level.isLow ? lowLevelChip(l10n) : null;
}
