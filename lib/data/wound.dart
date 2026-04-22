class Wound {
  final String id;
  final String name;
  final int createdAtMillis;

  const Wound({
    required this.id,
    required this.name,
    required this.createdAtMillis,
  });

  static Wound fromMap(Map<dynamic, dynamic> map) {
    return Wound(
      id: map['id'] as String,
      name: map['name'] as String,
      createdAtMillis: map['createdAtMillis'] as int,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'createdAtMillis': createdAtMillis,
      };
}

