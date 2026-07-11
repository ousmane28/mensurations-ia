import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../services/backend_service.dart';

/// ViewModel d'authentification et de gestion des utilisateurs.
/// Toutes les données vivent côté backend (PostgreSQL partagé) ; seule
/// la session (utilisateur connecté) est conservée localement pour
/// éviter de re-demander le mot de passe à chaque lancement.
class AuthViewModel extends ChangeNotifier {
  static const _kSession = 'session_user';

  AppUser? currentUser;

  /// Restaure la session au démarrage. Retourne l'utilisateur connecté ou null.
  Future<AppUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSession);
    if (raw != null) {
      currentUser = AppUser.fromJson(jsonDecode(raw));
    }
    return currentUser;
  }

  Future<void> _persistSession(AppUser? user) async {
    final prefs = await SharedPreferences.getInstance();
    if (user == null) {
      await prefs.remove(_kSession);
    } else {
      await prefs.setString(_kSession, jsonEncode(user.toJson()));
    }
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
    try {
      final user = await BackendService.register(
        firstName: firstName,
        lastName: lastName,
        phone: phone.trim(),
        password: password,
        role: role,
      );
      currentUser = user;
      await _persistSession(user);
      notifyListeners();
      return null;
    } on BackendException catch (e) {
      return e.message;
    }
  }

  /// Connexion par numéro de téléphone. Retourne un message d'erreur ou
  /// null si succès.
  Future<String?> login(String phone, String password) async {
    try {
      final user = await BackendService.login(phone.trim(), password);
      currentUser = user;
      await _persistSession(user);
      notifyListeners();
      return null;
    } on BackendException catch (e) {
      return e.message;
    }
  }

  Future<void> logout() async {
    currentUser = null;
    await _persistSession(null);
    notifyListeners();
  }

  // --- Recherche de tailleurs (envoi de mesures) ---
  Future<List<AppUser>> searchTailors(String query) =>
      BackendService.searchTailors(query);

  // --- Admin ---
  Future<List<AppUser>> loadAllUsers() => BackendService.listUsers();

  Future<void> deleteUser(String userId) => BackendService.deleteUser(userId);
}
