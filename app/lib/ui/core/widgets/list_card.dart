import 'package:flutter/material.dart';

/// One row of a list screen, as a card: the tank list and the device list
/// both use it, so their cards come out the same height by construction
/// rather than by keeping two sets of spacings in step.
///
///     [leading]  title                 [trailing]
///                subtitle
///     ──────────── bar (10 dp) ──────────────────
///     footerStart                     footerEnd
///
/// The [bar] slot is always [barHeight] tall - a level bar on a tank, a rule
/// on a device - and the footer styles are fixed here, so neither card can
/// grow on its own, at any text scale.
class ListCard extends StatelessWidget {
  const ListCard({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.bar,
    required this.footerStart,
    this.footerEnd,
    required this.onTap,
  });

  static const barHeight = 10.0;

  final Widget leading;
  final String title;
  final String? subtitle;

  /// A status chip, or nothing.
  final Widget? trailing;

  final Widget bar;

  /// The card's main figure, in bold.
  final Widget footerStart;

  /// A quieter detail on the right.
  final Widget? footerEnd;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  leading,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: quiet,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    trailing!,
                  ],
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(height: barHeight, child: bar),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DefaultTextStyle.merge(
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      child: footerStart,
                    ),
                  ),
                  if (footerEnd != null) ...[
                    const SizedBox(width: 8),
                    DefaultTextStyle.merge(style: quiet, child: footerEnd!),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
