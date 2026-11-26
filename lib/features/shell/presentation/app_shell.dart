import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/l10n/app_localizations.dart';
import '../../home/presentation/home_screen.dart';
import '../../unavailable/presentation/unavailable_screen.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});
  final StatefulNavigationShell navigationShell;

  static Widget destination({required String path}) => switch (path) {
        'home' => const HomeScreen(),
        'meetings' => const UnavailableScreen(feature: 'meetings'),
        'attend' => const UnavailableScreen(feature: 'attendance'),
        'ranking' => const UnavailableScreen(feature: 'ranking'),
        _ => const UnavailableScreen(feature: 'profile'),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = [l10n.home, l10n.meetings, l10n.attend, l10n.ranking, l10n.profile];
    const icons = [Icons.home_outlined, Icons.event_outlined, Icons.qr_code_scanner, Icons.leaderboard_outlined, Icons.person_outline];
    const selectedIcons = [Icons.home, Icons.event, Icons.qr_code_scanner, Icons.leaderboard, Icons.person];
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
        destinations: [for (var index = 0; index < labels.length; index++) NavigationDestination(icon: Icon(icons[index]), selectedIcon: Icon(selectedIcons[index], color: Theme.of(context).colorScheme.primary), label: labels[index])],
      ),
    );
  }
}
