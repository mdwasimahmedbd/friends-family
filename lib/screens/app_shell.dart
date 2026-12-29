import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'chats_screen.dart';
import 'stories_screen.dart';
import 'calls_screen.dart';
import 'profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selected = 0;
  final screens = const [
    HomeScreen(), ChatsScreen(), StoriesScreen(), CallsScreen(), ProfileScreen()
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: selected, children: screens),
    bottomNavigationBar: NavigationBar(
      selectedIndex: selected,
      onDestinationSelected: (value) => setState(() => selected = value),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'Chats'),
        NavigationDestination(icon: Icon(Icons.circle_outlined), label: 'Stories'),
        NavigationDestination(icon: Icon(Icons.call_outlined), label: 'Calls'),
        NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
      ],
    ),
  );
}
