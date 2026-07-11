import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/app_user.dart';
import '../models/measurement.dart';

/// Erreur metier renvoyee par l'API (message affichable a l'utilisateur).
class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

/// Client HTTP vers l'API Marem (backend/api.py : MediaPipe + core/).
class ApiService {
  /// URL du backend. Modifiable au lancement :
  ///   flutter run --dart-define=API_URL=http://192.168.1.10:5001
  /// Par defaut : localhost (l'API tourne sur la meme machine que l'app).
  static const baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:5001',
  );

  /// Envoie les 2 photos + la taille au backend, qui calcule et
  /// persiste la mesure pour ce client (moteur reel, MediaPipe).
  /// Les photos sont transmises en bytes (compatible web, ou il
  /// n'existe pas de chemin de fichier disque exploitable).
  static Future<Measurement> analyze({
    required Uint8List facePhotoBytes,
    required Uint8List profilePhotoBytes,
    required double heightCm,
    required AppUser client,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/analyze'),
    )
      ..fields['taille_cm'] = heightCm.toString()
      ..fields['client_id'] = client.id
      ..files.add(http.MultipartFile.fromBytes('photo_face', facePhotoBytes,
          filename: 'face.jpg'))
      ..files.add(http.MultipartFile.fromBytes(
          'photo_profil', profilePhotoBytes,
          filename: 'profil.jpg'));

    late http.Response response;
    try {
      final streamed =
          await request.send().timeout(const Duration(seconds: 45));
      response = await http.Response.fromStream(streamed);
    } catch (_) {
      throw ApiException(
          'Serveur injoignable. Verifiez que le backend Marem est lance '
          '(python backend/api.py) et accessible sur $baseUrl.');
    }

    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode != 200) {
      throw ApiException(body['error'] ?? 'Erreur lors de l\'analyse.');
    }

    return Measurement.fromApiJson(body['measurement'], client: client);
  }
}
