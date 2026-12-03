import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';
import 'icon_badge.dart';

/// A detail screen whose subject no longer exists - deleted on another phone,
/// or removed while this screen sat in the background.
///
/// Shown instead of a spinner that would never stop: the list is loaded and
/// the thing is simply not in it, so there is nothing to wait for.
class GoneScreen extends StatelessWidget {
  const GoneScreen({super.key, required this.title});

  /// What is gone, e.g. "This tank no longer exists".
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IconBadge(icon: Icons.search_off, size: 72),
              const SizedBox(height: 20),
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 20),
              FilledButton.tonal(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.l10n.commonBack),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
