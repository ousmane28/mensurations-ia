import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/app_user.dart';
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

  Future<void> _sendToTailor(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _TailorSearchSheet(measurement: measurement),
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

/// Feuille de recherche de tailleur avec suggestions en temps réel
/// (debounce) au fur et à mesure de la saisie du numéro ou du nom.
class _TailorSearchSheet extends StatefulWidget {
  final Measurement measurement;

  const _TailorSearchSheet({required this.measurement});

  @override
  State<_TailorSearchSheet> createState() => _TailorSearchSheetState();
}

class _TailorSearchSheetState extends State<_TailorSearchSheet> {
  final _queryCtrl = TextEditingController();
  Timer? _debounce;
  List<AppUser> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _queryCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() => _loading = true);
    // Attend une courte pause dans la saisie avant d'interroger le
    // serveur, pour ne pas lancer une requête a chaque caractere tape.
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      final auth = context.read<AuthViewModel>();
      try {
        final results = await auth.searchTailors(query);
        if (!mounted) return;
        setState(() {
          _results = results;
          _loading = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    });
  }

  Future<void> _send(AppUser tailor) async {
    final vm = context.read<MeasurementViewModel>();
    try {
      await vm.sendToTailor(widget.measurement, tailor.id);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Mesures envoyées à ${tailor.fullName}'),
        backgroundColor: Colors.green,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Envoyer à un tailleur',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(
            controller: _queryCtrl,
            autofocus: true,
            // Chiffres, espaces et lettres : la recherche accepte un nom
            // ou un numero, mais on borne la longueur pour eviter une
            // saisie incontrolee (un numero fait au plus 9 chiffres).
            inputFormatters: [LengthLimitingTextInputFormatter(40)],
            decoration: InputDecoration(
              hintText: 'Rechercher par nom ou numéro…',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : null,
            ),
            onChanged: _onQueryChanged,
          ),
          const SizedBox(height: 12),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                  child: Text(_error!, style: TextStyle(color: scheme.error))),
            )
          else if (_queryCtrl.text.trim().isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text('Tapez un nom ou un numéro pour rechercher',
                    style: TextStyle(color: scheme.onSurfaceVariant)),
              ),
            )
          else if (!_loading && _results.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('Aucun tailleur trouvé')),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _results.length,
                itemBuilder: (_, i) {
                  final tailor = _results[i];
                  final alreadySent =
                      widget.measurement.sharedWith.contains(tailor.id);
                  return ListTile(
                    leading:
                        const CircleAvatar(child: Icon(Icons.content_cut)),
                    title: Row(
                      children: [
                        Flexible(child: Text(tailor.fullName)),
                        if (tailor.isVerifiedTailor) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.verified,
                              size: 16, color: scheme.primary),
                        ],
                      ],
                    ),
                    subtitle: Text(tailor.phone),
                    trailing: alreadySent
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : const Icon(Icons.send_outlined),
                    onTap: alreadySent ? null : () => _send(tailor),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
