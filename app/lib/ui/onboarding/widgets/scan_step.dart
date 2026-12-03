import 'package:flutter/material.dart';

import '../../../data/services/provisioning/provisioning_transport.dart';
import '../../../l10n/l10n.dart';
import '../../core/widgets/icon_badge.dart';
import '../../core/widgets/status_chip.dart';
import '../onboarding_controller.dart';
import 'step_layout.dart';

/// Step 1: put the node into pairing mode and pick it from the list.
class ScanStep extends StatelessWidget {
  const ScanStep({super.key, required this.controller});

  final OnboardingController controller;

  @override
  Widget build(BuildContext context) {
    final nodes = controller.nodes;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return StepLayout(
      icon: Icons.bluetooth_searching,
      title: l10n.onboardingScanTitle,
      message: l10n.onboardingScanMessage,
      busy: true,
      content: nodes.isEmpty
          ? Text(
              l10n.onboardingScanSearching,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            )
          : Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final node in nodes)
                    _NodeTile(
                      node: node,
                      known: controller.isKnown(node),
                      onTap: () => controller.select(node),
                    ),
                ],
              ),
            ),
    );
  }
}

class _NodeTile extends StatelessWidget {
  const _NodeTile({
    required this.node,
    required this.known,
    required this.onTap,
  });

  final DiscoveredNode node;
  final bool known;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final details = [
      _signalLabel(l10n, node.rssi),
      if (node.advert?.provisioned ?? false) l10n.onboardingScanWifiChange,
    ].join(' · ');

    return ListTile(
      leading: const IconBadge(icon: Icons.sensors),
      title: Text(node.name),
      subtitle: Text(details),
      trailing: known
          ? StatusChip.neutral(
              icon: Icons.check,
              label: l10n.onboardingScanAlreadyAdded,
            )
          : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  /// RSSI in words: the number alone means nothing to most people, and
  /// "closest first" is what helps pick the right node out of several.
  static String _signalLabel(AppLocalizations l10n, int rssi) {
    final distance = rssi >= -60
        ? l10n.onboardingSignalVeryClose
        : rssi >= -75
        ? l10n.onboardingSignalClose
        : l10n.onboardingSignalFar;
    return l10n.onboardingSignal(rssi, distance);
  }
}
