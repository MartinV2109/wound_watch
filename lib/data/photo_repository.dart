import 'dart:io';

import 'package:hive/hive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'photo_entry.dart';

class PhotoRepository {
  static const String _boxName = 'photo_entries';
  static const String _legacyWoundId = 'default';

  Box<Map>? _box;

  Future<void> init() async {
    if (_box != null && _box!.isOpen) return;
    _box = await Hive.openBox<Map>(_boxName);
  }

  Future<List<PhotoEntry>> listAll({
    bool newestFirst = true,
    String woundId = _legacyWoundId,
  }) async {
    await init();
    final entries = _box!.values
        .map((m) => PhotoEntry.fromMap(m))
        .where((e) => e.woundId == woundId)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    if (newestFirst) {
      return entries.reversed.toList(growable: false);
    }
    return entries;
  }

  Future<String?> getMostRecentImagePathBefore(
    DateTime day, {
    String woundId = _legacyWoundId,
  }) async {
    await init();
    final target = _isoDate(day);
    final candidates = _box!.values
        .map((m) => PhotoEntry.fromMap(m))
        .where((e) => e.woundId == woundId)
        .where((e) => e.date.compareTo(target) < 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    if (candidates.isEmpty) return null;
    final last = candidates.last;
    final file = File(last.imagePath);
    if (!await file.exists()) return null;
    return last.imagePath;
  }

  Future<PhotoEntry?> getByDate(
    String date, {
    String woundId = _legacyWoundId,
  }) async {
    await init();
    final map = _box!.get(_key(woundId, date)) ?? _box!.get(date); // legacy
    if (map == null) return null;
    final entry = PhotoEntry.fromMap(map);
    // If legacy entry, treat as default wound.
    if (entry.woundId.isEmpty) {
      return PhotoEntry(
        woundId: woundId,
        date: entry.date,
        imagePath: entry.imagePath,
        createdAtMillis: entry.createdAtMillis,
      );
    }
    return entry;
  }

  Future<bool> hasPhotoForDate(
    String date, {
    String woundId = _legacyWoundId,
  }) async {
    final entry = await getByDate(date, woundId: woundId);
    if (entry == null) return false;
    final file = File(entry.imagePath);
    return file.exists();
  }

  Future<PhotoEntry> saveTodayPhoto(
    File tempFile, {
    String woundId = _legacyWoundId,
  }) async {
    await init();
    final now = DateTime.now();
    final date = _isoDate(now);
    return savePhotoForDate(tempFile, date: date, now: now, woundId: woundId);
  }

  Future<PhotoEntry> savePhotoForDate(
    File tempFile, {
    required String date,
    DateTime? now,
    String woundId = _legacyWoundId,
  }) async {
    await init();
    final createdAt = now ?? DateTime.now();

    final photosDir = await _ensurePhotosDir();
    final destinationPath = p.join(photosDir.path, '$woundId-$date.jpg');
    final destinationFile = File(destinationPath);

    // Overwrite if user retakes the photo for the same day.
    if (await destinationFile.exists()) {
      await destinationFile.delete();
    }

    await tempFile.copy(destinationPath);

    final entry = PhotoEntry(
      woundId: woundId,
      date: date,
      imagePath: destinationPath,
      createdAtMillis: createdAt.millisecondsSinceEpoch,
    );
    await _box!.put(_key(woundId, date), entry.toMap());

    // Best-effort cleanup of camera temp file.
    try {
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
    } catch (_) {}

    return entry;
  }

  Future<Directory> _ensurePhotosDir() async {
    final baseDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(baseDir.path, 'photos'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> deleteAllForWound(String woundId) async {
    await init();
    final keysToDelete = <dynamic>[];
    final filesToDelete = <String>[];

    for (final key in _box!.keys) {
      final map = _box!.get(key);
      if (map is! Map) continue;
      final entry = PhotoEntry.fromMap(map);
      // Legacy entries are treated as default wound.
      final entryWoundId = entry.woundId;
      if ((entryWoundId.isEmpty && woundId == _legacyWoundId) ||
          entryWoundId == woundId) {
        keysToDelete.add(key);
        filesToDelete.add(entry.imagePath);
      }
    }

    for (final k in keysToDelete) {
      await _box!.delete(k);
    }

    for (final path in filesToDelete) {
      try {
        final f = File(path);
        if (await f.exists()) {
          await f.delete();
        }
      } catch (_) {}
    }
  }

  String _isoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _key(String woundId, String date) => '$woundId|$date';
}

