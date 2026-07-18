import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

/// ViewModel d'authentification et de gestion des utilisateurs.
/// Stockage local par appareil (SharedPreferences).
class AuthViewModel extends ChangeNotifier {
  final LocalDb _db = LocalDb.instance;

  AppUser? currentUser;

  /// Restaure la session au démarrage. Retourne l'utilisateur connecté ou null.
  Future<AppUser?> restoreSession() async {
    await _db.init();
    final id = _db.sessionUserId;
    if (id != null) {
      currentUser = _db.users.where((u) => u.id == id).firstOrNull;
    }
    return currentUser;
  }

  /// Inscription. Le téléphone est l'identifiant de connexion et est
  /// obligatoire pour tous les rôles. Retourne un message d'erreur ou
  /// null si succès.
  Future<String?> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    required String role,
  }) async {
    final phoneNumber = phone.trim();
    if (_db.users.any((u) => u.phone == phoneNumber)) {
      return 'Ce numéro de téléphone est déjà utilisé.';
    }

    late AppUser user;
    try {
      final remoteUser = await ApiService.registerUser(
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        phone: phoneNumber,
        password: password,
        role: role,
      );
      user = AppUser.fromJson({...remoteUser, 'password': password});
    } on ApiException catch (error) {
      return error.message;
    }

    _db.users.add(user);
    await _db.saveUsers();
    currentUser = user;
    await _db.setSession(user.id);
    notifyListeners();
    return null;
  }

  /// Connexion par numéro de téléphone. Retourne un message d'erreur ou
  /// null si succès.
  Future<String?> login(String phone, String password) async {
    final user = _db.users
        .where((u) => u.phone == phone.trim() && u.password == password)
        .firstOrNull;
    if (user == null) return 'Téléphone ou mot de passe incorrect.';
    currentUser = user;
    await _db.setSession(user.id);
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    currentUser = null;
    await _db.setSession(null);
    notifyListeners();
  }

  // --- Recherche de tailleurs (envoi de mesures), suggestions en temps
  // réel au fur et à mesure de la saisie (nom ou téléphone).
  Future<List<AppUser>> searchTailors(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    return _db.users
        .where((u) =>
            u.role == UserRole.tailleur &&
            (u.fullName.toLowerCase().contains(q) || u.phone.contains(q)))
        .toList();
  }

  // --- Admin ---
  Future<List<AppUser>> loadAllUsers() async =>
      _db.users.where((u) => u.role != UserRole.admin).toList();

  Future<void> deleteUser(String userId) async {
    _db.users.removeWhere((u) => u.id == userId);
    _db.measurements.removeWhere((m) => m.clientId == userId);
    await _db.saveUsers();
    await _db.saveMeasurements();
    notifyListeners();
  }
}
