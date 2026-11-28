import 'package:flutter/material.dart';

import '../devices/devices_screen.dart';
import '../tanks/tanks_screen.dart';

/// The two top-level sections: tanks and the nodes that watch them.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  // The tank and device lists start loading in AppProviders, not here.
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack rather than swapping children: switching tabs keeps each
      // screen's scroll position and avoids re-running its initState.
      body: IndexedStack(
        index: _index,
        children: const [TanksScreen(), DevicesScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.water_drop_outlined),
            selectedIcon: Icon(Icons.water_drop),
            label: 'Nádrže',
          ),
          NavigationDestination(
            icon: Icon(Icons.sensors_outlined),
            selectedIcon: Icon(Icons.sensors),
            label: 'Zariadenia',
          ),
        ],
      ),
    );
  }
}
