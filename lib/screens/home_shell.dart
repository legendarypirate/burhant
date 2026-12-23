import 'package:flutter/material.dart';

import '../features/attendance/attendance_tab.dart';
import '../features/profile/profile_tab.dart';
import '../features/requests/requests_tab.dart';
import '../theme/app_theme.dart';

/// Bottom-navigation shell: attendance, requests, profile.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.onSignedOut});

  final Future<void> Function() onSignedOut;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const AttendanceTab(),
          const RequestsTab(),
          ProfileTab(onSignedOut: widget.onSignedOut),
        ],
      ),
      bottomNavigationBar: AppNavigationBar(
        selectedIndex: _index,
        onSelected: (index) => setState(() => _index = index),
      ),
    );
  }
}

/// Ирц / Хүсэлт / Профайл, white with a hairline on top.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.access_time_rounded),
            selectedIcon: Icon(Icons.access_time_filled_rounded),
            label: 'Ирц',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description_rounded),
            label: 'Хүсэлт',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Профайл',
          ),
        ],
      ),
    );
  }
}
