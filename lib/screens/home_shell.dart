import 'package:flutter/material.dart';

import '../services/app_state.dart';
import 'activity_screen.dart';
import 'analytics_screen.dart';
import 'coach_screen.dart';
import 'dashboard_screen.dart';
import 'profile_screen.dart';

/// Root shell with the five bottom navigation tabs:
/// Home, Activity, Analytics, Coach and Profile.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const List<Widget> _tabs = <Widget>[
    DashboardScreen(),
    ActivityScreen(),
    AnalyticsScreen(),
    CoachScreen(),
    ProfileScreen(),
  ];

  void _onDestinationSelected(int index) {
    // Refresh derived data when moving back to data-driven tabs so newly
    // added records are always reflected.
    if (index == 0 || index == 2 || index == 3) {
      AppState.instance.refresh();
    }
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: _tabs,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onDestinationSelected,
        destinations: const <Widget>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_run_outlined),
            selectedIcon: Icon(Icons.directions_run_rounded),
            label: 'Activity',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.psychology_alt_outlined),
            selectedIcon: Icon(Icons.psychology_alt_rounded),
            label: 'Coach',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
