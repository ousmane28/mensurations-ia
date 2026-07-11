import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_user.dart';
import '../models/measurement.dart';
import 'api_service.dart';

/// Erreur metier renvoyee par l'API (message affichable a l'utilisateur).
class BackendException implements Exception {
  final String message;
  BackendException(this.message);

  @override
  String toString() => message;
}

/// Client HTTP vers l'API Marem : authentification, utilisateurs,
/// mesures et partage tailleur. Reutilise l'URL de base d'ApiService.
class BackendService {
  static final Uri _base = Uri.parse(ApiService.baseUrl);

  static Uri _uri(String path, [Map<String, String>? query]) =>
      _base.replace(path: '${_base.path}$path', queryParameters: query);

  static const _jsonHeaders = {'Content-Type': 'application/json'};

  static Future<Map<String, dynamic>> _postJson(
      String path, Map<String, dynamic> body) async {
    http.Response response;
    try {
      response = await http
          .post(_uri(path), headers: _jsonHeaders, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw BackendException('Serveur injoignable. Vérifiez votre connexion.');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 400) {
      throw BackendException(decoded['error'] ?? 'Erreur inconnue.');
    }
    return decoded;
  }

  static Future<Map<String, dynamic>> _getJson(String path,
      [Map<String, String>? query]) async {
    http.Response response;
    try {
      response =
          await http.get(_uri(path, query)).timeout(const Duration(seconds: 15));
    } catch (_) {
      throw BackendException('Serveur injoignable. Vérifiez votre connexion.');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 400) {
      throw BackendException(decoded['error'] ?? 'Erreur inconnue.');
    }
    return decoded;
  }

  static Future<void> _delete(String path) async {
    http.Response response;
    try {
      response = await http.delete(_uri(path)).timeout(const Duration(seconds: 15));
    } catch (_) {
      throw BackendException('Serveur injoignable. Vérifiez votre connexion.');
    }
    if (response.statusCode >= 400) {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      throw BackendException(decoded['error'] ?? 'Erreur inconnue.');
    }
  }

  // --- Authentification ---

  static Future<AppUser> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    required String role,
  }) async {
    final data = await _postJson('/auth/register', {
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'password': password,
      'role': role,
    });
    return AppUser.fromApiJson(data['user']);
  }

  static Future<AppUser> login(String phone, String password) async {
    final data = await _postJson(
        '/auth/login', {'phone': phone, 'password': password});
    return AppUser.fromApiJson(data['user']);
  }

  // --- Tailleurs ---

  static Future<List<AppUser>> searchTailors(String query) async {
    if (query.trim().isEmpty) return [];
    final data = await _getJson('/tailors/search', {'q': query.trim()});
    return (data['tailors'] as List)
        .map((t) => AppUser.fromApiJson(t))
        .toList();
  }

  // --- Mesures ---

  static Future<List<Measurement>> measurementsForClient(String clientId) async {
    final data = await _getJson('/measurements/client/$clientId');
    return (data['measurements'] as List)
        .map((m) => Measurement.fromApiJson(m))
        .toList();
  }

  static Future<List<Measurement>> measurementsForTailor(String tailorId) async {
    final data = await _getJson('/measurements/tailor/$tailorId');
    return (data['measurements'] as List)
        .map((m) => Measurement.fromApiJson(m))
        .toList();
  }

  static Future<void> shareMeasurement(
      String measurementId, String tailorId) async {
    await _postJson(
        '/measurements/$measurementId/share', {'tailorId': int.parse(tailorId)});
  }

  // --- Admin ---

  static Future<List<AppUser>> listUsers() async {
    final data = await _getJson('/admin/users');
    return (data['users'] as List).map((u) => AppUser.fromApiJson(u)).toList();
  }

  static Future<void> deleteUser(String userId) async {
    await _delete('/admin/users/$userId');
  }
}
