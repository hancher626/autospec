import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/garage_viewmodel.dart';
import 'explore_view.dart';
import 'garage_view.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final garageCount = context.select<GarageViewModel, int>((vm) => vm.count);

    final pages = [
      HeroMode(
        enabled: _currentIndex == 0,
        child: const ExploreView(),
      ),
      HeroMode(
        enabled: _currentIndex == 1,
        child: GarageView(
          onNavigateToExplore: () => setState(() => _currentIndex = 0),
        ),
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: garageCount > 0,
              label: Text('$garageCount'),
              child: const Icon(Icons.garage_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: garageCount > 0,
              label: Text('$garageCount'),
              child: const Icon(Icons.garage_rounded),
            ),
            label: 'My Garage',
          ),
        ],
      ),
    );
  }
}