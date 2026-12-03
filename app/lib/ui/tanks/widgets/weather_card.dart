import 'package:flutter/material.dart';

import '../../../domain/models/environment.dart';
import '../../../l10n/l10n.dart';
import '../../../utils/formatters.dart';
import '../../core/theme.dart';
import '../../core/widgets/icon_badge.dart';
import '../../core/widgets/pastel_card.dart';
import 'temperature_badge.dart';

/// The air at the tank, from the node's BME280: temperature, humidity and
/// pressure, side by side under a "Weather" title.
///
/// A card of its own, apart from the water, so the temperature cannot be read
/// as the temperature of the water.
///
/// No chips: frost and heat show on the temperature badge itself - a
/// snowflake and sparkles, or a sun with rays - shapes that read without the
/// colour, with "Frost" / "Hot" for screen readers (see [TemperatureBadge]).
///
/// The badges sit on the plain card colour: each tone's ink stays, only the
/// disc changes, so none of them vanishes into the green.
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key, required this.environment});

  /// Null when the reading came without it: the node's BME280 is faulty.
  final Environment? environment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final l10n = context.l10n;
    final env = environment;

    Tone onCard(Tone tone) => Tone(
      accent: tone.accent,
      container: colors.card,
      onContainer: tone.onContainer,
    );

    return PastelCard(
      tone: colors.green,
      title: l10n.weatherTitle,
      icon: Icons.wb_cloudy_outlined,
      child: switch (env) {
        // Every node has a BME280: no values is a fault, so say so rather
        // than leave the card empty.
        null => Row(
          children: [
            const Icon(Icons.sensors_off_outlined, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.weatherSensorSilent,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.green.onContainer,
                ),
              ),
            ),
          ],
        ),
        final env => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Measure(
                badge: TemperatureBadge(
                  environment: env,
                  mildTone: onCard(colors.yellow),
                ),
                value: l10n.formatTemperature(env.temperatureC),
                label: l10n.weatherTemperature,
              ),
            ),
            Expanded(
              child: _Measure(
                badge: IconBadge(
                  icon: Icons.water_drop_outlined,
                  tone: onCard(colors.blue),
                  size: 36,
                ),
                value: l10n.formatHumidity(env.humidityPct),
                label: l10n.weatherHumidity,
              ),
            ),
            Expanded(
              child: _Measure(
                badge: IconBadge(
                  icon: Icons.speed,
                  tone: onCard(colors.green),
                  size: 36,
                ),
                value: l10n.formatPressure(env.pressureHpa),
                label: l10n.weatherPressure,
              ),
            ),
          ],
        ),
      },
    );
  }
}

/// One column: badge, value, and what the value is.
class _Measure extends StatelessWidget {
  const _Measure({
    required this.badge,
    required this.value,
    required this.label,
  });

  final Widget badge;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = context.colors.green.onContainer;

    return Column(
      children: [
        badge,
        // The sun's rays reach about 10 px past the badge; keep them off the
        // number.
        const SizedBox(height: 14),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: ink,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: ink)),
      ],
    );
  }
}
