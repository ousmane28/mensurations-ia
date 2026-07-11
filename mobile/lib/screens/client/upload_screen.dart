import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'analysis_screen.dart';

/// Écran d'upload : 2 photos (face + profil) + taille en cm.
class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _picker = ImagePicker();
  final _heightCtrl = TextEditingController();
  Uint8List? _facePhotoBytes;
  Uint8List? _profilePhotoBytes;

  bool get _isComplete =>
      _facePhotoBytes != null &&
      _profilePhotoBytes != null &&
      (double.tryParse(_heightCtrl.text.replaceAll(',', '.')) ?? 0) >= 100 &&
      (double.tryParse(_heightCtrl.text.replaceAll(',', '.')) ?? 0) <= 230;

  /// Ouvre un choix caméra / galerie puis sélectionne la photo.
  /// Les bytes sont lus immédiatement (compatible web, où il n'existe
  /// pas de chemin de fichier disque exploitable).
  Future<void> _pick(bool isFace) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    final photo = await _picker.pickImage(source: source, imageQuality: 80);
    if (photo == null) return;
    final bytes = await photo.readAsBytes();
    if (!mounted) return;
    setState(
        () => isFace ? _facePhotoBytes = bytes : _profilePhotoBytes = bytes);
  }

  void _startAnalysis() {
    final height = double.parse(_heightCtrl.text.replaceAll(',', '.'));
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => AnalysisScreen(
        heightCm: height,
        facePhotoBytes: _facePhotoBytes!,
        profilePhotoBytes: _profilePhotoBytes!,
      ),
    ));
  }

  Widget _photoSlot({
    required String label,
    required IconData icon,
    required Uint8List? photo,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: photo != null ? scheme.primary : scheme.outlineVariant,
              width: photo != null ? 2 : 1.4,
            ),
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
          ),
          clipBehavior: Clip.antiAlias,
          child: photo != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(photo, fit: BoxFit.cover),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: scheme.primary,
                        child: const Icon(Icons.check,
                            size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 42, color: scheme.primary),
                    const SizedBox(height: 12),
                    Text(label,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('Appuyer pour ajouter',
                        style: TextStyle(
                            fontSize: 12, color: scheme.onSurfaceVariant)),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle mesure')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('1. Ajoutez vos photos',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
                'Tenez-vous droit, bras légèrement écartés, sur fond uni.',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _photoSlot(
                    label: 'Photo de face',
                    icon: Icons.accessibility_new,
                    photo: _facePhotoBytes,
                    onTap: () => _pick(true),
                  ),
                  const SizedBox(width: 12),
                  _photoSlot(
                    label: 'Photo de profil',
                    icon: Icons.directions_walk,
                    photo: _profilePhotoBytes,
                    onTap: () => _pick(false),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text('2. Entrez votre taille',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: _heightCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Taille (cm)',
                  hintText: 'Ex : 175',
                  prefixIcon: Icon(Icons.height),
                  suffixText: 'cm',
                ),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Analyser mes mensurations'),
                onPressed: _isComplete ? _startAnalysis : null,
              ),
              if (!_isComplete) ...[
                const SizedBox(height: 12),
                Text(
                  'Ajoutez les 2 photos et une taille valide (100–230 cm).',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
