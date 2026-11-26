import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/l10n/app_localizations.dart';
import '../../auth/presentation/auth_providers.dart';

class UnavailableScreen extends ConsumerWidget {
  const UnavailableScreen({required this.feature, super.key});
  final String feature;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final title = switch (feature) {
      'meetings' => l10n.meetings,
      'attendance' => l10n.attend,
      'ranking' => l10n.ranking,
      _ => l10n.profile,
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.construction_outlined, size: 40, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(l10n.notAvailable, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(l10n.backendNotConfigured, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          if (feature == 'profile') ...[
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                try {
                  await ref.read(authRepositoryProvider).signOut();
                } on Exception {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.authGenericError)));
                  }
                }
              },
              child: Text(l10n.signOut),
            ),
          ],
        ]),
      )),
    );
  }
}
