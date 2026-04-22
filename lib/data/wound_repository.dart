import 'package:hive/hive.dart';

import 'wound.dart';

class WoundRepository {
  static const String woundsBoxName = 'wounds';
  static const String settingsBoxName = 'settings';

  static const String defaultWoundId = 'default';

  Box<Map>? _woundsBox;
  Box? _settingsBox;

  Future<void> init() async {
    _woundsBox ??= await Hive.openBox<Map>(woundsBoxName);
    _settingsBox ??= await Hive.openBox(settingsBoxName);

    // Ensure there is at least one wound.
    if (!_woundsBox!.containsKey(defaultWoundId)) {
      final now = DateTime.now().millisecondsSinceEpoch;
      await _woundsBox!.put(
        defaultWoundId,
        Wound(
          id: defaultWoundId,
          name: 'Wound 1',
          createdAtMillis: now,
        ).toMap(),
      );
    }

    // Ensure active wound is set.
    _settingsBox!.put('activeWoundId', activeWoundId);
  }

  String get activeWoundId {
    final raw = _settingsBox?.get('activeWoundId');
    if (raw is String && raw.isNotEmpty) return raw;
    return defaultWoundId;
  }

  Future<void> setActiveWoundId(String id) async {
    await init();
    await _settingsBox!.put('activeWoundId', id);
  }

  Future<List<Wound>> listAll() async {
    await init();
    final wounds = _woundsBox!.values.map(Wound.fromMap).toList()
      ..sort((a, b) => a.createdAtMillis.compareTo(b.createdAtMillis));
    return wounds;
  }

  Future<Wound> create({required String name}) async {
    await init();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final wound = Wound(
      id: id,
      name: name.trim().isEmpty ? 'New wound' : name.trim(),
      createdAtMillis: DateTime.now().millisecondsSinceEpoch,
    );
    await _woundsBox!.put(id, wound.toMap());
    return wound;
  }

  Future<Wound?> getById(String id) async {
    await init();
    final map = _woundsBox!.get(id);
    if (map == null) return null;
    return Wound.fromMap(map);
  }

  Future<void> rename({required String id, required String name}) async {
    await init();
    final existing = await getById(id);
    if (existing == null) return;
    final updated = Wound(
      id: existing.id,
      name: name.trim().isEmpty ? existing.name : name.trim(),
      createdAtMillis: existing.createdAtMillis,
    );
    await _woundsBox!.put(id, updated.toMap());
  }

  Future<void> delete({required String id}) async {
    await init();
    if (id == defaultWoundId) return;
    await _woundsBox!.delete(id);
    final active = activeWoundId;
    if (active == id) {
      await _settingsBox!.put('activeWoundId', defaultWoundId);
    }
  }
}

