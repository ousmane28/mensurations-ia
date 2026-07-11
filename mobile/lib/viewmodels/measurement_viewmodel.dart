import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/measurement.dart';
import '../services/ai_engine.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

/// ViewModel des mensurations (analyse, historique, partage tailleur).
class MeasurementViewModel extends ChangeNotifier {
  final LocalDb _db = LocalDb.instance;

  /// Mesures d'un client (plus recent en premier).
  List<Measurement> forClient(String clientId) =>
      _db.measurements.where((m) => m.clientId == clientId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Mesures recues par un tailleur.
  List<Measurement> forTailor(String tailorId) =>
      _db.measurements.where((m) => m.sharedWith.contains(tailorId)).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Lance l'analyse reelle via le backend (MediaPipe + core/) et
  /// enregistre le resultat. [demoMode] utilise le moteur local
  /// (uniquement sur choix explicite de l'utilisateur si le serveur
  /// est indisponible).
  Future<Measurement> analyze({
    required AppUser client,
    required double heightCm,
    required String facePhotoPath,
    required String profilePhotoPath,
    bool demoMode = false,
  }) async {
    // Duree minimale pour laisser l'ecran d'analyse derouler ses etapes.
    final minimumDisplay = Future.delayed(const Duration(milliseconds: 4200));

    final Map<String, double> values;
    if (demoMode) {
      values = AiEngine.generateDemo(heightCm);
    } else {
      values = await ApiService.analyze(
        facePhotoPath: facePhotoPath,
        profilePhotoPath: profilePhotoPath,
        heightCm: heightCm,
        clientName: client.fullName,
      );
    }
    await minimumDisplay;

    final measurement = Measurement(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      clientId: client.id,
      clientName: client.fullName,
      clientPhone: client.phone,
      heightCm: heightCm,
      values: values,
      createdAt: DateTime.now(),
      facePhotoPath: facePhotoPath,
      profilePhotoPath: profilePhotoPath,
    );
    _db.measurements.add(measurement);
    await _db.saveMeasurements();
    notifyListeners();
    return measurement;
  }

  /// Envoie une mesure a un tailleur.
  Future<void> sendToTailor(Measurement m, String tailorId) async {
    if (!m.sharedWith.contains(tailorId)) {
      m.sharedWith.add(tailorId);
      await _db.saveMeasurements();
      notifyListeners();
    }
  }
}
