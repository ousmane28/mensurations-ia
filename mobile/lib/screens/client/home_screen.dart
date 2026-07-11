import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/measurement.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/measurement_viewmodel.dart';
import '../profile_screen.dart';
import 'result_screen.dart';
import 'upload_screen.dart';

/// Accueil client : nouvelle mesure + historique.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Measurement>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    final auth = context.read<AuthViewModel>();
    final vm = context.read<MeasurementViewModel>();
    _historyFuture = vm.forClient(auth.currentUser!.id);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final user = auth.currentUser!;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Bonjour, ${user.firstName}'),
        actions: const [ProfileButton()],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(_loadHistory);
          await _historyFuture;
        },
        child: ListView(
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
                      onPressed: () async {
                        await Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => const UploadScreen()));
                        setState(_loadHistory);
                      },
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
            FutureBuilder<List<Measurement>>(
              future: _historyFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text('${snapshot.error}',
                          style: TextStyle(color: scheme.error)),
                    ),
                  );
                }
                final history = snapshot.data ?? [];
                if (history.isEmpty) {
                  return Padding(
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
                  );
                }
                return Column(
                  children: history
                      .map((m) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: scheme.primaryContainer,
                                child: Icon(Icons.straighten,
                                    color: scheme.primary),
                              ),
                              title: Text(
                                  'Mesure du ${m.createdAt.day}/${m.createdAt.month}/${m.createdAt.year}'),
                              subtitle: Text(
                                  'Taille ${m.heightCm.toStringAsFixed(0)} cm · ${m.values.length} mesures'
                                  '${m.sharedWith.isNotEmpty ? ' · envoyée à ${m.sharedWith.length} tailleur(s)' : ''}'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () async {
                                await Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            ResultScreen(measurement: m)));
                                setState(_loadHistory);
                              },
                            ),
                          ))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
