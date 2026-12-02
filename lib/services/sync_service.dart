// In plain words: copies the scans saved on the phone up to the online
// database, whenever there is internet.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;

import '../core/supabase_config.dart';
import 'local_database.dart';
import 'photo_storage.dart';
import 'scan_service.dart';

// Why a scan has not been uploaded, so the UI can say something useful.
enum SyncStatus { done, nothingToDo, notSignedIn, failed }

class SyncResult {
  const SyncResult(this.status, {this.uploaded = 0, this.remaining = 0});

  final SyncStatus status;
  final int uploaded;
  final int remaining;
}

// Copies scans between the phone and Supabase. Upload empties the queue of
// scans marked synced = 0; restore brings a reinstalled phone's history back
// down. Scans are only ever added, never edited, so there is nothing to
// merge and no conflict to resolve.
class SyncService {
  const SyncService();

  static const _bucket = 'scan-photos';
  static const _lastSyncKey = 'last_sync_at';

  // Bumped after every run so the settings screen can refresh its counts.
  static final ValueNotifier<int> changes = ValueNotifier(0);

  // Guards against two runs at once, e.g. a manual tap during an auto sync.
  static bool _running = false;

  // How many scans are still waiting to be uploaded.
  Future<int> pendingCount() async {
    final db = await LocalDatabase.instance;
    final rows = await db.rawQuery(
      'select count(*) as count from scans where synced = 0',
    );
    return (rows.first['count'] as int?) ?? 0;
  }

  // When the last successful upload finished, or null if it never has.
  Future<DateTime?> lastSyncedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastSyncKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  // Fire and forget, used after a scan and when the app comes back to the
  // foreground; failures are left for the next attempt.
  void syncInBackground() {
    unawaited(syncNow());
  }

