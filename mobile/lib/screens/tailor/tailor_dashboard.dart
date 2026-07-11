import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/measurement.dart';
import '../../services/pdf_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/measurement_viewmodel.dart';
import '../profile_screen.dart';

/// Dashboard tailleur : mesures reçues des clients.
class TailorDashboard extends StatefulWidget {
  const TailorDashboard({super.key});

  @override
  State<TailorDashboard> createState() => _TailorDashboardState();
}

class _TailorDashboardState extends State<TailorDashboard> {
  late Future<List<Measurement>> _receivedFuture;

  @override
  void initState() {
    super.initState();
    _loadReceived();
  }

  void _loadReceived() {
    final auth = context.read<AuthViewModel>();
    final vm = context.read<MeasurementViewModel>();
    _receivedFuture = vm.forTailor(auth.currentUser!.id);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final user = auth.currentUser!;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Atelier de ${user.firstName}'),
        actions: const [ProfileButton()],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(_loadReceived);
          await _receivedFuture;
        },
        child: FutureBuilder<List<Measurement>>(
          future: _receivedFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(40),
                    child: Center(
                        child: Text('${snapshot.error}',
                            style: TextStyle(color: scheme.error))),
                  ),
                ],
              );
            }
            final received = snapshot.data ?? [];
            if (received.isEmpty) {
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 80),
                    child: Column(
                      children: [
                        Icon(Icons.inbox_outlined,
                            size: 72, color: scheme.outlineVariant),
                        const SizedBox(height: 16),
                        const Text('Aucune mesure reçue',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            'Les mesures que vos clients vous envoient apparaîtront ici.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: received.length,
              itemBuilder: (_, i) {
                final m = received[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      child: Text(m.clientName.isNotEmpty
                          ? m.clientName[0].toUpperCase()
                          : '?'),
                    ),
                    title: Text(m.clientName,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                        '${m.clientPhone} · reçu le ${m.createdAt.day}/${m.createdAt.month}/${m.createdAt.year}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showDetail(context, m),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  /// Détail des mesures d'un client + export PDF.
  void _showDetail(BuildContext context, Measurement m) {
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.clientName,
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold)),
              Text(
                  'Taille ${m.heightCm.toStringAsFixed(0)} cm · ${m.clientPhone}',
                  style: TextStyle(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: m.values.entries
                      .map((e) => ListTile(
                            dense: true,
                            title: Text(e.key),
                            trailing: Text(
                              '${e.value.toStringAsFixed(1)} cm',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: scheme.primary),
                            ),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Télécharger en PDF'),
                onPressed: () => PdfService.sharePdf(m),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
