import 'package:flutter/material.dart';

import '../../../app/l10n/app_localizations.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appName)),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 32), children: [
          Text(l10n.homeGreeting, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(l10n.homeIntro, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 24),
          _InfoCard(icon: Icons.shield_outlined, title: l10n.accountStatus, subtitle: l10n.setupRequired),
          const SizedBox(height: 24),
          Text(l10n.nextMeeting, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          _InfoCard(icon: Icons.event_available_outlined, title: l10n.meetingDataUnavailable, subtitle: l10n.meetingBackendHint),
          const SizedBox(height: 24),
          Text(l10n.quickActions, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          _InfoCard(icon: Icons.qr_code_scanner, title: l10n.attendance, subtitle: l10n.notAvailable),
        ]),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
          title: Text(title),
          subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(subtitle)),
        ),
      );
}
