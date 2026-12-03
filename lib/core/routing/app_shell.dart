import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:velix_core/velix_core.dart';

/// The customer app's three hubs (DESIGN.md: three destinations): Explore, Bookings, Account.
/// The shell owns the navigation bar; screens inside it never draw their own. Each tab keeps
/// its own stack and scroll position.
///
/// The phone's Back button: inside a tab it goes back a screen; on the Bookings or Account tab
/// it returns to Explore; on Explore it asks for a second press before closing the app.
class UserAppShell extends StatefulWidget {
  const UserAppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const destinations = [
    VelixDestination(label: 'Explore', icon: Icons.search_rounded, selectedIcon: Icons.search_rounded),
    VelixDestination(label: 'Bookings', icon: Icons.confirmation_number_outlined, selectedIcon: Icons.confirmation_number),
    VelixDestination(label: 'Account', icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded),
  ];

  static const exitWindow = Duration(seconds: 2);

  @override
  State<UserAppShell> createState() => _UserAppShellState();
}

class _UserAppShellState extends State<UserAppShell> {
  DateTime? _lastBack;

  void _onBack() {
    final shell = widget.shell;
    if (shell.currentIndex != 0) {
      shell.goBranch(0);
      return;
    }
    final now = DateTime.now();
    if (_lastBack != null && now.difference(_lastBack!) < UserAppShell.exitWindow) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Press back again to close Velix'), duration: UserAppShell.exitWindow));
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        body: shell,
        bottomNavigationBar: VelixNavBar(
          destinations: UserAppShell.destinations,
          selectedIndex: shell.currentIndex,
          // Tapping the current tab again goes back to its first screen.
          onSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        ),
      ),
    );
  }
}
