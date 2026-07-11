import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/measurement.dart';
import '../services/ai_engine.dart';
import '../services/api_service.dart';
import '../services/backend_service.dart';

/// ViewModel des mensurations (analyse, historique, partage tailleur).
/// Les mesures vivent côté backend (PostgreSQL local) : un client et un
/// tailleur sur deux appareils différents mais sur le même réseau se
/// retrouvent réellement.
class MeasurementViewModel extends ChangeNotifier {
  /// Mesures d'un client (plus recent en premier, deja trie par l'API).
  Future<List<Measurement>> forClient(String clientId) =>
      BackendService.measurementsForClient(clientId);

  /// Mesures recues par un tailleur (deja triees par l'API).
  Future<List<Measurement>> forTailor(String tailorId) =>
      BackendService.measurementsForTailor(tailorId);

  /// Lance l'analyse reelle via le backend (MediaPipe + core/), qui
  /// persiste directement la mesure. [demoMode] utilise le moteur local
  /// (uniquement sur choix explicite de l'utilisateur si le serveur
  /// est indisponible) — non persiste dans ce cas.
  Future<Measurement> analyze({
    required AppUser client,
    required double heightCm,
    required Uint8List facePhotoBytes,
    required Uint8List profilePhotoBytes,
    bool demoMode = false,
  }) async {
    // Duree minimale pour laisser l'ecran d'analyse derouler ses etapes.
    final minimumDisplay = Future.delayed(const Duration(milliseconds: 4200));

    final Measurement measurement;
    if (demoMode) {
      measurement = Measurement(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        clientId: client.id,
        clientName: client.fullName,
        clientPhone: client.phone,
        heightCm: heightCm,
        values: AiEngine.generateDemo(heightCm),
        createdAt: DateTime.now(),
      );
    } else {
      measurement = await ApiService.analyze(
        facePhotoBytes: facePhotoBytes,
        profilePhotoBytes: profilePhotoBytes,
        heightCm: heightCm,
        client: client,
      );
    }
    await minimumDisplay;
    notifyListeners();
    return measurement;
  }

  /// Envoie une mesure a un tailleur.
  Future<void> sendToTailor(Measurement m, String tailorId) async {
    await BackendService.shareMeasurement(m.id, tailorId);
    notifyListeners();
  }
}
