/// Etapes affichees pendant l'ecran d'analyse.
///
/// Le calcul reel des mensurations est fait par le backend (MediaPipe +
/// core/), voir ApiService. Cette classe ne fait qu'habiller le temps
/// d'attente avec des etapes textuelles.
class AiEngine {
  static const List<String> analysisSteps = [
    'Chargement des photos',
    'Detection de la silhouette',
    'Analyse des points morphologiques',
    'Calibration avec la taille',
    'Calcul des mensurations',
    'Finalisation des resultats',
  ];
}
