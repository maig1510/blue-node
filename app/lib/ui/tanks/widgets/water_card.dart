import 'package:flutter/material.dart';

import '../../../domain/models/tank_level.dart';
import '../../../l10n/l10n.dart';
import '../../../utils/formatters.dart';
import '../../core/theme.dart';
import '../../core/widgets/icon_badge.dart';
import '../../core/widgets/pastel_card.dart';
import 'level_gauge.dart';
import 'tank_chips.dart';

/// The top of a tank's screen: how full it is.
///
/// Only water here - the fill percentage in the ring, the volume and the
/// capacity beside it. The weather at the tank has its own card, so nothing
/// next to the percentage can be mistaken for a property of the water.
class WaterCard extends StatelessWidget {
  /// A tank with a reading.
  const WaterCard({super.key, required TankLevel this.level})
    : emptyTitle = null,
      emptyMessage = null;

  /// No reading to show: still loading, or nothing measured / no sensor. The
  /// same card, so the screen does not jump when the level arrives.
  const WaterCard.empty({
    super.key,
    required String this.emptyTitle,
    this.emptyMessage,
  }) : level = null;

  final TankLevel? level;
  final String? emptyTitle;
  final String? emptyMessage;

  /// Below this inner width the figures move under the ring instead of
  /// squeezing in beside it.
  static const _stackBelowWidth = 260.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final level = this.level;

    return PastelCard(
      tone: context.colors.water,
      title: l10n.tankWater,
      icon: Icons.water_drop_outlined,
      // Only ever a warning: a tank with plenty of water says nothing.
      trailing: (level?.isLow ?? false) ? lowLevelChip(l10n) : null,
      child: switch (level) {
        final level? => LayoutBuilder(
          builder: (context, constraints) {
            final ring = _Ring(level: level);
            final volume = _Figure(
              label: l10n.tankVolume,
              value: l10n.formatLitres(level.volumeL),
            );
            final capacity = _Figure(
              label: l10n.tankCapacity,
              value: l10n.formatLitres(level.capacityL),
            );

            if (constraints.maxWidth < _stackBelowWidth) {
              return Column(
                children: [
                  ring,
                  const SizedBox(height: 16),
                  // Expanded, so each figure has a bounded width its
                  // FittedBox can shrink to.
                  Row(
                    children: [
                      Expanded(child: volume),
                      const SizedBox(width: 12),
                      Expanded(child: capacity),
                    ],
                  ),
                ],
              );
            }
            return Row(
              children: [
                ring,
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [volume, const SizedBox(height: 14), capacity],
                  ),
                ),
              ],
            );
          },
        ),
        null => _Empty(title: emptyTitle!, message: emptyMessage),
      },
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.level});

  final TankLevel level;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = context.colors.water.onContainer;

    return LevelRing(
      fraction: level.fraction,
      size: 144,
      // Scaled down rather than wrapped: "100.0 %" must stay on one line.
      // The ink goes on each span: textTheme styles carry onSurface, which
      // would win over a colour set on the parent.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: context.l10n.formatPercentValue(level.percent),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextSpan(
                text: ' %',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small label over a large value.
class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = context.colors.water.onContainer;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: ink)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              color: ink,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.title, this.message});

  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final ink = colors.water.onContainer;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          // On the ring's track colour: a water-blue badge would vanish into
          // the water-blue card.
          IconBadge(
            icon: Icons.water_drop_outlined,
            size: 56,
            tone: Tone(
              accent: colors.water.accent,
              container: colors.ringTrack,
              onContainer: colors.water.accent,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: ink),
              ),
            ),
        ],
      ),
    );
  }
}
