import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/ai_engine.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/measurement_viewmodel.dart';
import 'result_screen.dart';

/// Ecran "Analyse en cours" : envoie les photos au backend reel
/// (MediaPipe) et affiche les etapes de traitement pendant l'attente.
class AnalysisScreen extends StatefulWidget {
  final double heightCm;
  final Uint8List facePhotoBytes;
  final Uint8List profilePhotoBytes;

  const AnalysisScreen({
    super.key,
    required this.heightCm,
    required this.facePhotoBytes,
    required this.profilePhotoBytes,
  });

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen>
    with SingleTickerProviderStateMixin {
  int _stepIndex = 0;
  Timer? _stepTimer;
  String? _error;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    lowerBound: 0.85,
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _run(demoMode: false);
  }

  void _startStepAnimation() {
    _stepTimer?.cancel();
    _stepIndex = 0;
    _stepTimer = Timer.periodic(const Duration(milliseconds: 700), (t) {
      if (_stepIndex < AiEngine.analysisSteps.length - 1 && mounted) {
        setState(() => _stepIndex++);
      }
    });
  }

  Future<void> _run({required bool demoMode}) async {
    setState(() => _error = null);
    _startStepAnimation();

    final auth = context.read<AuthViewModel>();
    final vm = context.read<MeasurementViewModel>();
    try {
      final measurement = await vm.analyze(
        client: auth.currentUser!,
        heightCm: widget.heightCm,
        facePhotoBytes: widget.facePhotoBytes,
        profilePhotoBytes: widget.profilePhotoBytes,
        demoMode: demoMode,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) =>
              ResultScreen(measurement: measurement, isNew: true)));
    } catch (e) {
      _stepTimer?.cancel();
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Analyse impossible')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.error_outline, size: 64, color: scheme.error),
                const SizedBox(height: 24),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reessayer'),
                  onPressed: () => _run(demoMode: false),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => _run(demoMode: true),
                  child: const Text('Continuer en mode demonstration'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Retour'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final progress = (_stepIndex + 1) / AiEngine.analysisSteps.length;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: _pulse,
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.auto_awesome,
                      size: 64, color: scheme.primary),
                ),
              ),
              const SizedBox(height: 40),
              Text('Analyse en cours',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  AiEngine.analysisSteps[_stepIndex],
                  key: ValueKey(_stepIndex),
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 32),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: const Duration(milliseconds: 500),
                  builder: (_, value, child) =>
                      LinearProgressIndicator(value: value, minHeight: 8),
                ),
              ),
              const SizedBox(height: 12),
              Text('Notre IA analyse vos photos et votre morphologie',
                  style: TextStyle(
                      fontSize: 12, color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}
