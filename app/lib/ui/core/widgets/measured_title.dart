import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';
import '../../../utils/time_format.dart';

/// A screen title with the time of the values below it: the tank's or the
/// device's name, and under it "Measured at …" once there is a reading.
class MeasuredTitle extends StatelessWidget {
  const MeasuredTitle({super.key, required this.name, this.measuredAt});

  final String name;
  final DateTime? measuredAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final measuredAt = this.measuredAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name, overflow: TextOverflow.ellipsis),
        if (measuredAt != null)
          Text(
            context.l10n.measuredLabel(measuredAt, now: DateTime.now()),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
