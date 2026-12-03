import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

/// The customer app's three hubs (DESIGN.md: three destinations): Explore, Bookings, Account.
/// The shell owns the navigation bar; screens inside it never draw their own. Each tab keeps
/// its own stack and scroll position.
class UserAppShell extends StatelessWidget {
  const UserAppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const destinations = [
    VelixDestination(label: 'Explore', icon: Icons.search_rounded, selectedIcon: Icons.search_rounded),
    VelixDestination(
        label: 'Bookings', icon: Icons.confirmation_number_outlined, selectedIcon: Icons.confirmation_number),
    VelixDestination(label: 'Account', icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: VelixNavBar(
        destinations: destinations,
        selectedIndex: shell.currentIndex,
        // Tapping the current tab again goes back to its first screen.
        onSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}
