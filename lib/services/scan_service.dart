// In plain words: saves each scan and its photo on the phone, and reads the
// history back.
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/scan_result.dart';
import 'local_database.dart';
import 'photo_storage.dart';
import 'sync_service.dart';

// Stores leaf scans on the device, so scanning and history work with no
// signal. One `scans` row plus one `scan_detections` row per detected leaf,
// matching the Supabase tables used by the optional backup.
class ScanService {
  const ScanService();

  // Bumped after every save so screens showing history can reload.
  static final ValueNotifier<int> changes = ValueNotifier(0);

  // Saves the photo first, then the rows, then reports the change. Nothing
  // here needs network; `synced` stays 0 until a backup uploads it.
  Future<ScanResult> saveScan({
    required List<Detection> detections,
    File? photo,
  }) async {
    if (detections.isEmpty) {
      throw ArgumentError('A scan needs at least one detection.');
    }
    final db = await LocalDatabase.instance;
    final createdAt = DateTime.now();
    final id = createdAt.microsecondsSinceEpoch.toString();

    // A failed photo save must not leave a scan row pointing at nothing.
    String? imagePath;
    if (photo != null) imagePath = await const PhotoStorage().save(photo, id);

    await db.transaction((txn) async {
      await txn.insert('scans', {
        'id': id,
        'created_at': createdAt.toIso8601String(),
        'image_path': imagePath,
        'synced': 0,
      });
      for (final detection in detections) {
        await txn.insert('scan_detections', {
          'scan_id': id,
          ...detection.toInsertMap(),
        });
      }
    });

    changes.value++;
    // Backs up immediately when there is a connection; offline it stays
    // marked as waiting and the next sync picks it up.
    const SyncService().syncInBackground();
    return ScanResult(
      id: id,
      createdAt: createdAt,
      detections: detections,
      imagePath: imagePath,
    );
  }

  // Newest first, with each scan's detections attached, including whether
  // each one has been backed up. Returns an empty
  // list on a fresh install, which is what Home's first-scan card shows.
  Future<List<ScanResult>> getHistory() async {
    final db = await LocalDatabase.instance;
    final scans = await db.query('scans', orderBy: 'created_at desc');
    if (scans.isEmpty) return [];
    final detections = await db.query('scan_detections');

    // Grouped in memory: a few hundred rows at most, so no join needed.
    final byScan = <String, List<Map<String, dynamic>>>{};
    for (final row in detections) {
      byScan.putIfAbsent(row['scan_id'] as String, () => []).add(row);
    }
    return [
      for (final scan in scans)
        ScanResult.fromMap({
          ...scan,
          'scan_detections': byScan[scan['id']] ?? const [],
        }),
    ];
  }

  // The saved photo for a scan, or null when it was never saved or the
  // app's data was cleared; the photo widget then shows its placeholder.
  Future<File?> photoFile(String imagePath) {
    return const PhotoStorage().file(imagePath);
  }

  // Removes a scan, its detections (through the foreign key) and its photo.
  Future<void> deleteScan(ScanResult scan) async {
    final db = await LocalDatabase.instance;
    await db.delete('scans', where: 'id = ?', whereArgs: [scan.id]);
    final imagePath = scan.imagePath;
    if (imagePath != null) await const PhotoStorage().delete(imagePath);
    changes.value++;
  }
}
