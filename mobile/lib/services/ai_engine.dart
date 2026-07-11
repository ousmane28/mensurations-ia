import 'dart:math';

/// Etapes affichees pendant l'analyse et mode demonstration hors ligne.
///
/// L'analyse reelle est faite par le backend (MediaPipe + core/), voir
/// ApiService. Ce moteur local sert uniquement de mode demonstration
/// explicite quand le serveur n'est pas disponible.
class AiEngine {
  static final _random = Random();

  /// Ratios anthropometriques moyens (memes mesures que le moteur reel).
  static const Map<String, double> _ratios = {
    'Largeur epaules': 0.25,
    'Tour de hanches': 0.31,
    'Tour de fesses': 0.33,
    'Tour de taille': 0.23,
    'Tour de ventre': 0.24,
    'Longueur de bras': 0.44,
    'Longueur de jambe': 0.48,
  };

  /// Etapes affichees pendant l'analyse.
  static const List<String> analysisSteps = [
    'Chargement des photos',
    'Detection de la silhouette',
    'Analyse des points morphologiques',
    'Calibration avec la taille',
    'Calcul des mensurations',
    'Finalisation des resultats',
  ];

  /// Mode demonstration : taille x ratio x variation aleatoire (3 %).
  static Map<String, double> generateDemo(double heightCm) {
    return _ratios.map((label, ratio) {
      final variation = 0.97 + _random.nextDouble() * 0.06;
      final value = heightCm * ratio * variation;
      return MapEntry(label, double.parse(value.toStringAsFixed(1)));
    });
  }
}
