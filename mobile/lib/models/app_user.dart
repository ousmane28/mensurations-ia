/// Rôles possibles d'un utilisateur.
class UserRole {
  static const client = 'client';
  static const tailleur = 'tailleur';
  static const admin = 'admin';
}

/// Modèle utilisateur (client, tailleur ou admin).
/// Le téléphone est l'identifiant de connexion, obligatoire pour tous.
/// Le mot de passe n'est jamais stocké côté app : l'authentification
/// est déléguée au backend.
class AppUser {
  final String id;
  final String firstName;
  final String lastName;
  final String phone;
  final String role;

  const AppUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.role,
  });

  String get fullName => '$firstName $lastName';

  /// Un tailleur est verifie lorsqu'il a fourni son numero de telephone
  /// (obligatoire a l'inscription pour ce role).
  bool get isVerifiedTailor => role == UserRole.tailleur && phone.isNotEmpty;

  /// Session locale (persistance de l'utilisateur connecté uniquement).
  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'phone': phone,
        'role': role,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'],
        firstName: json['firstName'],
        lastName: json['lastName'],
        phone: json['phone'],
        role: json['role'],
      );

  /// Réponse de l'API backend (id numérique converti en String).
  factory AppUser.fromApiJson(Map<String, dynamic> json) => AppUser(
        id: json['id'].toString(),
        firstName: json['firstName'],
        lastName: json['lastName'],
        phone: json['phone'],
        role: json['role'],
      );
}
