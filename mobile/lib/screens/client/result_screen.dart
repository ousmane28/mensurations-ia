import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/measurement.dart';
import '../../services/pdf_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/measurement_viewmodel.dart';

/// Icônes associées à chaque mesure (celles du moteur réel, core/).
const _measureIcons = {
  'Largeur epaules': Icons.open_in_full,
  'Tour de hanches': Icons.airline_seat_recline_normal_outlined,
  'Tour de fesses': Icons.chair_outlined,
  'Tour de taille': Icons.circle_outlined,
  'Tour de ventre': Icons.donut_large_outlined,
  'Longueur de bras': Icons.pan_tool_alt_outlined,
  'Longueur de jambe': Icons.directions_walk,
};

/// Écran de résultats : mesures + actions (copier, PDF, partager, tailleur).
class ResultScreen extends StatelessWidget {
  final Measurement measurement;
  final bool isNew;

  const ResultScreen(
      {super.key, required this.measurement, this.isNew = false});

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: measurement.toShareText()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Mesures copiées dans le presse-papiers')),
    );
  }

  Future<void> _shareText() async {
    await SharePlus.instance
        .share(ShareParams(text: measurement.toShareText()));
  }

  /// Dialogue de recherche d'un tailleur (par nom ou téléphone).
  Future<void> _sendToTailor(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final vm = context.read<MeasurementViewModel>();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final results = auth.searchTailors(query);
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Envoyer à un tailleur',
                      style: Theme.of(ctx)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Rechercher par nom ou téléphone…',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setSheetState(() => query = v),
                  ),
                  const SizedBox(height: 12),
                  if (results.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('Aucun tailleur trouvé')),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: results.length,
                        itemBuilder: (_, i) {
                          final tailor = results[i];
                          final alreadySent =
                              measurement.sharedWith.contains(tailor.id);
                          return ListTile(
                            leading: const CircleAvatar(
                                child: Icon(Icons.content_cut)),
                            title: Row(
                              children: [
                                Flexible(child: Text(tailor.fullName)),
                                if (tailor.isVerifiedTailor) ...[
                                  const SizedBox(width: 4),
                                  Icon(Icons.verified,
                                      size: 16,
                                      color:
                                          Theme.of(ctx).colorScheme.primary),
                                ],
                              ],
                            ),
                            subtitle: Text(tailor.phone),
                            trailing: alreadySent
                                ? const Icon(Icons.check_circle,
                                    color: Colors.green)
                                : const Icon(Icons.send_outlined),
                            onTap: alreadySent
                                ? null
                                : () async {
                                    await vm.sendToTailor(
                                        measurement, tailor.id);
                                    if (ctx.mounted) {
                                      Navigator.pop(ctx);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(
                                        content: Text(
                                            'Mesures envoyées à ${tailor.fullName}'),
                                        backgroundColor: Colors.green,
                                      ));
                                    }
                                  },
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vos mensurations'),
        automaticallyImplyLeading: !isNew,
        actions: [
          if (isNew)
            TextButton(
              onPressed: () =>
                  Navigator.of(context).popUntil((r) => r.isFirst),
              child: const Text('Terminer'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Bandeau succès
          Card(
            color: scheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: scheme.primary, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Analyse terminée',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                          'Taille ${measurement.heightCm.toStringAsFixed(0)} cm · '
                          '${measurement.createdAt.day}/${measurement.createdAt.month}/${measurement.createdAt.year}',
                          style: TextStyle(
                              fontSize: 13, color: scheme.onPrimaryContainer),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Grille des mesures
          ...measurement.values.entries.map((e) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: scheme.secondaryContainer,
                    child: Icon(_measureIcons[e.key] ?? Icons.straighten,
                        color: scheme.primary, size: 20),
                  ),
                  title: Text(e.key),
                  trailing: Text(
                    '${e.value.toStringAsFixed(1)} cm',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: scheme.primary),
                  ),
                ),
              )),
          const SizedBox(height: 16),

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copier'),
                  onPressed: () => _copy(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.picture_as_pdf, size: 18),
                  label: const Text('PDF'),
                  onPressed: () => PdfService.sharePdf(measurement),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.share, size: 18),
                  label: const Text('Partager'),
                  onPressed: _shareText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: const Icon(Icons.content_cut),
            label: const Text('Envoyer à un tailleur'),
            onPressed: () => _sendToTailor(context),
          ),
        ],
      ),
    );
  }
}
