import 'app_user.dart';

/// Résultat d'une analyse de mensurations.
class Measurement {
  final String id;
  final String clientId;
  final String clientName;
  final String clientPhone;
  final double heightCm;

  /// label -> valeur en cm (ex: 'Tour de poitrine' -> 92.4)
  final Map<String, double> values;
  final DateTime createdAt;

  /// Ids des tailleurs à qui la mesure a été envoyée.
  final List<String> sharedWith;

  Measurement({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.clientPhone,
    required this.heightCm,
    required this.values,
    required this.createdAt,
    List<String>? sharedWith,
  }) : sharedWith = sharedWith ?? [];

  /// Représentation texte (copie / partage).
  String toShareText() {
    final buffer = StringBuffer()
      ..writeln('Mensurations de $clientName')
      ..writeln('Taille : ${heightCm.toStringAsFixed(0)} cm')
      ..writeln('Date : ${createdAt.day}/${createdAt.month}/${createdAt.year}')
      ..writeln('');
    values.forEach((label, value) {
      buffer.writeln('$label : ${value.toStringAsFixed(1)} cm');
    });
    buffer.writeln('');
    buffer.writeln('Genere par Marem');
    return buffer.toString();
  }

  /// Réponse de l'API backend. [client] est fourni quand la mesure vient
  /// de /measurements/client/... (nom/téléphone déjà connus, non répétés
  /// par le serveur) ; pour /measurements/tailor/..., ils sont inclus
  /// directement dans le JSON.
  factory Measurement.fromApiJson(Map<String, dynamic> json, {AppUser? client}) {
    final rawValues = json['values'] as Map<String, dynamic>;
    return Measurement(
      id: json['id'].toString(),
      clientId: json['clientId'].toString(),
      clientName: client?.fullName ?? json['clientName'] ?? '',
      clientPhone: client?.phone ?? json['clientPhone'] ?? '',
      heightCm: (json['heightCm'] as num).toDouble(),
      values: rawValues.map((key, value) => MapEntry(
          ApiMeasurementLabels.labels[key] ?? key, (value as num).toDouble())),
      createdAt: DateTime.parse(json['createdAt']),
      sharedWith:
          List<String>.from((json['sharedWith'] as List? ?? []).map((e) => e.toString())),
    );
  }
}

/// Correspondance clé API (français abrégé, core/measurements_advanced.py)
/// -> libellé affiché dans l'interface.
class ApiMeasurementLabels {
  static const labels = {
    'epaules': 'Largeur epaules',
    'hanches': 'Tour de hanches',
    'fesses': 'Tour de fesses',
    'taille': 'Tour de taille',
    'ventre': 'Tour de ventre',
    'bras': 'Longueur de bras',
    'jambe': 'Longueur de jambe',
  };
}
