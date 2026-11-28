import 'package:flutter/material.dart';

import '../theme.dart';

/// A small coloured badge carrying one piece of state.
///
/// Every status in the app goes through here, and it always ships an icon AND a
/// word alongside the colour. That is not politeness: the warning yellow has a
/// contrast ratio of 1.75:1 on the light surface, so as a bare dot it would be
/// both invisible and meaningless to anyone who cannot separate it from the
/// green. The tinted background with dark text is what makes it readable, and
/// the icon plus label is what makes it understandable.
class StatusChip extends StatelessWidget {
  const StatusChip._(this._kind, {required this.icon, required this.label});

  /// Fine: device online, plenty of water.
  const StatusChip.good({required IconData icon, required String label})
    : this._(_ChipKind.good, icon: icon, label: label);

  /// Worth a look: device offline, level running low.
  const StatusChip.warning({required IconData icon, required String label})
    : this._(_ChipKind.warning, icon: icon, label: label);

  /// Neither - nothing is wrong, there is simply nothing to report.
  const StatusChip.neutral({required IconData icon, required String label})
    : this._(_ChipKind.neutral, icon: icon, label: label);

  final IconData icon;
  final String label;

  // Private, like its type: callers pick a kind through the named
  // constructors, so that the set of possible statuses stays closed.
  final _ChipKind _kind;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    final (background, foreground) = switch (_kind) {
      _ChipKind.good => (colors.good.container, colors.good.onContainer),
      _ChipKind.warning => (
        colors.warning.container,
        colors.warning.onContainer,
      ),
      _ChipKind.neutral => (
        theme.colorScheme.surfaceContainerHighest,
        theme.colorScheme.onSurfaceVariant,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

enum _ChipKind { good, warning, neutral }
