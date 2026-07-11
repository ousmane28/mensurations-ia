/// Rôles possibles d'un utilisateur.
class UserRole {
  static const client = 'client';
  static const tailleur = 'tailleur';
  static const admin = 'admin';
}

/// Modèle utilisateur (client, tailleur ou admin).
/// Le téléphone est l'identifiant de connexion, obligatoire pour tous.
class AppUser {
  final String id;
  final String firstName;
  final String lastName;
  final String phone;
  final String password; // MVP : stocké en clair localement (simulation)
  final String role;

  const AppUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.password,
    required this.role,
  });

  String get fullName => '$firstName $lastName';

  /// Un tailleur est verifie lorsqu'il a fourni son numero de telephone
  /// (obligatoire a l'inscription pour ce role).
  bool get isVerifiedTailor => role == UserRole.tailleur && phone.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'phone': phone,
        'password': password,
        'role': role,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'],
        firstName: json['firstName'],
        lastName: json['lastName'],
        phone: json['phone'],
        password: json['password'],
        role: json['role'],
      );
}
