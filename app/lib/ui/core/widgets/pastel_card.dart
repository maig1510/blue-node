import 'package:flutter/material.dart';

import '../theme.dart';

/// A titled block on a pastel tone - the building block of the tank screen.
///
/// Full strength ([soft] false) for the cards that carry the readings, a
/// lighter wash for the detail sections under them. The tone is decoration,
/// not state: a yellow section is not a warning. Warnings go in [trailing], as
/// a chip with an icon and a word.
///
/// Everything inside inherits the tone's ink - text, icons and list tiles - so
/// it stays at the contrast measured for that tone. Note that textTheme styles
/// carry their own colour: content that uses one must set the ink itself.
class PastelCard extends StatelessWidget {
  const PastelCard({
    super.key,
    required this.tone,
    required this.title,
    this.icon,
    this.trailing,
    this.soft = false,
    this.onTap,
    required this.child,
  });

  final Tone tone;
  final String title;
  final IconData? icon;

  /// Right of the title: a warning chip, or nothing.
  final Widget? trailing;

  final bool soft;

  /// Makes the whole card a button - the history card on the tank screen
  /// opens the history. The ripple paints on the tint, see build.
  final VoidCallback? onTap;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = tone.onContainer;

    final content = Padding(
      padding: EdgeInsets.fromLTRB(18, 14, 18, soft ? 10 : 18),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: ink),
        child: IconTheme.merge(
          data: IconThemeData(color: ink),
          child: ListTileTheme.merge(
            textColor: ink,
            iconColor: ink,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Fixed height, so a chip turning up does not push the
                // content down.
                SizedBox(
                  height: 32,
                  child: Row(
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 18),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      ?trailing,
                    ],
                  ),
                ),
                SizedBox(height: soft ? 4 : 10),
                child,
              ],
            ),
          ),
        ),
      ),
    );

    // A Material rather than a decorated Container, so ripples from list tiles
    // inside paint on the tint instead of underneath it. The InkWell only when
    // the card is a button: it brings focus and tap semantics that would
    // otherwise change what screen readers find inside every card.
    return Material(
      color: soft ? tone.soft(context.colors.background) : tone.container,
      borderRadius: BorderRadius.circular(soft ? 24 : 28),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

/// One label/value line inside a [PastelCard]: the value in bold, the label
/// plain.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  // No textTheme style here on purpose: those carry onSurface as their colour
  // and would override the card's ink. The inherited DefaultTextStyle is
  // already bodyMedium in the card's colour.
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(width: 16),
          // The value takes the rest, right-aligned, and wraps there if a
          // tank name is long - the labels are short and never need to.
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
