import 'package:flutter/material.dart';

import 'chat_screen.dart';
import 'computer_agent_screen.dart';
import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'tasks_screen.dart';

/// Responsive shell using NavigationBar on phones and NavigationRail on wide tablets/foldables.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _selectTab(int idx) => setState(() => _index = idx);

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(onNavigateTab: _selectTab),
      const ChatScreen(),
      const ComputerAgentScreen(),
      const TasksScreen(),
      const SettingsScreen(),
    ];

    final wide = MediaQuery.of(context).size.width >= 760;

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _selectTab,
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(icon: Icon(Icons.dashboard_rounded), label: Text('Hub')),
                NavigationRailDestination(icon: Icon(Icons.chat_bubble_outline_rounded), label: Text('Chat')),
                NavigationRailDestination(icon: Icon(Icons.desktop_windows_rounded), label: Text('Desktop')),
                NavigationRailDestination(icon: Icon(Icons.history_rounded), label: Text('Tasks')),
                NavigationRailDestination(icon: Icon(Icons.settings_rounded), label: Text('Settings')),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: pages[_index]),
          ],
        ),
      );
    }

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _selectTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: 'Hub'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline_rounded), label: 'Chat'),
          NavigationDestination(icon: Icon(Icons.desktop_windows_rounded), label: 'Desktop'),
          NavigationDestination(icon: Icon(Icons.history_rounded), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.settings_rounded), label: 'Settings'),
        ],
      ),
    );
  }
}
