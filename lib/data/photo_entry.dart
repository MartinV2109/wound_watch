class PhotoEntry {
  final String woundId;
  final String date; // YYYY-MM-DD (local date)
  final String imagePath;
  final int createdAtMillis;

  const PhotoEntry({
    this.woundId = 'default',
    required this.date,
    required this.imagePath,
    required this.createdAtMillis,
  });

  static PhotoEntry fromMap(Map<dynamic, dynamic> map) {
    return PhotoEntry(
      woundId: (map['woundId'] as String?) ?? 'default',
      date: map['date'] as String,
      imagePath: map['imagePath'] as String,
      createdAtMillis: map['createdAtMillis'] as int,
    );
  }

  Map<String, dynamic> toMap() => {
        'woundId': woundId,
        'date': date,
        'imagePath': imagePath,
        'createdAtMillis': createdAtMillis,
      };
}

