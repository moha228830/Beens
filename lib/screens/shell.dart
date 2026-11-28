import 'package:flutter/material.dart';

import '../session.dart';
import 'community.dart';
import 'home.dart';
import 'knowledge.dart';
import 'profile.dart';
import 'requests.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final Set<int> _opened = {0}; // a tab is built (and loads its data) the first time it is opened, not at start

  void _go(int i) {
    setState(() {
      _index = i;
      _opened.add(i);
    });
    appState.refreshMe();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final keeper = appState.approvedKeeper;
        return Scaffold(
          body: IndexedStack(
            index: _index,
            children: [
              HomeScreen(onTab: _go),
              _opened.contains(1) ? const RequestsScreen() : const SizedBox.shrink(),
              _opened.contains(2) ? const CommunityScreen() : const SizedBox.shrink(),
              _opened.contains(3) ? const KnowledgeScreen() : const SizedBox.shrink(),
              _opened.contains(4) ? const ProfileScreen() : const SizedBox.shrink(),
            ],
          ),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, -4))],
            ),
            child: NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _go,
              destinations: [
                const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'الرئيسية'),
                NavigationDestination(
                  icon: const Icon(Icons.assignment_outlined),
                  selectedIcon: const Icon(Icons.assignment_rounded),
                  label: keeper ? 'الطلبات' : 'طلباتي',
                ),
                const NavigationDestination(icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum_rounded), label: 'المجتمع'),
                const NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book_rounded), label: 'المعرفة'),
                NavigationDestination(
                  icon: Badge(isLabelVisible: appState.unread > 0, label: Text('${appState.unread}'), child: const Icon(Icons.person_outline_rounded)),
                  selectedIcon: const Icon(Icons.person_rounded),
                  label: 'حسابي',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
