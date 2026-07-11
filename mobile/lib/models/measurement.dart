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
  final String facePhotoPath;
  final String profilePhotoPath;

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
    required this.facePhotoPath,
    required this.profilePhotoPath,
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'clientId': clientId,
        'clientName': clientName,
        'clientPhone': clientPhone,
        'heightCm': heightCm,
        'values': values,
        'createdAt': createdAt.toIso8601String(),
        'facePhotoPath': facePhotoPath,
        'profilePhotoPath': profilePhotoPath,
        'sharedWith': sharedWith,
      };

  factory Measurement.fromJson(Map<String, dynamic> json) => Measurement(
        id: json['id'],
        clientId: json['clientId'],
        clientName: json['clientName'],
        clientPhone: json['clientPhone'] ?? '',
        heightCm: (json['heightCm'] as num).toDouble(),
        values: (json['values'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toDouble())),
        createdAt: DateTime.parse(json['createdAt']),
        facePhotoPath: json['facePhotoPath'] ?? '',
        profilePhotoPath: json['profilePhotoPath'] ?? '',
        sharedWith: List<String>.from(json['sharedWith'] ?? []),
      );
}
