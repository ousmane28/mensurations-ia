import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../models/measurement.dart';

/// Base de données locale (simulation d'un backend Firebase).
/// Persiste utilisateurs et mesures en JSON via SharedPreferences.
class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  static const _kUsers = 'users';
  static const _kMeasurements = 'measurements';
  static const _kSession = 'session_user_id';

  late SharedPreferences _prefs;

  List<AppUser> users = [];
  List<Measurement> measurements = [];

  /// Charge les données et crée le compte admin par défaut.
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();

    users = (jsonDecode(_prefs.getString(_kUsers) ?? '[]') as List)
        .map((e) => AppUser.fromJson(e))
        .toList();
    measurements =
        (jsonDecode(_prefs.getString(_kMeasurements) ?? '[]') as List)
            .map((e) => Measurement.fromJson(e))
            .toList();

    // Compte admin par défaut (soutenance) : téléphone 770000000 / admin123
    if (!users.any((u) => u.role == UserRole.admin)) {
      users.add(const AppUser(
        id: 'admin',
        firstName: 'Super',
        lastName: 'Admin',
        phone: '770000000',
        password: 'admin123',
        role: UserRole.admin,
      ));
      await saveUsers();
    }
  }

  Future<void> saveUsers() async =>
      _prefs.setString(_kUsers, jsonEncode(users.map((u) => u.toJson()).toList()));

  Future<void> saveMeasurements() async => _prefs.setString(
      _kMeasurements, jsonEncode(measurements.map((m) => m.toJson()).toList()));

  // --- Session (utilisateur connecté) ---
  String? get sessionUserId => _prefs.getString(_kSession);

  Future<void> setSession(String? userId) async => userId == null
      ? _prefs.remove(_kSession)
      : _prefs.setString(_kSession, userId);
}
