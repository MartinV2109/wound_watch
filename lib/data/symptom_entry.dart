class SymptomEntry {
  final String woundId;
  final String date; // YYYY-MM-DD (local date)
  final int createdAtMillis;

  final double pain; // 0..10
  final bool redness;
  final bool heat;
  final bool discharge;
  final double? temperatureC;
  final String? notes;

  const SymptomEntry({
    this.woundId = 'default',
    required this.date,
    required this.createdAtMillis,
    required this.pain,
    required this.redness,
    required this.heat,
    required this.discharge,
    required this.temperatureC,
    required this.notes,
  });

  static SymptomEntry fromMap(Map<dynamic, dynamic> map) {
    return SymptomEntry(
      woundId: (map['woundId'] as String?) ?? 'default',
      date: map['date'] as String,
      createdAtMillis: map['createdAtMillis'] as int,
      pain: (map['pain'] as num).toDouble(),
      redness: map['redness'] as bool,
      heat: map['heat'] as bool,
      discharge: map['discharge'] as bool,
      temperatureC: (map['temperatureC'] as num?)?.toDouble(),
      notes: map['notes'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'woundId': woundId,
        'date': date,
        'createdAtMillis': createdAtMillis,
        'pain': pain,
        'redness': redness,
        'heat': heat,
        'discharge': discharge,
        'temperatureC': temperatureC,
        'notes': notes,
      };
}

