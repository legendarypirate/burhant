import 'package:flutter/material.dart';

import '../features/attendance/attendance_tab.dart';
import '../features/profile/profile_tab.dart';
import '../features/requests/requests_tab.dart';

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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.access_time_outlined),
            selectedIcon: Icon(Icons.access_time_filled),
            label: 'Ирц',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Хүсэлт',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Профайл',
          ),
        ],
      ),
    );
  }
}
