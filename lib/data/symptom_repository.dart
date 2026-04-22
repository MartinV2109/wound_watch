import 'package:hive/hive.dart';

import 'symptom_entry.dart';

class SymptomRepository {
  static const String _boxName = 'symptom_entries';
  static const String _legacyWoundId = 'default';

  Box<Map>? _box;

  Future<void> init() async {
    if (_box != null && _box!.isOpen) return;
    _box = await Hive.openBox<Map>(_boxName);
  }

  Future<SymptomEntry?> getByDate(
    String date, {
    String woundId = _legacyWoundId,
  }) async {
    await init();
    final map = _box!.get(_key(woundId, date)) ?? _box!.get(date); // legacy
    if (map == null) return null;
    final entry = SymptomEntry.fromMap(map);
    if (entry.woundId.isEmpty) {
      return SymptomEntry(
        woundId: woundId,
        date: entry.date,
        createdAtMillis: entry.createdAtMillis,
        pain: entry.pain,
        redness: entry.redness,
        heat: entry.heat,
        discharge: entry.discharge,
        temperatureC: entry.temperatureC,
        notes: entry.notes,
      );
    }
    return entry;
  }

  Future<void> upsert(SymptomEntry entry) async {
    await init();
    await _box!.put(_key(entry.woundId, entry.date), entry.toMap());
  }

  Future<void> deleteByDate(
    String date, {
    String woundId = _legacyWoundId,
  }) async {
    await init();
    await _box!.delete(_key(woundId, date));
  }

  Future<void> deleteAllForWound(String woundId) async {
    await init();
    final keysToDelete = <dynamic>[];
    for (final key in _box!.keys) {
      final map = _box!.get(key);
      if (map is! Map) continue;
      final entry = SymptomEntry.fromMap(map);
      final entryWoundId = entry.woundId;
      if ((entryWoundId.isEmpty && woundId == _legacyWoundId) ||
          entryWoundId == woundId) {
        keysToDelete.add(key);
      }
    }
    for (final k in keysToDelete) {
      await _box!.delete(k);
    }
  }

  String _key(String woundId, String date) => '$woundId|$date';
}

