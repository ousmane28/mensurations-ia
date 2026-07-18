import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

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
  /// Par defaut : localhost (simulateur iOS sur la meme machine).
  static const baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:5001',
  );

  /// Correspondance cle API -> libelle affiche.
  static const labels = {
    'epaules': 'Largeur epaules',
    'hanches': 'Tour de hanches',
    'fesses': 'Tour de fesses',
    'taille': 'Tour de taille',
    'ventre': 'Tour de ventre',
    'bras': 'Longueur de bras',
    'jambe': 'Longueur de jambe',
  };

  static Future<Map<String, dynamic>> registerUser({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    required String role,
  }) async {
    late http.Response response;
    try {
      response = await http
          .post(
            Uri.parse('$baseUrl/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'firstName': firstName,
              'lastName': lastName,
              'phone': phone,
              'password': password,
              'role': role,
            }),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException(
          'Serveur injoignable. Verifiez que le backend Marem est lance '
          '(python backend/api.py) et accessible sur $baseUrl.');
    }

    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode != 201) {
      throw ApiException(body['error'] ?? 'Erreur lors de l\'inscription.');
    }

    return body['user'] as Map<String, dynamic>;
  }

  /// Envoie les 2 photos + la taille au backend et retourne les
  /// mensurations calculees par le moteur reel (MediaPipe).
  /// Les photos sont transmises en bytes (compatible web, ou il
  /// n'existe pas de chemin de fichier disque exploitable).
  static Future<Map<String, double>> analyze({
    required Uint8List facePhotoBytes,
    required Uint8List profilePhotoBytes,
    required double heightCm,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/analyze'),
    )
      ..fields['taille_cm'] = heightCm.toString()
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

    final raw = body['mensurations'] as Map<String, dynamic>;
    return raw.map((key, value) =>
        MapEntry(labels[key] ?? key, (value as num).toDouble()));
  }
}