  // Uploads every waiting scan, oldest first. Stops at the first failure,
  // which is almost always no connection, and leaves the rest for later.
  Future<SyncResult> syncNow() async {
    if (_running) return const SyncResult(SyncStatus.nothingToDo);
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return const SyncResult(SyncStatus.notSignedIn);

    _running = true;
    var uploaded = 0;
    try {
      final db = await LocalDatabase.instance;
      final waiting = await db.query(
        'scans',
        where: 'synced = 0',
        orderBy: 'created_at asc',
      );
      if (waiting.isEmpty) return const SyncResult(SyncStatus.nothingToDo);

      debugPrint('[Sync] ${waiting.length} scan(s) waiting');
      for (final scan in waiting) {
        final localId = scan['id'] as String;
        await _uploadScan(db, userId, scan);
        uploaded++;
        debugPrint('[Sync] uploaded $localId ($uploaded of ${waiting.length})');
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
      debugPrint('[Sync] done, 0 waiting');
      return SyncResult(SyncStatus.done, uploaded: uploaded);
    } catch (e) {
      // Offline, or a rejected insert; the scans stay marked as waiting.
      debugPrint('[Sync] stopped after $uploaded: $e');
      return SyncResult(
        SyncStatus.failed,
        uploaded: uploaded,
        remaining: await pendingCount(),
      );
    } finally {
      _running = false;
      changes.value++;
    }
  }

  // Runs a restore only when this phone holds no scans, which is the case
  // after a reinstall; avoids downloading on every launch.
  Future<void> restoreIfEmpty() async {
    final db = await LocalDatabase.instance;
    final rows = await db.rawQuery('select count(*) as count from scans');
    if (((rows.first['count'] as int?) ?? 0) > 0) return;
    await restore();
  }

  // Pulls the backup down into an empty or partial local database, used
  // after signing in on a reinstalled or replaced phone. Scans already held
  // locally are skipped, so running it twice is harmless.
  Future<SyncResult> restore() async {
    if (_running) return const SyncResult(SyncStatus.nothingToDo);
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return const SyncResult(SyncStatus.notSignedIn);

    _running = true;
    var restored = 0;
    try {
      final db = await LocalDatabase.instance;
      final remote = await supabase
          .from('scans')
          .select('*, scan_detections(*)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final existing = await db.query('scans', columns: ['remote_id']);
      final known = {
        for (final row in existing)
          if (row['remote_id'] != null) row['remote_id'] as String,
      };

      debugPrint('[Sync] backup holds ${remote.length} scan(s)');
      for (final scan in remote) {
        final remoteId = scan['id'] as String;
        if (known.contains(remoteId)) continue;
        await _restoreScan(db, remoteId, scan);
        restored++;
      }

      debugPrint('[Sync] restored $restored scan(s)');
      // Home and Profile reload from the local database on this signal.
      ScanService.changes.value++;
      return SyncResult(SyncStatus.done, uploaded: restored);
    } catch (e) {
      debugPrint('[Sync] restore stopped after $restored: $e');
      return SyncResult(SyncStatus.failed, uploaded: restored);
    } finally {
      _running = false;
      changes.value++;
    }
  }

  // One scan from the backup: its photo is downloaded into the app's folder,
  // then the rows are written with the remote id kept as the local id.
  Future<void> _restoreScan(
    Database db,
    String remoteId,
    Map<String, dynamic> scan,
  ) async {
    final remotePath = scan['image_path'] as String?;
    String? imageName;
    if (remotePath != null) {
      try {
        final bytes = await supabase.storage.from(_bucket).download(remotePath);
        imageName = remotePath.split('/').last;
        await const PhotoStorage().saveBytes(imageName, bytes);
      } catch (e) {
        // A missing or unreadable photo must not cost us the scan itself.
        debugPrint('[Sync] photo for $remoteId not restored: $e');
        imageName = null;
      }
    }

    final detections = (scan['scan_detections'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    await db.transaction((txn) async {
      await txn.insert('scans', {
        'id': remoteId,
        'created_at': scan['created_at'],
        'image_path': imageName,
        'synced': 1,
        'remote_id': remoteId,
      });
      for (final d in detections) {
        await txn.insert('scan_detections', {
          'scan_id': remoteId,
          'label': d['label'],
          'confidence': (d['confidence'] as num).toDouble(),
          'symptom': d['symptom'],
          'fertilizer': d['fertilizer'],
          'rate': d['rate'],
          'timing': d['timing'],
          'note': d['note'],
          'box_left': (d['box_left'] as num?)?.toDouble(),
          'box_top': (d['box_top'] as num?)?.toDouble(),
          'box_width': (d['box_width'] as num?)?.toDouble(),
          'box_height': (d['box_height'] as num?)?.toDouble(),
        });
      }
    });
  }

  // One scan: photo, then the scan row, then its detections, then the local
  // row is marked as uploaded with the id Supabase gave it.
  Future<void> _uploadScan(
    Database db,
    String userId,
    Map<String, Object?> scan,
  ) async {
    final localId = scan['id'] as String;
    final imageName = scan['image_path'] as String?;

    String? remotePath;
    if (imageName != null) {
      final file = await const PhotoStorage().file(imageName);
      if (file != null) {
        remotePath = '$userId/$imageName';
        // upsert so a retry after a half-finished upload does not fail.
        await supabase.storage.from(_bucket).upload(
          remotePath,
          file,
          fileOptions: const FileOptions(upsert: true),
        );
      }
    }

    final remoteScan = await supabase
        .from('scans')
        .insert({
          'user_id': userId,
          'image_path': remotePath,
          'created_at': scan['created_at'],
        })
        .select()
        .single();
    final remoteId = remoteScan['id'] as String;

    final detections = await db.query(
      'scan_detections',
      where: 'scan_id = ?',
      whereArgs: [localId],
    );
    if (detections.isNotEmpty) {
      await supabase.from('scan_detections').insert([
        for (final d in detections)
          {
            'scan_id': remoteId,
            'user_id': userId,
            'label': d['label'],
            'confidence': d['confidence'],
            'symptom': d['symptom'],
            'fertilizer': d['fertilizer'],
            'rate': d['rate'],
            'timing': d['timing'],
            'note': d['note'],
            'box_left': d['box_left'],
            'box_top': d['box_top'],
            'box_width': d['box_width'],
            'box_height': d['box_height'],
          },
      ]);
    }

    await db.update(
      'scans',
      {'synced': 1, 'remote_id': remoteId},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }
}
