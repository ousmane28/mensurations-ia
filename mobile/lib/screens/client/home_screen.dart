import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/measurement_viewmodel.dart';
import '../profile_screen.dart';
import 'result_screen.dart';
import 'upload_screen.dart';

/// Accueil client : nouvelle mesure + historique.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final vm = context.watch<MeasurementViewModel>();
    final user = auth.currentUser!;
    final history = vm.forClient(user.id);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Bonjour, ${user.firstName}'),
        actions: const [ProfileButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Carte CTA nouvelle mesure
          Card(
            color: scheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome, color: scheme.primary),
                      const SizedBox(width: 8),
                      Text('Mesure intelligente',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Prenez 2 photos (face + profil), entrez votre taille, '
                    'et notre IA calcule vos mensurations en quelques secondes.',
                    style: TextStyle(color: scheme.onPrimaryContainer),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Nouvelle mesure'),
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const UploadScreen())),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Mes mesures',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (history.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(Icons.straighten,
                      size: 56, color: scheme.outlineVariant),
                  const SizedBox(height: 12),
                  Text('Aucune mesure pour le moment',
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                ],
              ),
            )
          else
            ...history.map((m) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(Icons.straighten, color: scheme.primary),
                    ),
                    title: Text(
                        'Mesure du ${m.createdAt.day}/${m.createdAt.month}/${m.createdAt.year}'),
                    subtitle: Text(
                        'Taille ${m.heightCm.toStringAsFixed(0)} cm · ${m.values.length} mesures'
                        '${m.sharedWith.isNotEmpty ? ' · envoyée à ${m.sharedWith.length} tailleur(s)' : ''}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ResultScreen(measurement: m))),
                  ),
                )),
        ],
      ),
    );
  }
}
